// Mein Wetter – Bereich „Einstellungen“ (NAVIGATION.md 3.5, D034).
// Gemeinsamer Grundblock aus LifeSettings: iCloud (Hinweis), Sicherung der Orte, Mitteilungen bei Warnungen,
// Freigabe Standort, Alle Daten löschen, Über die App.

import LifeAI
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
            Section {
                NavigationLink {
                    KIEinstellungenAnsicht(ki: dienste.ki)
                } label: {
                    LabeledContent {
                        Text(dienste.ki.eingerichtet.isEmpty ? "Aus" : "\(dienste.ki.verbrauch.prozent) %")
                    } label: {
                        Label("Wetter-Assistent", systemImage: "sparkles")
                    }
                }
                .accessibilityIdentifier("einstellung-ki")
            } header: {
                Text("KI")
            } footer: {
                Text("Claude oder ChatGPT, eigener Zugangsschlüssel, Verbrauch im Monat.")
            }
            QuellenAbschnitt(quellen: dienste.umwelt.quellen)
            ExportAbschnitt()
        }
    }

    private var konfiguration: GrundblockKonfiguration {
        let kontext = kontext
        let standort = dienste.standort
        let dienste = dienste
        return GrundblockKonfiguration(
            app: .meinWetter,
            datenquellen: [("Wetterdaten", "Deutscher Wetterdienst (DWD)"), ("Abruf über", "Bright Sky (brightsky.dev)"),
                           ("Pollenflug", "Deutscher Wetterdienst (DWD)"),
                           ("Luftqualität und UV", "Open-Meteo.com, Daten CAMS/Copernicus"),
                           ("Polarlicht", "NOAA Space Weather Prediction Center"),
                           ("Ortssuche", "Apple Karten")],
            datenHinweis: "Deine Orte und Einstellungen bleiben auf diesem Gerät. Über deine private iCloud werden nur Beträge und Anzahl der KI-Fragen abgeglichen. Es gibt kein Konto, keine Werbung und keine Auswertung.",
            freigaben: [FreigabeZeile(art: .standort, stand: { standort.freigabe },
                                      anfragen: { await standort.freigabeAnfragen() })],
            freigabenHinweis: "Der Standort wird nur während der Nutzung abgefragt, auf etwa 1 km gerundet und nicht gespeichert.",
            mitteilungen: (dienste.mitteilungen, dienste.einstellungen),
            wichtigesInRuhezeit: "Unwetterwarnungen trotzdem mit Ton",
            sperre: dienste.sperre,
            sicherung: SicherungsAnbindung(
                datenVersion: OrteSicherung.datenVersion,
                exportieren: { try OrteSicherung.exportieren(kontext, dienste: dienste) },
                wiederherstellen: { try OrteSicherung.wiederherstellen($0, datenVersion: $1, in: kontext, dienste: dienste) }),
            sicherungsStand: dienste.sicherungsStand,
            loeschenText: "Löscht alle Orte, das gespeicherte Wetter, das Archiv und die KI-Zugangsschlüssel auf diesem Gerät.",
            loeschen: {
                DatenLoeschen.alles(in: kontext)
                for dienst in KIDienst.allCases { dienste.ki.setzeSchluessel(nil, fuer: dienst) }
            })
    }
}

/// Export von Archiv und Orten (Etappe W4). Die Dateien entstehen erst beim Teilen.
private struct ExportAbschnitt: View {
    @Environment(\.modelContext) private var kontext
    /// Erst beim Erscheinen des Abschnitts erstellt, nicht bei jedem Neuzeichnen.
    @State private var archiv: ExportDatei?
    @State private var orte: ExportDatei?

    var body: some View {
        Section {
            if let archiv {
                ShareLink(item: archiv, preview: SharePreview("Archiv als CSV")) {
                    Label("Archiv als CSV exportieren", systemImage: "tablecells")
                }
                .accessibilityIdentifier("export-archiv")
            }
            if let orte {
                ShareLink(item: orte, preview: SharePreview("Orte als JSON")) {
                    Label("Orte als JSON exportieren", systemImage: "curlybraces")
                }
                .accessibilityIdentifier("export-orte")
            }
            if archiv == nil || orte == nil { ProgressView() }
        } header: {
            Text("Export")
        } footer: {
            Text("Der Export ist nicht verschlüsselt. Für eine geschützte Kopie nutze „Sicherung erstellen“.")
        }
        .task {
            archiv = ExportDatei(name: "Mein Wetter Archiv.csv", daten: Data(("\u{FEFF}" + Export.archivCSV(kontext)).utf8))
            orte = ExportDatei(name: "Mein Wetter Orte.json", daten: (try? Export.orteJSON(kontext)) ?? Data())
        }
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
            Toggle("Modellvergleich (Open-Meteo)", isOn: $quellen.modelleAn)
                .accessibilityIdentifier("quelle-modelle")
            Toggle("Regenradar (DWD über Bright Sky)", isOn: $quellen.radarAn)
                .accessibilityIdentifier("quelle-radar")
            Toggle("Warnkarte (DWD-Kartendienst)", isOn: $quellen.warnkarteAn)
                .accessibilityIdentifier("quelle-warnkarte")
            Toggle("Reisewetter und Orte im Ausland (Open-Meteo)", isOn: $quellen.weltweitAn)
                .accessibilityIdentifier("quelle-weltweit")
            Toggle("Routenwetter (Apple Karten)", isOn: $quellen.routeAn)
                .accessibilityIdentifier("quelle-route")
            Toggle("Polarlicht (NOAA)", isOn: $quellen.polarlichtAn)
                .accessibilityIdentifier("quelle-polarlicht")
        } header: {
            Text("Zusätzliche Datenquellen")
        } footer: {
            Text("Pollenflug: Die App lädt eine Datei für ganz Deutschland, ohne deinen Ort zu senden. Luftqualität und Modellvergleich: Die auf etwa 1 km gerundete Lage des Ortes geht an Open-Meteo. Regenradar: Die gerundete Lage geht an Bright Sky. Warnkarte: Nur der sichtbare Kartenausschnitt geht an den DWD; die Grundkarte kommt von Apple Karten. Reisewetter und Orte ohne nahe DWD-Station: Die gerundete Lage und der Reisezeitraum gehen an Open-Meteo. Routenwetter: Start, Ziel und Verkehrsmittel gehen an Apple Karten. Polarlicht: Für Orte nördlich des 60. Breitengrads lädt die App Dateien für die ganze Erde beim US-Wetterdienst NOAA, ohne deinen Ort zu senden. Ausgeschaltete Quellen werden nicht abgefragt.")
        }
    }
}

enum DatenLoeschen {
    /// Löscht eigene Daten und Zwischenspeicher dieser App.
    @MainActor static func alles(in kontext: ModelContext) {
        try? kontext.delete(model: Ort.self)
        try? kontext.delete(model: Wetterstand.self)
        try? kontext.delete(model: Warnstand.self)
        try? kontext.delete(model: Archivtag.self)
        try? kontext.save()
    }
}
