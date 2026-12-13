// Mein Wetter – Bereich „Einstellungen“ (NAVIGATION.md 3.5).
// Freigaben, Über die App (mit Datenquelle), Alle Daten löschen.

import LifeConnect
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext
    @Environment(\.openURL) private var oeffneURL
    @State private var standort: Freigabe = .nichtGefragt
    @State private var fragtLoeschen = false
    @State private var geloescht = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent {
                        Text(standort.text)
                    } label: {
                        Label("Standort", systemImage: "location.fill")
                    }
                    .accessibilityIdentifier("freigabe-standort")
                    if standort == .nichtGefragt {
                        Button("Standort freigeben") {
                            Task { standort = await dienste.standort.freigabeAnfragen() }
                        }
                    } else {
                        Button("In den Systemeinstellungen ändern") { systemEinstellungen() }
                    }
                } header: {
                    Text("Freigaben")
                } footer: {
                    Text("Der Standort wird nur während der Nutzung abgefragt, auf etwa 1 km gerundet und nicht gespeichert.")
                }

                Section("Über die App") {
                    LabeledContent("App", value: "Mein Wetter")
                    LabeledContent("Version", value: Self.version)
                    LabeledContent("Wetterdaten", value: "Deutscher Wetterdienst (DWD)")
                    LabeledContent("Abruf über", value: "Bright Sky (brightsky.dev)")
                    LabeledContent("Ortssuche", value: "Apple Karten")
                    Text("Deine Orte bleiben auf diesem Gerät. Es gibt kein Konto, keine Werbung und keine Auswertung.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("Alle Daten löschen", role: .destructive) { fragtLoeschen = true }
                        .accessibilityIdentifier("alle-daten-loeschen")
                } footer: {
                    Text(geloescht ? "Alle Daten wurden gelöscht." : "Löscht alle Orte und das gespeicherte Wetter auf diesem Gerät.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Einstellungen")
            .confirmationDialog("Alle Daten löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
                Button("Alle Daten löschen", role: .destructive) { allesLoeschen() }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Alle Orte und das gespeicherte Wetter werden gelöscht. Das lässt sich nicht rückgängig machen.")
            }
        }
        .onAppear { standort = dienste.standort.freigabe }
    }

    static var version: String {
        let info = Bundle.main.infoDictionary
        let nummer = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(nummer) (\(build))"
    }

    private func allesLoeschen() {
        DatenLoeschen.alles(in: kontext)
        geloescht = true
    }

    private func systemEinstellungen() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) { oeffneURL(url) }
        #else
        if let url = FreigabeArt.standort.macEinstellungen { oeffneURL(url) }
        #endif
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
