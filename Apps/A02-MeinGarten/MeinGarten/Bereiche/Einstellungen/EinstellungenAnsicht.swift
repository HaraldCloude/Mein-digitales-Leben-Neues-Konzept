// Mein Garten – Bereich „Einstellungen“ (D034): gemeinsamer Grundblock aus LifeSettings.
// Mitteilungen kommen mit den Gartenarbeiten (Etappe MG2) dazu.

import LifeConnect
import LifeSettings
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    @Environment(\.modelContext) private var kontext
    @State private var fehler = false

    var body: some View {
        LifeEinstellungen(konfiguration)
            .fehlerHinweis($fehler)
    }

    private var konfiguration: GrundblockKonfiguration {
        let kontext = kontext
        return GrundblockKonfiguration(
            app: .meinGarten,
            datenquellen: [("Daten", "nur deine Eingaben")],
            datenHinweis: "Deine Beete und Pflanzen bleiben auf diesem Gerät. Die App ruft nichts aus dem Internet ab. Es gibt kein Konto, keine Werbung und keine Auswertung.",
            freigaben: [],
            mitteilungen: nil,
            sicherung: SicherungsAnbindung(
                datenVersion: GartenSicherung.datenVersion,
                exportieren: { try GartenSicherung.exportieren(kontext) },
                wiederherstellen: { try GartenSicherung.wiederherstellen($0, datenVersion: $1, in: kontext) }),
            loeschenText: "Löscht alle Beete und Pflanzen auf diesem Gerät.",
            loeschen: {
                do { try GartenDienst(kontext: kontext).allesLoeschen() } catch { fehler = true }
            })
    }
}
