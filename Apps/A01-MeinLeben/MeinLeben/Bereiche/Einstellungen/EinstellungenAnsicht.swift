// Mein Leben – Bereich „Einstellungen“ (D034, Grundblock: Freigaben, Über die App, Daten löschen).
// iCloud, Sicherung und Mitteilungen kommen mit den Paketen LifeSettings/LifeBackup/LifeNotify (P11).

import LifeConnect
import SwiftUI

struct EinstellungenAnsicht: View {
    let kalender: any Kalenderleser
    @Environment(\.openURL) private var oeffneURL
    @State private var freigabe: Freigabe = .nichtGefragt
    @State private var fragtLoeschen = false
    @State private var geloescht = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent {
                        Text(freigabe.text)
                    } label: {
                        Label("Kalender", systemImage: "calendar")
                    }
                    .accessibilityIdentifier("freigabe-kalender")
                    if freigabe == .nichtGefragt {
                        Button("Kalender freigeben") {
                            Task { freigabe = await kalender.freigabeAnfragen() }
                        }
                    } else {
                        Button("In den Systemeinstellungen ändern") { systemEinstellungen() }
                    }
                } header: {
                    Text("Freigaben")
                } footer: {
                    Text("Mein Leben liest nur die heutigen Termine, um sie anzuzeigen. Nichts wird kopiert, verändert oder gespeichert.")
                }

                Section("Über die App") {
                    LabeledContent("App", value: "Mein Leben")
                    LabeledContent("Version", value: Self.version)
                    LabeledContent("Termine", value: "Apple Kalender")
                    Text("Deine Daten bleiben auf diesem Gerät. Es gibt kein Konto, keine Werbung und keine Auswertung.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("Alle Daten löschen", role: .destructive) { fragtLoeschen = true }
                        .accessibilityIdentifier("alle-daten-loeschen")
                } footer: {
                    Text(geloescht
                         ? "Alle Daten wurden gelöscht."
                         : "Mein Leben speichert selbst noch keine Daten. Deine Termine im Apple Kalender bleiben immer unberührt.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Einstellungen")
            .confirmationDialog("Alle Daten löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
                Button("Alle Daten löschen", role: .destructive) { geloescht = true }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Alle Daten von Mein Leben auf diesem Gerät werden gelöscht. Der Apple Kalender bleibt unberührt.")
            }
        }
        .onAppear { freigabe = kalender.freigabe }
    }

    static var version: String {
        let info = Bundle.main.infoDictionary
        let nummer = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(nummer) (\(build))"
    }

    private func systemEinstellungen() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) { oeffneURL(url) }
        #else
        if let url = FreigabeArt.kalender.macEinstellungen { oeffneURL(url) }
        #endif
    }
}

#Preview {
    EinstellungenAnsicht(kalender: BeispielKalender())
}
