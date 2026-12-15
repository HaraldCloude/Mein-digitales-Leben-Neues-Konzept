// Mein Wetter – Zwischenspeicher (DATA_MODEL.md 3.2 und 3.3).
// Liegt nur auf diesem Gerät, nie in iCloud. Beim nächsten erfolgreichen Laden wird er ersetzt.

import Foundation
import LifeConnect
import SwiftData

/// Zuletzt geladene Vorhersage für einen gespeicherten Ort.
///
/// Die Vorhersage wird als Ganzes gespeichert (JSON), weil sie immer zusammen geladen,
/// angezeigt und ersetzt wird (D058).
@Model
final class Wetterstand {
    @Attribute(.unique) var ortKennung: String
    var abgerufenAm: Date
    var vorhersageDaten: Data

    init(ortKennung: String, vorhersage: Wettervorhersage) throws {
        self.ortKennung = ortKennung
        self.abgerufenAm = vorhersage.abgerufenAm
        self.vorhersageDaten = try JSONEncoder().encode(vorhersage)
    }

    var vorhersage: Wettervorhersage? {
        try? JSONDecoder().decode(Wettervorhersage.self, from: vorhersageDaten)
    }

    func ersetzen(durch neu: Wettervorhersage) throws {
        abgerufenAm = neu.abgerufenAm
        vorhersageDaten = try JSONEncoder().encode(neu)
    }
}

/// Zuletzt geladene Warnungen für einen gespeicherten Ort.
@Model
final class Warnstand {
    @Attribute(.unique) var ortKennung: String
    var abgerufenAm: Date
    var warnungenDaten: Data

    init(ortKennung: String, abgerufenAm: Date, warnungen: [Warnung]) throws {
        self.ortKennung = ortKennung
        self.abgerufenAm = abgerufenAm
        self.warnungenDaten = try JSONEncoder().encode(warnungen)
    }

    var warnungen: [Warnung] {
        (try? JSONDecoder().decode([Warnung].self, from: warnungenDaten)) ?? []
    }

    func ersetzen(durch warnungen: [Warnung], abgerufenAm: Date) throws {
        self.abgerufenAm = abgerufenAm
        self.warnungenDaten = try JSONEncoder().encode(warnungen)
    }
}

/// Die zwei Speicher der App (ARCHITECTURE.md): eigene Daten und Zwischenspeicher.
enum Speicher {
    enum EigeneDatenV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Ort.self] }
    }

    enum ZwischenspeicherV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Wetterstand.self, Warnstand.self] }
    }

    /// Wetterarchiv (Mein Wetter 2.0, W4): eigener Speicher, damit die vorhandenen Speicher unverändert bleiben.
    enum ArchivV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Archivtag.self] }
    }

    static func erstellen(nurImArbeitsspeicher: Bool) -> ModelContainer {
        let eigene = Schema(versionedSchema: EigeneDatenV1.self)
        let zwischen = Schema(versionedSchema: ZwischenspeicherV1.self)
        let archiv = Schema(versionedSchema: ArchivV1.self)
        let alles = Schema([Ort.self, Wetterstand.self, Warnstand.self, Archivtag.self])
        let konfigurationen = [
            ModelConfiguration("EigeneDaten", schema: eigene, isStoredInMemoryOnly: nurImArbeitsspeicher,
                               cloudKitDatabase: .none),
            ModelConfiguration("Zwischenspeicher", schema: zwischen, isStoredInMemoryOnly: nurImArbeitsspeicher,
                               cloudKitDatabase: .none),
            ModelConfiguration("Archiv", schema: archiv, isStoredInMemoryOnly: nurImArbeitsspeicher,
                               cloudKitDatabase: .none),
        ]
        do {
            return try ModelContainer(for: alles, configurations: konfigurationen)
        } catch {
            // Lässt sich der Speicher nicht öffnen, startet die App trotzdem; Daten gehen dann nicht verloren,
            // sie werden nur in dieser Sitzung nicht angezeigt.
            return try! ModelContainer(for: alles, configurations: ModelConfiguration(schema: alles, isStoredInMemoryOnly: true))
        }
    }
}
