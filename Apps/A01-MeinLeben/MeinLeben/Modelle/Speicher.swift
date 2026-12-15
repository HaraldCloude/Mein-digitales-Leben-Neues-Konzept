// Mein Leben – Speicher für die eigenen Einträge (SwiftData, nur auf dem Gerät), seit Etappe ML2.

import Foundation
import SwiftData

enum Speicher {
    /// ML3 (Termine) hat nur ergänzt; das übernimmt SwiftData ohne Umstellungsplan.
    enum EigeneDatenV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Aufgabe.self, Abschluss.self, Aufgabenvorlage.self, Kalendertermin.self] }
    }

    /// `groupContainer: .none`: sonst landet die Datei im gemeinsamen Ordner der App-Gruppe und die Apps
    /// überschreiben sich gegenseitig (D106).
    static func konfiguration(fluechtig: Bool) -> ModelConfiguration {
        ModelConfiguration("EigeneDaten", schema: Schema(versionedSchema: EigeneDatenV1.self), isStoredInMemoryOnly: fluechtig,
                           groupContainer: .none, cloudKitDatabase: .none)
    }

    /// Löscht alle eigenen Daten; schlägt es fehl, bleibt alles, wie es war.
    @MainActor static func leeren(_ kontext: ModelContext) throws {
        try kontext.speichernd {
            try AufgabenDienst(kontext: kontext).leeren()
            try TerminDienst(kontext: kontext).leeren()
        }
    }

    /// - Returns: `dauerhaft` ist `false`, wenn sich der Speicher nicht öffnen ließ. Dann läuft die App mit
    ///   leerem Arbeitsspeicher und sagt das deutlich; die Datei auf dem Gerät bleibt unverändert.
    static func erstellen(nurImArbeitsspeicher: Bool) -> (speicher: ModelContainer, dauerhaft: Bool) {
        let schema = Schema(versionedSchema: EigeneDatenV1.self)
        if let speicher = try? ModelContainer(for: schema, configurations: konfiguration(fluechtig: nurImArbeitsspeicher)) {
            return (speicher, true)
        }
        return (try! ModelContainer(for: schema, configurations: konfiguration(fluechtig: true)), false)
    }
}
