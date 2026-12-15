// Mein Wetter – lädt Wetter und Warnungen und verwaltet den Zwischenspeicher (ARCHITECTURE.md 5.3, D026).
//
// Regeln:
// - Ist der gespeicherte Stand jünger als 30 Minuten, wird nicht neu geladen
//   (außer beim Herunterziehen: „Aktualisieren“).
// - Klappt das Laden nicht, zeigt die App den letzten Stand mit Hinweis.
// - Der aktuelle Standort hat keinen Zwischenspeicher (er wird nie gespeichert, D025).
// - Warnungen für gespeicherte Orte werden über das Warngebiet abgefragt; es wird beim ersten
//   Laden einmal über die Koordinaten ermittelt und beim Ort gespeichert (D042).

import Foundation
import LifeConnect
import SwiftData

/// Wofür geladen wird.
struct Ortsabfrage: Hashable, Sendable {
    /// Kennung des gespeicherten Ortes; `nil` = aktueller Standort (kein Zwischenspeicher).
    var kennung: UUID?
    var name: String
    var koordinate: Koordinate
    var warngebiet: Int?

    @MainActor init(_ ort: Ort) {
        kennung = ort.kennung
        name = ort.name
        koordinate = ort.koordinate
        warngebiet = ort.warngebiet
    }

    init(standort: Koordinate) {
        kennung = nil
        name = "Mein Standort"
        koordinate = standort.gerundet
        warngebiet = nil
    }
}

/// Was die Wetteransicht zeigt.
struct WetterAnzeige: Equatable {
    var vorhersage: Wettervorhersage
    /// Gesetzt, wenn ein älterer Stand gezeigt wird, weil das Laden nicht geklappt hat.
    var hinweis: WetterFehler?
}

/// Aktive Warnungen eines Ortes.
struct WarnAnzeige: Equatable {
    var warnungen: [Warnung]
    var abgerufenAm: Date
    var hinweis: WetterFehler?
}

@MainActor
final class WetterDienst {
    static let hoechstalter: TimeInterval = 30 * 60
    nonisolated static let tage = 7

    private let anbieter: any Wetteranbieter
    private let warnAnbieter: any Warnungsanbieter
    private let kontext: ModelContext
    private let jetzt: () -> Date
    private let kalender: Calendar

    init(anbieter: any Wetteranbieter, warnAnbieter: any Warnungsanbieter, kontext: ModelContext,
         jetzt: @escaping () -> Date = { Date() }, kalender: Calendar = .current) {
        self.anbieter = anbieter
        self.warnAnbieter = warnAnbieter
        self.kontext = kontext
        self.jetzt = jetzt
        self.kalender = kalender
    }

    // MARK: - Wetter

    /// Gespeicherter Stand ohne Laden (für den sofortigen Start der Ansicht).
    func gespeichertesWetter(_ abfrage: Ortsabfrage) -> Wettervorhersage? {
        wetterEintrag(abfrage)?.vorhersage
    }

    /// - Parameter erzwingen: `true` beim Herunterziehen; lädt auch bei frischem Stand neu.
    func wetter(_ abfrage: Ortsabfrage, erzwingen: Bool) async throws(WetterFehler) -> WetterAnzeige {
        let eintrag = wetterEintrag(abfrage)
        let gespeichert = eintrag?.vorhersage

        if !erzwingen, let gespeichert, istFrisch(gespeichert.abgerufenAm) {
            return WetterAnzeige(vorhersage: gespeichert)
        }
        do {
            let neu = try await anbieter.vorhersage(fuer: abfrage.koordinate,
                                                    ab: kalender.startOfDay(for: jetzt()), tage: Self.tage)
            if let kennung = abfrage.kennung { speichereWetter(neu, kennung: kennung, in: eintrag) }
            return WetterAnzeige(vorhersage: neu)
        } catch {
            guard let gespeichert else { throw error }
            return WetterAnzeige(vorhersage: gespeichert, hinweis: error)
        }
    }

    // MARK: - Warnungen

    func gespeicherteWarnungen(_ abfrage: Ortsabfrage) -> WarnAnzeige? {
        warnEintrag(abfrage).map { WarnAnzeige(warnungen: aktiv($0.warnungen), abgerufenAm: $0.abgerufenAm) }
    }

    func warnungen(_ abfrage: Ortsabfrage, erzwingen: Bool) async throws(WetterFehler) -> WarnAnzeige {
        let eintrag = warnEintrag(abfrage)
        if !erzwingen, let eintrag, istFrisch(eintrag.abgerufenAm) {
            return WarnAnzeige(warnungen: aktiv(eintrag.warnungen), abgerufenAm: eintrag.abgerufenAm)
        }
        let ort = abfrage.kennung.flatMap(gespeicherterOrt)
        if let ort, ort.ohneWarngebiet {
            return WarnAnzeige(warnungen: [], abgerufenAm: jetzt())   // Ausland: keine DWD-Warnungen
        }
        do {
            let warnort: Warnort = (ort?.warngebiet ?? abfrage.warngebiet).map { .warngebiet($0) }
                ?? .koordinate(abfrage.koordinate.gerundet)
            let lage = try await warnAnbieter.warnlage(fuer: warnort)
            if let ort, ort.warngebiet == nil {
                // Warngebiet einmal merken; danach gehen keine Koordinaten mehr hinaus (D042).
                if let gebiet = lage.warngebiet { ort.warngebiet = gebiet } else { ort.ohneWarngebiet = true }
            }
            if let kennung = abfrage.kennung { speichereWarnungen(lage.warnungen, kennung: kennung, in: eintrag) }
            return WarnAnzeige(warnungen: aktiv(lage.warnungen), abgerufenAm: jetzt())
        } catch {
            guard let eintrag else { throw error }
            return WarnAnzeige(warnungen: aktiv(eintrag.warnungen), abgerufenAm: eintrag.abgerufenAm, hinweis: error)
        }
    }

    /// Abgelaufene Warnungen werden nicht mehr gezeigt (DATA_MODEL.md 3.3).
    private func aktiv(_ warnungen: [Warnung]) -> [Warnung] {
        let jetzt = jetzt()
        return Warnung.sortiert(warnungen.filter { ($0.gueltigBis ?? .distantFuture) > jetzt })
    }

    // MARK: - Zwischenspeicher

    private func istFrisch(_ zeit: Date) -> Bool {
        jetzt().timeIntervalSince(zeit) < Self.hoechstalter
    }

    private func gespeicherterOrt(_ kennung: UUID) -> Ort? {
        try? kontext.fetch(FetchDescriptor<Ort>(predicate: #Predicate { $0.kennung == kennung })).first
    }

    private func wetterEintrag(_ abfrage: Ortsabfrage) -> Wetterstand? {
        guard let kennung = abfrage.kennung?.uuidString else { return nil }
        return try? kontext.fetch(FetchDescriptor<Wetterstand>(predicate: #Predicate { $0.ortKennung == kennung })).first
    }

    private func warnEintrag(_ abfrage: Ortsabfrage) -> Warnstand? {
        guard let kennung = abfrage.kennung?.uuidString else { return nil }
        return try? kontext.fetch(FetchDescriptor<Warnstand>(predicate: #Predicate { $0.ortKennung == kennung })).first
    }

    // Ein Fehler beim Speichern darf die Anzeige nicht verhindern; dann fehlt nur der Offline-Stand.
    private func speichereWetter(_ vorhersage: Wettervorhersage, kennung: UUID, in eintrag: Wetterstand?) {
        do {
            if let eintrag { try eintrag.ersetzen(durch: vorhersage) }
            else { kontext.insert(try Wetterstand(ortKennung: kennung.uuidString, vorhersage: vorhersage)) }
            try kontext.save()
        } catch { kontext.rollback() }
    }

    private func speichereWarnungen(_ warnungen: [Warnung], kennung: UUID, in eintrag: Warnstand?) {
        do {
            if let eintrag { try eintrag.ersetzen(durch: warnungen, abgerufenAm: jetzt()) }
            else { kontext.insert(try Warnstand(ortKennung: kennung.uuidString, abgerufenAm: jetzt(), warnungen: warnungen)) }
            try kontext.save()
        } catch { kontext.rollback() }
    }
}
