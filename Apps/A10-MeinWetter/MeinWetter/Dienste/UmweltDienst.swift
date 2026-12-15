// Mein Wetter – Pollenflug und Luftqualität laden, kurz zwischenspeichern, Quellen abschaltbar
// (Mein Wetter 2.0, Etappe W2, Konzept Bereich 8). Der Zwischenspeicher liegt nur im Arbeitsspeicher.

import Foundation
import LifeConnect
import Observation

/// Schalter je Quelle (Einstellungen dieses Geräts). Ist eine Quelle aus, wird sie nie abgefragt.
@MainActor
@Observable
final class QuellenEinstellungen {
    static let pollenSchluessel = "quellePollenAn"
    static let luftSchluessel = "quelleLuftAn"
    static let modelleSchluessel = "quelleModelleAn"
    static let radarSchluessel = "quelleRadarAn"
    static let warnkarteSchluessel = "quelleWarnkarteAn"
    static let weltweitSchluessel = "quelleWeltweitAn"
    static let routeSchluessel = "quelleRouteAn"
    static let polarlichtSchluessel = "quellePolarlichtAn"
    @ObservationIgnored private let speicher: UserDefaults

    var pollenAn: Bool { didSet { speicher.set(pollenAn, forKey: Self.pollenSchluessel) } }
    var luftAn: Bool { didSet { speicher.set(luftAn, forKey: Self.luftSchluessel) } }
    /// Modellvergleich über Open-Meteo (Etappe W5).
    var modelleAn: Bool { didSet { speicher.set(modelleAn, forKey: Self.modelleSchluessel) } }
    /// Regenradar über Bright Sky und Warnkarte vom DWD-Kartendienst (Etappe W5).
    var radarAn: Bool { didSet { speicher.set(radarAn, forKey: Self.radarSchluessel) } }
    var warnkarteAn: Bool { didSet { speicher.set(warnkarteAn, forKey: Self.warnkarteSchluessel) } }
    /// Reisewetter und Orte ohne nahe DWD-Station über Open-Meteo (Etappe W6).
    var weltweitAn: Bool { didSet { speicher.set(weltweitAn, forKey: Self.weltweitSchluessel) } }
    /// Routenberechnung über Apple Karten (Etappe W6).
    var routeAn: Bool { didSet { speicher.set(routeAn, forKey: Self.routeSchluessel) } }

    /// Polarlicht-Vorhersage von NOAA (Etappe W13).
    var polarlichtAn: Bool { didSet { speicher.set(polarlichtAn, forKey: Self.polarlichtSchluessel) } }

    init(speicher: UserDefaults) {
        self.speicher = speicher
        pollenAn = speicher.object(forKey: Self.pollenSchluessel) as? Bool ?? true
        luftAn = speicher.object(forKey: Self.luftSchluessel) as? Bool ?? true
        modelleAn = speicher.object(forKey: Self.modelleSchluessel) as? Bool ?? true
        radarAn = speicher.object(forKey: Self.radarSchluessel) as? Bool ?? true
        warnkarteAn = speicher.object(forKey: Self.warnkarteSchluessel) as? Bool ?? true
        weltweitAn = speicher.object(forKey: Self.weltweitSchluessel) as? Bool ?? true
        routeAn = speicher.object(forKey: Self.routeSchluessel) as? Bool ?? true
        polarlichtAn = speicher.object(forKey: Self.polarlichtSchluessel) as? Bool ?? true
    }
}

@MainActor
final class UmweltDienst {
    /// Der DWD gibt den Pollenflug einmal täglich aus; drei Stunden reichen.
    static let pollenHoechstalter: TimeInterval = 3 * 3600
    static let luftHoechstalter: TimeInterval = 3600
    /// Die Modelle rechnen alle paar Stunden neu.
    static let modelleHoechstalter: TimeInterval = 3 * 3600
    static let modelleTage = 7
    /// Das Radar kommt alle 5 Minuten neu.
    static let radarHoechstalter: TimeInterval = 5 * 60
    static let radarUmkreis = 40_000
    /// Kp gilt je drei Stunden; die Karte für die nächste Stunde ist fast 1 MB groß, deshalb höchstens alle 15 Minuten.
    static let kpHoechstalter: TimeInterval = 3600
    static let polarlichtkarteHoechstalter: TimeInterval = 15 * 60

    let quellen: QuellenEinstellungen
    private let pollenAnbieter: any Pollenanbieter
    private let luftAnbieter: any Luftanbieter
    private let modellAnbieter: any Modellanbieter
    private var modelle: [Koordinate: (vergleich: Modellvergleich, geladen: Date)] = [:]
    private let radarAnbieter: any Radaranbieter
    private var radar: [Koordinate: (bild: Radarbild, geladen: Date)] = [:]
    /// Adresse einer Kachel der Warnkarte (x, y, Zoom); fehlt bei Beispieldaten, dann keine Warnkarte.
    let warnkachel: (@Sendable (Int, Int, Int) -> URL)?
    private let reiseAnbieter: any Reiseanbieter
    private let polarlichtAnbieter: any Polarlichtanbieter
    private var kp: (werte: [KpWert], geladen: Date)?
    private var polarlichtkarte: (karte: Polarlichtkarte, geladen: Date)?
    private let jetzt: () -> Date
    private var pollen: (Pollenflug, Date)?
    private var luft: [Koordinate: Luftqualitaet] = [:]

    init(pollen: any Pollenanbieter, luft: any Luftanbieter, modelle: any Modellanbieter = BeispielModelle(),
         radar: any Radaranbieter = BeispielRadar(), warnkachel: (@Sendable (Int, Int, Int) -> URL)? = nil,
         reise: any Reiseanbieter = BeispielReise(), polarlicht: any Polarlichtanbieter = BeispielPolarlicht(),
         quellen: QuellenEinstellungen, jetzt: @escaping () -> Date = { Date() }) {
        self.reiseAnbieter = reise
        self.polarlichtAnbieter = polarlicht
        self.radarAnbieter = radar
        self.warnkachel = warnkachel
        self.pollenAnbieter = pollen
        self.luftAnbieter = luft
        self.modellAnbieter = modelle
        self.quellen = quellen
        self.jetzt = jetzt
    }

    enum Fehler: Error, Equatable {
        case abgeschaltet
        case laden(WetterFehler)
    }

    func pollenflug() async throws(Fehler) -> Pollenflug {
        guard quellen.pollenAn else { throw .abgeschaltet }
        if let (flug, zeit) = pollen, jetzt().timeIntervalSince(zeit) < Self.pollenHoechstalter { return flug }
        do {
            let flug = try await pollenAnbieter.pollenflug()
            pollen = (flug, jetzt())
            return flug
        } catch {
            if let (flug, _) = pollen { return flug }   // ohne Internet: letzter Stand dieser Sitzung
            throw .laden(error)
        }
    }

    func luftqualitaet(fuer koordinate: Koordinate, kalender: Calendar) async throws(Fehler) -> Luftqualitaet {
        guard quellen.luftAn else { throw .abgeschaltet }
        let ort = koordinate.gerundet
        if let gespeichert = luft[ort], jetzt().timeIntervalSince(gespeichert.abgerufenAm) < Self.luftHoechstalter {
            return gespeichert
        }
        do {
            let neu = try await luftAnbieter.luftqualitaet(fuer: ort, kalender: kalender)
            luft[ort] = neu
            return neu
        } catch {
            if let gespeichert = luft[ort] { return gespeichert }
            throw .laden(error)
        }
    }

    func modellvergleich(fuer koordinate: Koordinate) async throws(Fehler) -> Modellvergleich {
        guard quellen.modelleAn else { throw .abgeschaltet }
        let ort = koordinate.gerundet
        if let gespeichert = modelle[ort], jetzt().timeIntervalSince(gespeichert.geladen) < Self.modelleHoechstalter {
            return gespeichert.vergleich
        }
        do {
            let neu = try await modellAnbieter.vergleich(fuer: ort, tage: Self.modelleTage)
            modelle[ort] = (neu, jetzt())
            return neu
        } catch {
            if let gespeichert = modelle[ort] { return gespeichert.vergleich }
            throw .laden(error)
        }
    }

    func regenradar(um koordinate: Koordinate) async throws(Fehler) -> Radarbild {
        guard quellen.radarAn else { throw .abgeschaltet }
        let ort = koordinate.gerundet
        if let gespeichert = radar[ort], jetzt().timeIntervalSince(gespeichert.geladen) < Self.radarHoechstalter {
            return gespeichert.bild
        }
        do {
            let neu = try await radarAnbieter.radar(um: ort, umkreisMeter: Self.radarUmkreis)
            radar[ort] = (neu, jetzt())
            return neu
        } catch {
            if let gespeichert = radar[ort] { return gespeichert.bild }
            throw .laden(error)
        }
    }

    /// Reisewetter: ohne Zwischenspeicher, weil Ziel und Zeitraum sich ändern.
    func reisewetter(fuer koordinate: Koordinate, von: Date, bis: Date, kalender: Calendar) async throws(Fehler) -> [Reisetag] {
        guard quellen.weltweitAn else { throw .abgeschaltet }
        do {
            return try await reiseAnbieter.reisewetter(fuer: koordinate, von: von, bis: bis, kalender: kalender)
        } catch {
            throw .laden(error)
        }
    }

    func kpVorhersage() async throws(Fehler) -> [KpWert] {
        guard quellen.polarlichtAn else { throw .abgeschaltet }
        if let kp, jetzt().timeIntervalSince(kp.geladen) < Self.kpHoechstalter { return kp.werte }
        do {
            let neu = try await polarlichtAnbieter.kpVorhersage()
            kp = (neu, jetzt())
            return neu
        } catch {
            if let kp { return kp.werte }
            throw .laden(error)
        }
    }

    /// Karte für etwa die nächste Stunde; `nil`, wenn sie veraltet ist.
    func polarlichtkarte() async throws(Fehler) -> Polarlichtkarte? {
        guard quellen.polarlichtAn else { throw .abgeschaltet }
        if polarlichtkarte.map({ jetzt().timeIntervalSince($0.geladen) >= Self.polarlichtkarteHoechstalter }) ?? true {
            do { polarlichtkarte = (try await polarlichtAnbieter.kurzfrist(), jetzt()) }
            catch { if polarlichtkarte == nil { throw .laden(error) } }
        }
        return polarlichtkarte.flatMap { $0.karte.gueltigUm > jetzt().addingTimeInterval(-1800) ? $0.karte : nil }
    }

    /// Wie einig sich die Modelle sind, nach mittlerer Spannweite der Temperatur.
    nonisolated enum Einigkeit: Equatable, Sendable {
        case gross, mittel, gering

        init(spannweite: Double) {
            self = spannweite < 2 ? .gross : spannweite < 4 ? .mittel : .gering
        }

        var text: String {
            switch self {
            case .gross: "Die Modelle sind sich einig, die Vorhersage ist recht sicher."
            case .mittel: "Die Modelle weichen etwas voneinander ab."
            case .gering: "Die Modelle liegen weit auseinander, die Vorhersage ist unsicher."
            }
        }
    }

    /// Passende Pollenregion für einen Ort: aus dem Warngebiet das Bundesland, darin die gewählte Teilregion.
    /// Ergebnis: die Region, oder die Auswahl, wenn das Bundesland mehrere Teilregionen hat und keine gewählt ist.
    nonisolated enum Regionswahl: Equatable, Sendable {
        case region(Pollenregion)
        case auswahl([Pollenregion])
        case nichtInDeutschland
    }

    nonisolated static func region(in flug: Pollenflug, warngebiet: Int?, gewaehlt: Int?) -> Regionswahl {
        guard let warngebiet, let land = Pollenflug.bundesland(warngebiet: warngebiet) else { return .nichtInDeutschland }
        let moegliche = flug.regionen(bundesland: land)
        if moegliche.isEmpty { return .nichtInDeutschland }
        if moegliche.count == 1 { return .region(moegliche[0]) }
        if let gewaehlt, let treffer = moegliche.first(where: { $0.id == gewaehlt }) { return .region(treffer) }
        return .auswahl(moegliche)
    }
}

// MARK: - Beispieldaten (Vorschauen, Oberflächen-Tests)

struct BeispielPollen: Pollenanbieter {
    func pollenflug() async throws(WetterFehler) -> Pollenflug {
        let werte = [Pollenwert(art: "Hasel", heute: .geringBisMittel, morgen: .mittel, uebermorgen: .gering),
                     Pollenwert(art: "Erle", heute: .keineBisGering, morgen: .gering, uebermorgen: .keine),
                     Pollenwert(art: "Birke", heute: .keine, morgen: .keine, uebermorgen: .keine)]
        return Pollenflug(ausgegebenAm: "Beispiel", regionen: [
            Pollenregion(id: 91, region: "Hessen", teilregion: "Nordhessen und hess. Mittelgebirge", werte: werte),
            Pollenregion(id: 92, region: "Hessen", teilregion: "Rhein-Main", werte: werte),
            Pollenregion(id: 50, region: "Brandenburg und Berlin", teilregion: "", werte: werte),
        ])
    }
}

/// Vier erfundene Modelle mit wachsender Abweichung in den späteren Tagen.
struct BeispielModelle: Modellanbieter {
    func vergleich(fuer koordinate: Koordinate, tage: Int) async throws(WetterFehler) -> Modellvergleich {
        let beginn = Calendar.current.startOfDay(for: Date())
        var modelle: [Wettermodell: [Modellstunde]] = [:]
        for (nummer, modell) in Wettermodell.allCases.enumerated() {
            let stunden = modell == .meteofrance ? min(tage * 24, 102) : tage * 24
            modelle[modell] = (0..<stunden).map { h in
                let tag = Double(h) / 24
                let abweichung = (Double(nummer) - 1.5) * (0.3 + tag * 0.6)
                let temperatur = 4 + 3 * sin((Double(h % 24) - 9) / 24 * 2 * .pi) + abweichung
                let regen = (h / 24 == 2 && h % 24 >= 12 && h % 24 < 18) ? 0.4 + Double(nummer) * 0.2 : 0
                return Modellstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600),
                                    temperatur: (temperatur * 10).rounded() / 10, niederschlag: regen)
            }
        }
        return Modellvergleich(abgerufenAm: Date(), modelle: modelle)
    }
}

/// Erfundenes Radar: ein Regenband zieht von Westen heran und erreicht den Ort nach etwa 40 Minuten.
struct BeispielRadar: Radaranbieter {
    func radar(um koordinate: Koordinate, umkreisMeter: Int) async throws(WetterFehler) -> Radarbild {
        let n = 2 * (umkreisMeter / 1000) + 1
        let mitte = Double(n / 2)
        let jetzt = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 300).rounded(.down) * 300)
        let aufnahmen = (0..<25).map { schritt -> Radarbild.Aufnahme in
            let front = Double(schritt - 12) * 2 + mitte - 8          // Spalte der Vorderkante
            let werte = (0..<n).map { zeile in
                (0..<n).map { spalte -> Int in
                    let abstand = front - Double(spalte)
                    guard abstand >= 0, abstand < 14 else { return 0 }
                    let welle = 1 + sin(Double(zeile) / 5)
                    return Int((abstand < 4 ? 30 : 12) * welle)
                }
            }
            return Radarbild.Aufnahme(zeit: jetzt.addingTimeInterval(TimeInterval(schritt - 12) * 300), werte: werte)
        }
        let grad = Double(umkreisMeter) / 111_000
        let laenge = grad / cos(koordinate.breitengrad * .pi / 180)
        let b = koordinate.breitengrad, l = koordinate.laengengrad
        let ecken = [Koordinate(breitengrad: b + grad, laengengrad: l - laenge), Koordinate(breitengrad: b - grad, laengengrad: l - laenge),
                     Koordinate(breitengrad: b - grad, laengengrad: l + laenge), Koordinate(breitengrad: b + grad, laengengrad: l + laenge)]
        return Radarbild(aufnahmen: aufnahmen, ecken: ecken, ort: (mitte, mitte))
    }
}

/// Erfundenes Reisewetter: die ersten 16 Tage „Vorhersage“, danach „Durchschnitt“.
struct BeispielReise: Reiseanbieter {
    func reisewetter(fuer koordinate: Koordinate, von: Date, bis: Date, kalender: Calendar) async throws(WetterFehler) -> [Reisetag] {
        let heute = kalender.startOfDay(for: Date())
        var tage: [Reisetag] = []
        var tag = kalender.startOfDay(for: von)
        let symbole: [Wettersymbol] = [.klarTag, .teilsBewoelktTag, .regen, .bewoelkt, .klarTag]
        while tag <= kalender.startOfDay(for: max(von, bis)) {
            let nummer = kalender.dateComponents([.day], from: heute, to: tag).day ?? 0
            let vorhersage = nummer < OpenMeteoReiseAnbieter.vorhersageTage
            let welle = Double(nummer % 5)
            do {
                tage.append(Reisetag(tag: OpenMeteoReiseAnbieter.tagText(tag, kalender: kalender), hoechst: 14 + welle,
                                     tiefst: 7 + welle / 2, regen: welle == 2 ? 4.5 : 0.2,
                                     regenwahrscheinlichkeit: vorhersage ? (welle == 2 ? 70 : 10) : nil,
                                     symbol: vorhersage ? symbole[nummer % 5] : nil,
                                     art: vorhersage ? .vorhersage : .durchschnitt(jahre: 3)))
            }
            tag = kalender.date(byAdding: .day, value: 1, to: tag)!
        }
        return tage
    }
}

/// Erfundenes Polarlicht: in der zweiten Nacht lebhafter.
struct BeispielPolarlicht: Polarlichtanbieter {
    func kpVorhersage() async throws(WetterFehler) -> [KpWert] {
        let beginn = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 10_800).rounded(.down) * 10_800)
        return (0..<24).map { KpWert(beginn: beginn.addingTimeInterval(Double($0) * KpWert.dauer), kp: (8..<16).contains($0) ? 5 : 2) }
    }

    func kurzfrist() async throws(WetterFehler) -> Polarlichtkarte {
        Polarlichtkarte(gueltigUm: Date().addingTimeInterval(3600),
                        punkte: (0..<360).flatMap { laenge in (62...75).map { (laenge, $0, 25) } })
    }
}

struct BeispielLuft: Luftanbieter {
    func luftqualitaet(fuer koordinate: Koordinate, kalender: Calendar) async throws(WetterFehler) -> Luftqualitaet {
        Luftqualitaet(abgerufenAm: Date(), index: 27, feinstaub10: 14, feinstaub25: 8, stickstoffdioxid: 21, ozon: 40,
                      uvHeute: 0.6, uvMorgen: 1.2)
    }
}
