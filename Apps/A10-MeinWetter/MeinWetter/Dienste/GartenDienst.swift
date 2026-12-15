// Mein Wetter – lädt für Garten-Orte die Werte der letzten 3 Tage (Etappe W3).
// Gleiche Quelle und gleiche Anfrage wie die Vorhersage (Bright Sky), nur mit früherem Datum (D092).
// Zwischenspeicher nur im Arbeitsspeicher, eine Stunde.

import Foundation
import LifeConnect

@MainActor
final class GartenDienst {
    static let hoechstalter: TimeInterval = 3600
    private let anbieter: any Wetteranbieter
    private let jetzt: () -> Date
    private var vergangen: [Koordinate: (stunden: [Wetterstunde], zeit: Date)] = [:]

    init(anbieter: any Wetteranbieter, jetzt: @escaping () -> Date = { Date() }) {
        self.anbieter = anbieter
        self.jetzt = jetzt
    }

    /// Stundenwerte der letzten drei Kalendertage.
    func letzteTage(_ koordinate: Koordinate, kalender: Calendar) async throws(WetterFehler) -> [Wetterstunde] {
        if let gespeichert = vergangen[koordinate], jetzt().timeIntervalSince(gespeichert.zeit) < Self.hoechstalter {
            return gespeichert.stunden
        }
        let heute = kalender.startOfDay(for: jetzt())
        let ab = kalender.date(byAdding: .day, value: -3, to: heute)!
        let stunden = try await anbieter.vorhersage(fuer: koordinate, ab: ab, tage: 3).stunden.filter { $0.zeit < heute }
        vergangen[koordinate] = (stunden, jetzt())
        return stunden
    }
}
