// Mein Wetter – bereitet das Wetter für die Ansicht auf (MVVM, ARCHITECTURE.md 2.2).

import Foundation
import LifeConnect
import Observation

@MainActor
@Observable
final class WetterViewModel {
    enum Zustand: Equatable {
        case laedt
        case bereit(WetterAnzeige)
        /// Nichts gespeichert und Laden fehlgeschlagen.
        case fehler(WetterFehler)
    }

    private(set) var zustand: Zustand = .laedt
    let ortName = Prototyport.name

    private let dienst: WetterDienst
    private let kalender: Calendar
    private let jetzt: () -> Date

    init(dienst: WetterDienst, kalender: Calendar = .current, jetzt: @escaping () -> Date = { Date() }) {
        self.dienst = dienst
        self.kalender = kalender
        self.jetzt = jetzt
        if let gespeichert = dienst.gespeicherterStand() {
            zustand = .bereit(WetterAnzeige(vorhersage: gespeichert))
        }
    }

    /// Beim Öffnen (`erzwingen: false`) und beim Herunterziehen (`erzwingen: true`).
    func aktualisieren(erzwingen: Bool) async {
        do {
            zustand = .bereit(try await dienst.laden(erzwingen: erzwingen))
        } catch {
            zustand = .fehler(error)
        }
    }

    // MARK: - Aufbereitete Werte

    var anzeige: WetterAnzeige? {
        if case .bereit(let anzeige) = zustand { anzeige } else { nil }
    }

    var tage: [Wettertag] {
        guard let anzeige else { return [] }
        return Tageswerte.berechne(aus: anzeige.vorhersage.stunden, ab: jetzt(), tage: WetterDienst.tage, kalender: kalender)
    }

    var heute: Wettertag? { tage.first }

    var stunden: [Wetterstunde] {
        guard let anzeige else { return [] }
        return Tageswerte.stundenHeuteUndMorgen(aus: anzeige.vorhersage.stunden, jetzt: jetzt(), kalender: kalender)
    }

    /// „Stand: 17:30“, bei älteren Tagen mit Datum.
    var standText: String? {
        guard let anzeige else { return nil }
        let zeit = anzeige.vorhersage.abgerufenAm
        let format: Date.FormatStyle = kalender.isDate(zeit, inSameDayAs: jetzt())
            ? .dateTime.hour().minute()
            : .dateTime.day().month().hour().minute()
        return "Stand: \(zeit.formatted(format))"
    }

    static func hinweisText(_ fehler: WetterFehler) -> String {
        switch fehler {
        case .keineVerbindung: "Keine Internetverbindung."
        case .dienstNichtErreichbar: "Der Wetterdienst ist gerade nicht erreichbar."
        case .antwortUnlesbar: "Die Antwort des Wetterdienstes war nicht lesbar."
        }
    }
}
