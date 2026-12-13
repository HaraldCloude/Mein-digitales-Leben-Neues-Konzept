// Mein Wetter – bereitet Wetter und Warnungen eines Ortes für die Ansicht auf (MVVM, ARCHITECTURE.md 2.2).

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
    /// Aktive Warnungen, schwerste zuerst.
    private(set) var warnungen: [Warnung] = []
    let abfrage: Ortsabfrage

    private let dienst: WetterDienst
    private let kalender: Calendar
    private let jetzt: () -> Date

    init(dienst: WetterDienst, abfrage: Ortsabfrage, kalender: Calendar = .current, jetzt: @escaping () -> Date = { Date() }) {
        self.dienst = dienst
        self.abfrage = abfrage
        self.kalender = kalender
        self.jetzt = jetzt
        if let gespeichert = dienst.gespeichertesWetter(abfrage) {
            zustand = .bereit(WetterAnzeige(vorhersage: gespeichert))
        }
        warnungen = dienst.gespeicherteWarnungen(abfrage)?.warnungen ?? []
    }

    var ortName: String { abfrage.name }

    /// Beim Öffnen (`erzwingen: false`) und beim Herunterziehen (`erzwingen: true`).
    func aktualisieren(erzwingen: Bool) async {
        async let wetter = ladeWetter(erzwingen: erzwingen)
        async let warn = ladeWarnungen(erzwingen: erzwingen)
        zustand = await wetter
        if let neu = await warn { warnungen = neu }
    }

    private func ladeWetter(erzwingen: Bool) async -> Zustand {
        do { return .bereit(try await dienst.wetter(abfrage, erzwingen: erzwingen)) }
        catch { return .fehler(error) }
    }

    /// Warnungen sind eine Zugabe: Klappt das Laden nicht, bleiben die bisherigen stehen.
    private func ladeWarnungen(erzwingen: Bool) async -> [Warnung]? {
        try? await dienst.warnungen(abfrage, erzwingen: erzwingen).warnungen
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
        return Self.standText(anzeige.vorhersage.abgerufenAm, jetzt: jetzt(), kalender: kalender)
    }

    static func standText(_ zeit: Date, jetzt: Date, kalender: Calendar) -> String {
        let format: Date.FormatStyle = kalender.isDate(zeit, inSameDayAs: jetzt)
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
