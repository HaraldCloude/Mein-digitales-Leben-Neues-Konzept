// Mein Garten – Speicher (SwiftData, nur auf dem Gerät).

import Foundation
import SwiftData

enum Speicher {
    /// MG2 (Arbeiten, Verlauf), MG4 (Gärten, Bereiche, Vorlagen), MG5 (Bestand, Fotos, Wünsche, Steckbriefe),
    /// MG7 (Ernte, Gartenbestand), MG8 (Anbauplan, Anzucht), MG9 (Arbeitsvorlagen, Wasser, Boden, Kompost), MG10 (Gartenplan, Pflanzplan)
    /// MG11 (Blühbeobachtungen, Staudenkombinationen)
    /// und MG12 (Gesundheitsfälle, Tagebuch, Fotos dazu) haben nur ergänzt; das übernimmt SwiftData ohne Umstellungsplan.
    enum EigeneDatenV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] { 
            [Garten.self, Gartenbereich.self, Beetvorlage.self, Beet.self, Pflanze.self, Gartenarbeit.self, Erledigung.self,
             Bestandsbewegung.self, Pflanzenfoto.self, Pflanzenwunsch.self, EigenerSteckbrief.self,
             Ernte.self, Verwendung.self, Lagerartikel.self, Lagerbewegung.self, Keimtest.self, Ausleihe.self,
             Anbau.self, Anzucht.self,
             EigeneArbeitsvorlage.self, Wassereintrag.self, Bodenmessung.self, Bodengabe.self, Kompost.self, Kompostereignis.self,
             Planobjekt.self, Pflanzgruppe.self,
             Bluehbeobachtung.self, Staudenmischung.self,
             Gesundheitsfall.self, Tagebucheintrag.self, Gartenbild.self]
        }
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
    @MainActor static func erstellen(nurImArbeitsspeicher: Bool) -> (speicher: ModelContainer, dauerhaft: Bool) {
        let schema = Schema(versionedSchema: EigeneDatenV1.self)
        if let speicher = try? ModelContainer(for: schema, configurations: konfiguration(fluechtig: nurImArbeitsspeicher)) {
            // Beete aus MG1 bis MG3 bekommen einen Garten. Gelingt das nicht, bleibt der alte Stand bis zum nächsten Start.
            if !nurImArbeitsspeicher {
                try? GartenDienst(kontext: speicher.mainContext).ergaenzen()
                try? GartenDienst(kontext: speicher.mainContext).papierkorbAufraeumen()
            }
            return (speicher, true)
        }
        return (try! ModelContainer(for: schema, configurations: konfiguration(fluechtig: true)), false)
    }
}
