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
        LifeEinstellungen(konfiguration) {
            Section {
                NavigationLink {
                    SportGrenzwerteAnsicht(sport: dienste.sport)
                } label: {
                    Label("Sportwetter", systemImage: "figure.outdoor.cycle")
                }
                .accessibilityIdentifier("einstellung-sport")
                NavigationLink {
                    SchwellenAnsicht(schwellen: dienste.schwellen)
                } label: {
                    Label("Eigene Schwellen", systemImage: "bell.badge")
                }
                .accessibilityIdentifier("einstellung-schwellen")
            } header: {
                Text("Garten, Sport und Schwellen")
            }
            QuellenAbschnitt(quellen: dienste.umwelt.quellen)
        }
    }

    private var konfiguration: GrundblockKonfiguration {
        let kontext = kontext
        let standort = dienste.standort
        return GrundblockKonfiguration(
            app: .meinWetter,
            datenquellen: [("Wetterdaten", "Deutscher Wetterdienst (DWD)"), ("Abruf über", "Bright Sky (brightsky.dev)"),
                           ("Pollenflug", "Deutscher Wetterdienst (DWD)"),
                           ("Luftqualität und UV", "Open-Meteo.com, Daten CAMS/Copernicus"),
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

/// Schalter für die zusätzlichen Quellen (Mein Wetter 2.0, Etappe W2).
private struct QuellenAbschnitt: View {
    @Bindable var quellen: QuellenEinstellungen

    var body: some View {
        Section {
            Toggle("Pollenflug (DWD)", isOn: $quellen.pollenAn)
                .accessibilityIdentifier("quelle-pollen")
            Toggle("Luftqualität und UV (Open-Meteo)", isOn: $quellen.luftAn)
                .accessibilityIdentifier("quelle-luft")
        } header: {
            Text("Zusätzliche Datenquellen")
        } footer: {
            Text("Pollenflug: Die App lädt eine Datei für ganz Deutschland, ohne deinen Ort zu senden. Luftqualität: Die auf etwa 1 km gerundete Lage des Ortes geht an Open-Meteo. Ausgeschaltete Quellen werden nicht abgefragt.")
        }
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
