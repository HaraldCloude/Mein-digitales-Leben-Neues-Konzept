// Mein Wetter – Aussicht auf Polarlicht je Nacht, auf dem Gerät berechnet (Etappe W13, D115).
//
// Aktivität: Nach der Faustregel von NOAA liegt der südliche Rand des Polarlichts bei Kp 0 auf 66° magnetischer
// Breite und rückt je Kp-Stufe etwa 2° nach Süden. Die magnetische Breite ist die Dipol-Näherung (Pol 80,8° N, 72,8° W);
// sie weicht örtlich einige Grad ab. Deshalb nur drei grobe Stufen.
// Dunkelheit: Sonne mindestens 8° unter dem Horizont. Bewölkung: aus der vorhandenen Vorhersage.

import Foundation
import LifeConnect

nonisolated enum Polarlichtrechnung {
    /// Die Kachel erscheint nur nördlich davon (Wunsch des Auftraggebers).
    static let grenzbreite = 60.0
    static let dunkelAb = -8.0
    static let bedecktAb = 85
    static let wolkigAb = 60

    static func istVerfuegbar(_ ort: Koordinate) -> Bool { ort.breitengrad > grenzbreite }

    enum Aussicht: Int, Comparable, Sendable {
        case gering, mittel, gut

        static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

        var text: String {
            switch self {
            case .gering: "gering"
            case .mittel: "mittel"
            case .gut: "gut"
            }
        }
    }

    /// Warum die Aussicht gering ist.
    enum Grund: Equatable, Sendable {
        case hell, bedeckt, ruhig
    }

    struct Nacht: Equatable, Sendable {
        /// Mittag nach der Nacht: bestimmt den Wochentag („Nacht auf Mittwoch“).
        var ende: Date
        /// `nil`: Für diese Nacht gibt es noch keine Werte.
        var aussicht: Aussicht?
        var grund: Grund?
        /// Beste Zeit, wenn die Aussicht nicht gering ist.
        var besteZeit: DateInterval?
        /// Die beste Zeit umfasst alle dunklen Stunden, für die es Werte gibt.
        var durchgehend = false
        var kp: Double?
        /// Mittlere Bewölkung der besten Zeit oder der ganzen dunklen Zeit in Prozent.
        var bewoelkung: Int?
    }

    // MARK: - Aktivität

    static func magnetischeBreite(_ ort: Koordinate) -> Double {
        let g = Double.pi / 180, pol = (breite: 80.8, laenge: -72.8)
        let s = sin(ort.breitengrad * g) * sin(pol.breite * g)
            + cos(ort.breitengrad * g) * cos(pol.breite * g) * cos((ort.laengengrad - pol.laenge) * g)
        return asin(min(1, max(-1, s))) / g
    }

    static func aktivitaet(kp: Double, magnetischeBreite: Double) -> Aussicht {
        let abstand = magnetischeBreite - (66 - 2 * kp)   // Grad nördlich des Südrands
        switch abstand {
        case ..<(-4): return .gering                      // zu weit südlich
        case ..<0: return .mittel                         // tief am Nordhimmel möglich
        case ..<14: return .gut
        default: return .mittel                           // nahe am Pol liegt das Polarlicht südlicher
        }
    }

    /// Bedeckt: nichts zu sehen. Stark bewölkt: eine Stufe schlechter. Ohne Angabe unverändert.
    static func mitWolken(_ aussicht: Aussicht, bewoelkung: Int?) -> Aussicht {
        switch bewoelkung ?? 0 {
        case bedecktAb...: .gering
        case wolkigAb...: Aussicht(rawValue: aussicht.rawValue - 1) ?? .gering
        default: aussicht
        }
    }

    // MARK: - Nächte

    /// Die nächsten Nächte ab der laufenden. Eine Nacht reicht von Mittag bis Mittag (höchster Sonnenstand am Ort).
    static func naechte(_ anzahl: Int = 3, ort: Koordinate, kp: [KpWert], stunden: [Wetterstunde], jetzt: Date) -> [Nacht] {
        let breite = magnetischeBreite(ort)
        let wolken = Dictionary(stunden.compactMap { s in s.details?.bewoelkung.map { (stundenbeginn(s.zeit), $0) } },
                                uniquingKeysWith: { $1 })
        var beginn = letzterMittag(vor: jetzt, ort: ort)
        // Nach Mitternacht läuft die Nacht noch; ist es für heute schon hell geworden, zählt die nächste.
        if dunkleStunden(ab: beginn, ort: ort, jetzt: jetzt).isEmpty,
           jetzt.timeIntervalSince(beginn) > 12 * 3600 {
            beginn.addTimeInterval(86_400)
        }
        return (0..<anzahl).map { i in
            let mittag = beginn.addingTimeInterval(Double(i) * 86_400)
            return nacht(dunkleStunden(ab: mittag, ort: ort, jetzt: jetzt), ende: mittag.addingTimeInterval(86_400),
                         breite: breite, kp: kp, wolken: wolken)
        }
    }

    private static func nacht(_ dunkel: [Date], ende: Date, breite: Double, kp: [KpWert], wolken: [Date: Int]) -> Nacht {
        guard !dunkel.isEmpty else { return Nacht(ende: ende, aussicht: .gering, grund: .hell) }
        struct Stunde {
            var zeit: Date, kp: Double, wolken: Int?, aktivitaet: Aussicht, aussicht: Aussicht
        }
        let werte = dunkel.compactMap { zeit -> Stunde? in
            guard let k = kp.last(where: { $0.beginn <= zeit }), zeit < k.beginn.addingTimeInterval(KpWert.dauer) else { return nil }
            let aktiv = aktivitaet(kp: k.kp, magnetischeBreite: breite), w = wolken[zeit]
            return Stunde(zeit: zeit, kp: k.kp, wolken: w, aktivitaet: aktiv, aussicht: mitWolken(aktiv, bewoelkung: w))
        }
        guard let beste = werte.map(\.aussicht).max() else { return Nacht(ende: ende) }
        func mittel(_ teil: [Stunde]) -> Int? {
            let w = teil.compactMap(\.wolken)
            return w.isEmpty ? nil : Int((Double(w.reduce(0, +)) / Double(w.count)).rounded())
        }
        if beste == .gering {
            let ruhig = werte.allSatisfy { $0.aktivitaet == .gering }
            return Nacht(ende: ende, aussicht: .gering, grund: ruhig ? .ruhig : .bedeckt, kp: werte.map(\.kp).max(), bewoelkung: mittel(werte))
        }
        // Längster zusammenhängender Abschnitt mit der besten Aussicht.
        var laengster: [Stunde] = [], lauf: [Stunde] = []
        for stunde in werte {
            if stunde.aussicht != beste { lauf = []; continue }
            if let letzte = lauf.last, stunde.zeit.timeIntervalSince(letzte.zeit) > 3600 { lauf = [] }
            lauf.append(stunde)
            if lauf.count > laengster.count { laengster = lauf }
        }
        return Nacht(ende: ende, aussicht: beste,
                     besteZeit: DateInterval(start: laengster[0].zeit, duration: Double(laengster.count) * 3600),
                     durchgehend: laengster.count == werte.count,
                     kp: laengster.map(\.kp).max(), bewoelkung: mittel(laengster))
    }

    /// Volle Stunden zwischen zwei Mittagen, in deren Mitte es dunkel ist und die noch nicht vorbei sind.
    private static func dunkleStunden(ab mittag: Date, ort: Koordinate, jetzt: Date) -> [Date] {
        let erste = stundenbeginn(mittag)
        return (0..<24).map { erste.addingTimeInterval(Double($0) * 3600) }.filter {
            $0.addingTimeInterval(3600) > jetzt && istDunkel($0.addingTimeInterval(1800), ort: ort)
        }
    }

    // MARK: - Kurzfristig

    /// Wert des Modells am Ort, dazu etwas weiter nördlich: Helles Polarlicht ist auch von Süden aus zu sehen.
    static func staerke(_ karte: Polarlichtkarte, ort: Koordinate) -> Int {
        (0...3).map { karte.wert(an: Koordinate(breitengrad: min(90, ort.breitengrad + Double($0)), laengengrad: ort.laengengrad)) }.max() ?? 0
    }

    static func kurzfrist(staerke: Int) -> Aussicht {
        switch staerke {
        case ..<5: .gering
        case ..<20: .mittel
        default: .gut
        }
    }

    // MARK: - Sonne

    static func istDunkel(_ zeit: Date, ort: Koordinate) -> Bool { sonnenhoehe(zeit, ort: ort) <= dunkelAb }

    /// Höhe der Sonne über dem Horizont in Grad (Näherung des Astronomical Almanac, auf etwa 0,1° genau).
    static func sonnenhoehe(_ zeit: Date, ort: Koordinate) -> Double {
        let g = Double.pi / 180
        let n = zeit.timeIntervalSince1970 / 86_400 + 2440587.5 - 2451545
        let anomalie = (357.528 + 0.9856003 * n) * g
        let laenge = (280.46 + 0.9856474 * n + 1.915 * sin(anomalie) + 0.02 * sin(2 * anomalie)) * g
        let neigung = 23.439 * g
        let rektaszension = atan2(cos(neigung) * sin(laenge), cos(laenge))
        let deklination = asin(sin(neigung) * sin(laenge))
        let sternzeit = (280.46062 + 360.98564737 * n + ort.laengengrad) * g
        let b = ort.breitengrad * g
        return asin(sin(b) * sin(deklination) + cos(b) * cos(deklination) * cos(sternzeit - rektaszension)) / g
    }

    /// Letzter Mittag am Ort (mittlere Ortszeit, auf eine Viertelstunde genau; das reicht für die Trennung der Nächte).
    static func letzterMittag(vor zeit: Date, ort: Koordinate) -> Date {
        let versatz = 43_200 - ort.laengengrad * 240   // Sekunden nach Mitternacht UTC
        let tage = ((zeit.timeIntervalSince1970 - versatz) / 86_400).rounded(.down)
        return Date(timeIntervalSince1970: tage * 86_400 + versatz)
    }

    private static func stundenbeginn(_ zeit: Date) -> Date {
        Date(timeIntervalSince1970: (zeit.timeIntervalSince1970 / 3600).rounded(.down) * 3600)
    }
}
