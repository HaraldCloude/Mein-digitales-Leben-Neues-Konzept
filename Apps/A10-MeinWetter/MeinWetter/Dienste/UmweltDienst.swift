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
    @ObservationIgnored private let speicher: UserDefaults

    var pollenAn: Bool { didSet { speicher.set(pollenAn, forKey: Self.pollenSchluessel) } }
    var luftAn: Bool { didSet { speicher.set(luftAn, forKey: Self.luftSchluessel) } }

    init(speicher: UserDefaults) {
        self.speicher = speicher
        pollenAn = speicher.object(forKey: Self.pollenSchluessel) as? Bool ?? true
        luftAn = speicher.object(forKey: Self.luftSchluessel) as? Bool ?? true
    }
}

@MainActor
final class UmweltDienst {
    /// Der DWD gibt den Pollenflug einmal täglich aus; drei Stunden reichen.
    static let pollenHoechstalter: TimeInterval = 3 * 3600
    static let luftHoechstalter: TimeInterval = 3600

    let quellen: QuellenEinstellungen
    private let pollenAnbieter: any Pollenanbieter
    private let luftAnbieter: any Luftanbieter
    private let jetzt: () -> Date
    private var pollen: (Pollenflug, Date)?
    private var luft: [Koordinate: Luftqualitaet] = [:]

    init(pollen: any Pollenanbieter, luft: any Luftanbieter, quellen: QuellenEinstellungen, jetzt: @escaping () -> Date = { Date() }) {
        self.pollenAnbieter = pollen
        self.luftAnbieter = luft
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

struct BeispielLuft: Luftanbieter {
    func luftqualitaet(fuer koordinate: Koordinate, kalender: Calendar) async throws(WetterFehler) -> Luftqualitaet {
        Luftqualitaet(abgerufenAm: Date(), index: 27, feinstaub10: 14, feinstaub25: 8, stickstoffdioxid: 21, ozon: 40,
                      uvHeute: 0.6, uvMorgen: 1.2)
    }
}
