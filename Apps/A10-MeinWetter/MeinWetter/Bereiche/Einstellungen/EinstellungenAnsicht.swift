// Mein Wetter – Bereich „Einstellungen“ (NAVIGATION.md 3.5, D034).
// Gemeinsamer Grundblock aus LifeSettings: iCloud (Hinweis), Sicherung der Orte, Mitteilungen bei Warnungen,
// Freigabe Standort, Alle Daten löschen, Über die App.

import LifeConnect
import LifeSettings
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext

    var body: some View {
        LifeEinstellungen(konfiguration)
    }

    private var konfiguration: GrundblockKonfiguration {
        let kontext = kontext
        let standort = dienste.standort
        return GrundblockKonfiguration(
            app: .meinWetter,
            datenquellen: [("Wetterdaten", "Deutscher Wetterdienst (DWD)"), ("Abruf über", "Bright Sky (brightsky.dev)"),
                           ("Ortssuche", "Apple Karten")],
            freigaben: [FreigabeZeile(art: .standort, stand: { standort.freigabe },
                                      anfragen: { await standort.freigabeAnfragen() })],
            freigabenHinweis: "Der Standort wird nur während der Nutzung abgefragt, auf etwa 1 km gerundet und nicht gespeichert.",
            mitteilungen: (dienste.mitteilungen, dienste.einstellungen),
            sicherung: SicherungsAnbindung(
                datenVersion: OrteSicherung.datenVersion,
                exportieren: { try OrteSicherung.exportieren(kontext) },
                wiederherstellen: { try OrteSicherung.wiederherstellen($0, datenVersion: $1, in: kontext) }),
            sicherungsStand: dienste.sicherungsStand,
            loeschenText: "Löscht alle Orte und das gespeicherte Wetter auf diesem Gerät.",
            loeschen: { DatenLoeschen.alles(in: kontext) })
    }
}

enum DatenLoeschen {
    /// Löscht eigene Daten und Zwischenspeicher dieser App.
    @MainActor static func alles(in kontext: ModelContext) {
        try? kontext.delete(model: Ort.self)
        try? kontext.delete(model: Wetterstand.self)
        try? kontext.delete(model: Warnstand.self)
        try? kontext.save()
    }
}
