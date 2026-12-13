// Mein Wetter – berechnet Tageswerte aus Stundenwerten.
// Bright Sky liefert nur Stundenwerte (geprüft am 13.12.2026), deshalb rechnet die App.

import Foundation
import LifeConnect

enum Tageswerte {
    /// Tagsüber zählt für das Tagessymbol (6 bis 21 Uhr).
    static let tagStunden = 6...21

    /// Fasst die Stunden zu Tagen zusammen, beginnend mit dem Tag von `ab`.
    /// - Höchst- und Tiefstwert: über alle Stunden des Tages.
    /// - Regenwahrscheinlichkeit: höchster Wert des Tages.
    /// - Symbol: das häufigste Symbol tagsüber; bei Gleichstand das schwerere
    ///   (z. B. Regen vor Bewölkt). Ohne Werte tagsüber zählen alle Stunden.
    static func berechne(aus stunden: [Wetterstunde], ab: Date, tage: Int, kalender: Calendar) -> [Wettertag] {
        let beginn = kalender.startOfDay(for: ab)
        return (0..<tage).compactMap { versatz in
            guard let tag = kalender.date(byAdding: .day, value: versatz, to: beginn),
                  let naechster = kalender.date(byAdding: .day, value: 1, to: tag)
            else { return nil }
            let stundenDesTages = stunden.filter { $0.zeit >= tag && $0.zeit < naechster }
            guard !stundenDesTages.isEmpty else { return nil }

            let temperaturen = stundenDesTages.compactMap(\.temperatur)
            let tagsueber = stundenDesTages.filter { tagStunden.contains(kalender.component(.hour, from: $0.zeit)) }
            return Wettertag(
                datum: tag,
                hoechstwert: temperaturen.max(),
                tiefstwert: temperaturen.min(),
                symbol: tagessymbol(tagsueber.isEmpty ? stundenDesTages : tagsueber),
                regenwahrscheinlichkeit: stundenDesTages.compactMap(\.regenwahrscheinlichkeit).max()
            )
        }
    }

    static func tagessymbol(_ stunden: [Wetterstunde]) -> Wettersymbol {
        var anzahl: [Wettersymbol: Int] = [:]
        for stunde in stunden where stunde.symbol != .unbekannt {
            anzahl[stunde.symbol.tagVariante, default: 0] += 1
        }
        return anzahl.max { a, b in
            a.value != b.value ? a.value < b.value : a.key.schwere < b.key.schwere
        }?.key ?? .unbekannt
    }

    /// Stunden ab der laufenden Stunde bis Ende morgen (NAVIGATION.md 3.2: „stündlich für heute und morgen“).
    static func stundenHeuteUndMorgen(aus stunden: [Wetterstunde], jetzt: Date, kalender: Calendar) -> [Wetterstunde] {
        guard let stundenBeginn = kalender.dateInterval(of: .hour, for: jetzt)?.start,
              let ende = kalender.date(byAdding: .day, value: 2, to: kalender.startOfDay(for: jetzt))
        else { return [] }
        return stunden.filter { $0.zeit >= stundenBeginn && $0.zeit < ende }
    }
}
