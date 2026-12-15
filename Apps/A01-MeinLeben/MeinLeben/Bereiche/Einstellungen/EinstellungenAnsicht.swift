// Mein Leben – Bereich „Einstellungen“ (D034).
// Wahl der Uhr, darunter der gemeinsame Grundblock aus LifeSettings. Mein Leben speichert nur die Wahl der Uhr.

import LifeConnect
import LifeSettings
import SwiftUI

struct EinstellungenAnsicht: View {
    let kalender: any Kalenderleser
    let sperre: AppSperre
    @AppStorage(Uhrart.schluessel, store: Uhrart.speicher) private var uhr = Uhrart.digital

    var body: some View {
        LifeEinstellungen(GrundblockKonfiguration(
            app: .meinLeben,
            datenquellen: [("Termine", "Apple Kalender")],
            freigaben: [FreigabeZeile(art: .kalender, stand: { kalender.freigabe },
                                      anfragen: { await kalender.freigabeAnfragen() })],
            freigabenHinweis: "Mein Leben liest nur die heutigen Termine, um sie anzuzeigen. Nichts wird kopiert, verändert oder gespeichert.",
            mitteilungen: nil,
            sperre: sperre,
            sicherung: nil,
            loeschenText: "Setzt die Wahl der Uhr zurück. Die Sperre bleibt, wie sie ist. Deine Termine im Apple Kalender bleiben immer unberührt.",
            loeschen: { uhr = .digital })) {
                Section("Uhr auf „Heute“") {
                    Picker("Uhr", selection: $uhr) {
                        ForEach(Uhrart.allCases) { Text($0.bezeichnung).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("wahl-uhr")
                }
            }
    }
}

#Preview {
    EinstellungenAnsicht(kalender: BeispielKalender(), sperre: AppSperre())
}
