// Mein Leben – Bereich „Heute“ (NAVIGATION.md 2.2).
// Vier Kacheln (Wetter, Termine, Tägliche Aufgaben, Nachrichten), darunter die App-Symbole.
//
// Wetter: Ohne bezahltes Apple-Entwicklerkonto gibt es keine gemeinsame Austauschablage (O16).
// Die Kachel zeigt deshalb einen Hinweis und öffnet Mein Wetter (D032).
// Aufgaben und Nachrichten: Es gibt noch keine App, die etwas meldet (D014).

import LifeConnect
import SwiftUI

struct HeuteAnsicht: View {
    let kalender: any Kalenderleser
    private let spalten = [GridItem(.adaptive(minimum: 96), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    WetterKachel()
                    TermineKachel(kalender: kalender)
                    Kachel(titel: "Tägliche Aufgaben", symbol: "checklist", farbe: .green) {
                        KachelHinweis("Noch keine Aufgaben. Aufgaben melden später die Apps, zum Beispiel „Gießen – Mein Garten“.")
                    }
                    Kachel(titel: "Nachrichten", symbol: "bell.badge", farbe: .orange) {
                        KachelHinweis("Noch keine Nachrichten. Hier erscheinen später Mitteilungen deiner Apps.")
                    }

                    Text("Apps")
                        .font(.headline)
                        .padding(.top, 8)
                    LazyVGrid(columns: spalten, alignment: .leading, spacing: 20) {
                        ForEach(AppKatalog.verfuegbareFuerHeute) { AppSymbol(app: $0) }
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Heute")
        }
    }
}

/// Rahmen einer Kachel: Kopfzeile mit Symbol und Titel, darunter der Inhalt.
struct Kachel<Inhalt: View>: View {
    let titel: String
    let symbol: String
    let farbe: Color
    @ViewBuilder let inhalt: Inhalt

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(titel, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(farbe)
            inhalt
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("kachel-\(titel)")
    }
}

struct KachelHinweis: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Wetter-Kachel: Hinweis und Sprung zu Mein Wetter.
private struct WetterKachel: View {
    @Environment(\.openURL) private var oeffnen
    @State private var nichtInstalliert = false

    var body: some View {
        Kachel(titel: "Wetter", symbol: "cloud.sun.fill", farbe: .blue) {
            KachelHinweis("Das Wetter erscheint hier, sobald die Apps Daten austauschen können. Dafür ist das Apple-Entwicklerkonto nötig.")
            Button("Mein Wetter öffnen") {
                guard let adresse = URL(string: "meinwetter://wetter") else { return }
                oeffnen(adresse) { if !$0 { nichtInstalliert = true } }
            }
            .buttonStyle(.bordered)
        }
        .alert("Mein Wetter ist auf diesem Gerät nicht installiert.", isPresented: $nichtInstalliert) {
            Button("OK", role: .cancel) {}
        }
    }
}

/// Termine-Kachel: heutige Termine aus dem Apple Kalender, nur Anzeige (D012).
private struct TermineKachel: View {
    let kalender: any Kalenderleser
    @Environment(\.calendar) private var kalenderSystem
    @Environment(\.scenePhase) private var phase
    @State private var freigabe: Freigabe = .nichtGefragt
    @State private var termine: [Termin] = []

    var body: some View {
        Kachel(titel: "Termine", symbol: "calendar", farbe: .red) {
            switch freigabe {
            case .nichtGefragt:
                KachelHinweis("Mein Leben kann deine heutigen Termine aus dem Apple Kalender zeigen. Sie werden nur angezeigt, nicht kopiert.")
                Button("Kalender freigeben") {
                    Task {
                        freigabe = await kalender.freigabeAnfragen()
                        laden()
                    }
                }
                .buttonStyle(.bordered)
            case .abgelehnt:
                KachelHinweis("Kein Zugriff auf den Kalender. Du kannst ihn in den Einstellungen freigeben.")
            case .erteilt:
                if termine.isEmpty {
                    KachelHinweis("Heute keine Termine.")
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(termine.prefix(6)) { TerminZeile(termin: $0) }
                        if termine.count > 6 {
                            Text("und \(termine.count - 6) weitere").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Button("Kalender öffnen") { KalenderApp.oeffnen() }
                    .buttonStyle(.bordered)
            }
        }
        .onAppear(perform: laden)
        .onChange(of: phase) { if phase == .active { laden() } }
    }

    private func laden() {
        freigabe = kalender.freigabe
        termine = kalender.termine(am: Date(), kalender: kalenderSystem)
    }
}

private struct TerminZeile: View {
    let termin: Termin

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(termin.ganztaegig ? "ganztägig" : termin.beginn.formatted(.dateTime.hour().minute()))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 70, alignment: .leading)
            Text(termin.titel)
                .font(.callout)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Öffnet die Kalender-App von Apple.
enum KalenderApp {
    @MainActor static func oeffnen() {
        #if os(iOS)
        if let url = URL(string: "calshow://") { UIApplication.shared.open(url) }
        #elseif os(macOS)
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
        #endif
    }
}

#Preview {
    HeuteAnsicht(kalender: BeispielKalender())
}
