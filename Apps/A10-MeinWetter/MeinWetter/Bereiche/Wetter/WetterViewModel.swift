// Mein Wetter – bereitet Wetter und Warnungen eines Ortes für die Ansicht auf (MVVM, ARCHITECTURE.md 2.2).

import Foundation
import LifeConnect
import LifeTime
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

    /// Alle Stunden der Vorhersage (für Tagessummen).
    var alleStunden: [Wetterstunde] { anzeige?.vorhersage.stunden ?? [] }

    /// Weitere Werte für „jetzt“: die Messung, sonst die laufende Stunde der Vorhersage.
    var jetztDetails: Wetterdetails? {
        guard let anzeige else { return nil }
        if let gemessen = anzeige.vorhersage.aktuell.details, gemessen != Wetterdetails() { return gemessen }
        let beginn = kalender.dateInterval(of: .hour, for: jetzt())?.start
        return anzeige.vorhersage.stunden.first { $0.zeit == beginn }?.details
    }

    var gefuehlteTemperatur: Double? {
        Wetterrechnung.gefuehlteTemperatur(temperatur: anzeige?.vorhersage.aktuell.temperatur,
                                           wind: jetztDetails?.windgeschwindigkeit, luftfeuchte: jetztDetails?.luftfeuchte)
    }

    var naechsteStunde: Wetterrechnung.NaechsteStunde? {
        Wetterrechnung.naechsteStunde(stunden: alleStunden, jetzt: jetzt(), kalender: kalender)
    }

    var drucktendenz: Wetterrechnung.Drucktendenz? {
        Wetterrechnung.drucktendenz(stunden: alleStunden, jetzt: jetzt(), kalender: kalender)
    }

    var sonnenstundenHeute: Double? {
        Wetterrechnung.sonnenstunden(stunden: alleStunden, am: jetzt(), kalender: kalender)
    }

    var sonnenstundenMorgen: Double? {
        guard let morgen = kalender.date(byAdding: .day, value: 1, to: jetzt()) else { return nil }
        return Wetterrechnung.sonnenstunden(stunden: alleStunden, am: morgen, kalender: kalender)
    }

    var niederschlagHeute: Double? {
        Wetterrechnung.niederschlagssumme(stunden: alleStunden, am: jetzt(), kalender: kalender)
    }

    var staerksteBoeeHeute: Double? {
        Wetterrechnung.staerksteBoee(stunden: alleStunden, am: jetzt(), kalender: kalender)
    }

    var stunden: [Wetterstunde] {
        guard let anzeige else { return [] }
        return Tageswerte.stundenHeuteUndMorgen(aus: anzeige.vorhersage.stunden, jetzt: jetzt(), kalender: kalender)
    }

    /// „Stand: vor 10 Min.“ usw. (LifeTime).
    func standText(jetzt: Date) -> String? {
        guard let anzeige else { return nil }
        return Zeitangaben(kalender: kalender).stand(anzeige.vorhersage.abgerufenAm, jetzt: jetzt)
    }

    var standText: String? { standText(jetzt: jetzt()) }

    static func hinweisText(_ fehler: WetterFehler) -> String {
        switch fehler {
        case .keineVerbindung: "Keine Internetverbindung."
        case .dienstNichtErreichbar: "Der Wetterdienst ist gerade nicht erreichbar."
        case .antwortUnlesbar: "Die Antwort des Wetterdienstes war nicht lesbar."
        }
    }
}
