// Mein Garten – Speicher (SwiftData, nur auf dem Gerät).

import Foundation
import SwiftData

enum Speicher {
    /// MG2 hat Gartenarbeit und Erledigung nur ergänzt; das übernimmt SwiftData ohne Umstellungsplan.
    enum EigeneDatenV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Beet.self, Pflanze.self, Gartenarbeit.self, Erledigung.self] }
    }

    /// `groupContainer: .none` ist wichtig: Ohne diese Angabe legt SwiftData die Datei in den Ordner der App-Gruppe,
    /// sobald die App eine hat. Dort heißt der Speicher von Mein Wetter genauso, und beide Apps würden sich
    /// gegenseitig die Daten löschen (D106).
    static func konfiguration(fluechtig: Bool) -> ModelConfiguration {
        ModelConfiguration("EigeneDaten", schema: Schema(versionedSchema: EigeneDatenV1.self), isStoredInMemoryOnly: fluechtig,
                           groupContainer: .none, cloudKitDatabase: .none)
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
