// Mein Wetter – sucht Trainingsfenster in der Stundenvorhersage (Etappe W3, Konzept Bereich 7).
// Kriterien: Temperatur, Wind, Böen, Regen und Tageslicht. UV kommt dazu, sobald es Stundenwerte dafür gibt.

import Foundation
import LifeConnect

enum Sportrechnung {
    struct Fenster: Equatable, Identifiable {
        var beginn: Date
        var ende: Date
        var temperaturMin: Double
        var temperaturMax: Double
        var windMax: Double?
        var regenMax: Int?
        /// Kleiner ist besser.
        var wertung: Double

        var id: Date { beginn }
    }

    /// Warum eine Stunde nicht passt.
    enum Grund: String, CaseIterable {
        case kalt = "zu kalt", warm = "zu warm", wind = "zu windig", regen = "Regen", dunkel = "dunkel"
    }

    /// Prüft eine Stunde; `nil` heißt: passt.
    static func grund(_ stunde: Wetterstunde, grenzen: Grenzwerte, hell: Bool) -> Grund? {
        guard let t = stunde.temperatur else { return .kalt }
        if grenzen.nurBeiTageslicht && !hell { return .dunkel }
        if t < Double(grenzen.temperaturMin) { return .kalt }
        if t > Double(grenzen.temperaturMax) { return .warm }
        if let wind = stunde.details?.windgeschwindigkeit, wind > Double(grenzen.windMax) { return .wind }
        if let boeen = stunde.details?.boeen, boeen > Double(grenzen.boeenMax) { return .wind }
        if let regen = stunde.regenwahrscheinlichkeit, regen > grenzen.regenMax { return .regen }
        if let menge = stunde.details?.niederschlag, menge >= 0.1 { return .regen }
        return nil
    }

    struct Ergebnis: Equatable {
        /// Die besten Fenster, nach Zeit sortiert (höchstens drei, ohne Überschneidung).
        var fenster: [Fenster]
        /// Häufigster Grund, wenn nichts passt.
        var hauptgrund: Grund?
    }

    static func suche(stunden: [Wetterstunde], grenzen: Grenzwerte, jetzt: Date, tage: Int = 3,
                      koordinate: Koordinate, kalender: Calendar) -> Ergebnis {
        let ende = kalender.date(byAdding: .day, value: tage, to: kalender.startOfDay(for: jetzt))!
        let kandidaten = stunden.filter { $0.zeit >= jetzt.addingTimeInterval(-60) && $0.zeit < ende }.sorted { $0.zeit < $1.zeit }
        var sonnen: [Date: Astronomie.Sonnentag] = [:]
        func hell(_ zeit: Date) -> Bool {
            let tag = kalender.startOfDay(for: zeit)
            let sonne = sonnen[tag] ?? Astronomie.sonne(am: zeit, koordinate: koordinate, kalender: kalender)
            sonnen[tag] = sonne
            guard let auf = sonne.aufgang, let unter = sonne.untergang else { return sonne.tageslaenge ?? 0 > 0 }
            return zeit >= auf.addingTimeInterval(-15 * 60) && zeit.addingTimeInterval(3600) <= unter.addingTimeInterval(15 * 60)
        }
        let gruende = kandidaten.map { grund($0, grenzen: grenzen, hell: hell($0.zeit)) }
        let ideal = Double(grenzen.temperaturMin + grenzen.temperaturMax) / 2
        let dauer = max(1, grenzen.dauer)

        var alle: [Fenster] = []
        if kandidaten.count >= dauer {
            for start in 0...(kandidaten.count - dauer) {
                let block = Array(kandidaten[start..<(start + dauer)])
                guard gruende[start..<(start + dauer)].allSatisfy({ $0 == nil }) else { continue }
                // Lücken in der Vorhersage nicht überspringen.
                guard block.last!.zeit.timeIntervalSince(block.first!.zeit) == Double(dauer - 1) * 3600 else { continue }
                let temps = block.compactMap(\.temperatur)
                let winde = block.compactMap { $0.details?.windgeschwindigkeit }
                let regen = block.compactMap(\.regenwahrscheinlichkeit)
                let wertung = temps.map { abs($0 - ideal) }.reduce(0, +)
                    + winde.reduce(0, +) / 3 + Double(regen.reduce(0, +)) / 5
                alle.append(Fenster(beginn: block.first!.zeit, ende: block.last!.zeit.addingTimeInterval(3600),
                                    temperaturMin: temps.min() ?? 0, temperaturMax: temps.max() ?? 0,
                                    windMax: winde.max(), regenMax: regen.max(), wertung: wertung))
            }
        }
        var gewaehlt: [Fenster] = []
        for kandidat in alle.sorted(by: { $0.wertung < $1.wertung }) where gewaehlt.count < 3 {
            if gewaehlt.allSatisfy({ kandidat.ende <= $0.beginn || kandidat.beginn >= $0.ende }) { gewaehlt.append(kandidat) }
        }
        var hauptgrund: Grund?
        if gewaehlt.isEmpty {
            let gezaehlt = Dictionary(grouping: gruende.compactMap { $0 }.filter { $0 != .dunkel }, by: { $0 }).mapValues(\.count)
            hauptgrund = gezaehlt.max { $0.value < $1.value }?.key ?? (gruende.contains(.dunkel) ? .dunkel : nil)
        }
        return Ergebnis(fenster: gewaehlt.sorted { $0.beginn < $1.beginn }, hauptgrund: hauptgrund)
    }
}
