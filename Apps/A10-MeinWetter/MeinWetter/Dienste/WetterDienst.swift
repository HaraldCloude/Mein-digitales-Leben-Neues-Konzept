// Mein Wetter – lädt das Wetter und verwaltet den Zwischenspeicher (ARCHITECTURE.md 5.3, D026).
//
// Regeln:
// - Ist der gespeicherte Stand jünger als 30 Minuten, wird nicht neu geladen
//   (außer beim Herunterziehen: „Aktualisieren“).
// - Klappt das Laden nicht, zeigt die App den letzten Stand mit Hinweis.
// - Gibt es keinen Stand, erscheint nur der Hinweis.

import Foundation
import LifeConnect
import SwiftData

/// Was die Wetteransicht zeigt.
struct WetterAnzeige: Equatable {
    var vorhersage: Wettervorhersage
    /// Gesetzt, wenn ein älterer Stand gezeigt wird, weil das Laden nicht geklappt hat.
    var hinweis: WetterFehler?
}

@MainActor
final class WetterDienst {
    static let hoechstalter: TimeInterval = 30 * 60
    static let tage = 7

    private let anbieter: any Wetteranbieter
    private let kontext: ModelContext
    private let jetzt: () -> Date
    private let kalender: Calendar

    init(anbieter: any Wetteranbieter, kontext: ModelContext,
         jetzt: @escaping () -> Date = { Date() }, kalender: Calendar = .current) {
        self.anbieter = anbieter
        self.kontext = kontext
        self.jetzt = jetzt
        self.kalender = kalender
    }

    /// Gespeicherter Stand ohne Laden (für den sofortigen Start der Ansicht).
    func gespeicherterStand() -> Wettervorhersage? {
        gespeicherterEintrag()?.vorhersage
    }

    /// Lädt das Wetter für den festen Ort des Prototyps.
    /// - Parameter erzwingen: `true` beim Herunterziehen; lädt auch bei frischem Stand neu.
    func laden(erzwingen: Bool) async throws(WetterFehler) -> WetterAnzeige {
        let eintrag = gespeicherterEintrag()
        let gespeichert = eintrag?.vorhersage

        if !erzwingen, let gespeichert, jetzt().timeIntervalSince(gespeichert.abgerufenAm) < Self.hoechstalter {
            return WetterAnzeige(vorhersage: gespeichert)
        }

        do {
            let neu = try await anbieter.vorhersage(
                fuer: Prototyport.koordinate,
                ab: kalender.startOfDay(for: jetzt()),
                tage: Self.tage
            )
            speichern(neu, in: eintrag)
            return WetterAnzeige(vorhersage: neu)
        } catch {
            guard let gespeichert else { throw error }
            return WetterAnzeige(vorhersage: gespeichert, hinweis: error)
        }
    }

    // MARK: - Zwischenspeicher

    private func gespeicherterEintrag() -> Wetterstand? {
        let kennung = Prototyport.kennung
        let abfrage = FetchDescriptor<Wetterstand>(predicate: #Predicate { $0.ortKennung == kennung })
        return try? kontext.fetch(abfrage).first
    }

    private func speichern(_ vorhersage: Wettervorhersage, in eintrag: Wetterstand?) {
        // Ein Fehler beim Speichern darf die Anzeige nicht verhindern; dann fehlt nur der Offline-Stand.
        do {
            if let eintrag {
                try eintrag.ersetzen(durch: vorhersage)
            } else {
                kontext.insert(try Wetterstand(ortKennung: Prototyport.kennung, vorhersage: vorhersage))
            }
            try kontext.save()
        } catch {
            kontext.rollback()
        }
    }
}
