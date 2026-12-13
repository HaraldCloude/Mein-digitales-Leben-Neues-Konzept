// Mein Wetter – Zwischenspeicher für den zuletzt geladenen Wetterstand (DATA_MODEL.md 3.2).
// Liegt nur auf diesem Gerät, nie in iCloud. Beim nächsten erfolgreichen Laden wird er ersetzt.

import Foundation
import LifeConnect
import SwiftData

/// Zuletzt geladene Vorhersage für einen Ort.
///
/// Die Vorhersage wird als Ganzes gespeichert (JSON), weil sie immer zusammen geladen,
/// angezeigt und ersetzt wird. Versionsnummer siehe `Zwischenspeicher.Version1`.
@Model
final class Wetterstand {
    /// Kennung des Ortes. Im Prototyp gibt es nur den festen Ort (`Prototyport`).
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

/// Speicher für Daten, die nur zwischengespeichert werden (ARCHITECTURE.md: zwei Speicher je App).
enum Zwischenspeicher {
    enum Version1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { [Wetterstand.self] }
    }

    static func erstellen(nurImArbeitsspeicher: Bool) -> ModelContainer {
        let schema = Schema(versionedSchema: Version1.self)
        let konfiguration = ModelConfiguration(
            "Zwischenspeicher",
            schema: schema,
            isStoredInMemoryOnly: nurImArbeitsspeicher,
            allowsSave: true,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: konfiguration)
        } catch {
            // Der Zwischenspeicher ist entbehrlich: Lässt er sich nicht öffnen, arbeitet die App ohne ihn.
            return try! ModelContainer(
                for: schema,
                configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            )
        }
    }
}
