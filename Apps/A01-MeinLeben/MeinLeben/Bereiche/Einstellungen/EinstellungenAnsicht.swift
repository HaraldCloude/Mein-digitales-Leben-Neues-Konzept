// Mein Leben – Bereich „Einstellungen“ (D034).
// Gemeinsamer Grundblock aus LifeSettings. Mein Leben speichert selbst noch keine Daten:
// „Alle Apps sichern“ braucht die Austauschablage und damit das bezahlte Apple-Entwicklerkonto (Hinweis).

import LifeConnect
import LifeSettings
import SwiftUI

struct EinstellungenAnsicht: View {
    let kalender: any Kalenderleser

    var body: some View {
        LifeEinstellungen(GrundblockKonfiguration(
            app: .meinLeben,
            datenquellen: [("Termine", "Apple Kalender")],
            freigaben: [FreigabeZeile(art: .kalender, stand: { kalender.freigabe },
                                      anfragen: { await kalender.freigabeAnfragen() })],
            freigabenHinweis: "Mein Leben liest nur die heutigen Termine, um sie anzuzeigen. Nichts wird kopiert, verändert oder gespeichert.",
            mitteilungen: nil,
            sicherung: nil,
            loeschenText: "Mein Leben speichert selbst noch keine Daten. Deine Termine im Apple Kalender bleiben immer unberührt.",
            loeschen: {}))
    }
}

#Preview {
    EinstellungenAnsicht(kalender: BeispielKalender())
}
