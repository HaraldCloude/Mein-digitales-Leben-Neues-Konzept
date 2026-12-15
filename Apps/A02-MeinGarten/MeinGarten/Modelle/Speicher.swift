// Mein Garten – Speicher (SwiftData, nur auf dem Gerät).

import Foundation
import SwiftData

enum Speicher {
    /// MG2 hat Gartenarbeit und Erledigung nur ergänzt; das übernimmt SwiftData ohne Umstellungsplan.
    enum EigeneDatenV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Beet.self, Pflanze.self, Gartenarbeit.self, Erledigung.self] }
    }

    /// - Returns: `dauerhaft` ist `false`, wenn sich der Speicher nicht öffnen ließ. Dann läuft die App mit
    ///   leerem Arbeitsspeicher und sagt das deutlich; die Datei auf dem Gerät bleibt unverändert.
    static func erstellen(nurImArbeitsspeicher: Bool) -> (speicher: ModelContainer, dauerhaft: Bool) {
        let schema = Schema(versionedSchema: EigeneDatenV1.self)
        func konfiguration(_ fluechtig: Bool) -> ModelConfiguration {
            ModelConfiguration("EigeneDaten", schema: schema, isStoredInMemoryOnly: fluechtig, cloudKitDatabase: .none)
        }
        if let speicher = try? ModelContainer(for: schema, configurations: konfiguration(nurImArbeitsspeicher)) {
            return (speicher, true)
        }
        return (try! ModelContainer(for: schema, configurations: konfiguration(true)), false)
    }
}
