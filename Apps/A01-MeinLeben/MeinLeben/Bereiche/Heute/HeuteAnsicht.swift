// Mein Leben – Bereich „Heute“ (NAVIGATION.md 2.2).
// Ganz oben Wochentag, Datum, Kalenderwoche und Uhrzeit (DatumUndUhr.swift).
// Vier Kacheln (Wetter, Termine, Tägliche Aufgaben, Nachrichten), darunter die App-Symbole.
//
// Wetter: kommt über die Austauschablage (LifeConnect) von Mein Wetter, seit D100 über die App-Gruppe.
// Ohne Zugang zur App-Gruppe zeigt die Kachel einen Hinweis (D032).
// Aufgaben und Nachrichten: Es gibt noch keine App, die etwas meldet (D014).

import LifeConnect
import LifeDesign
import LifeTime
import SwiftUI

struct HeuteAnsicht: View {
    let kalender: any Kalenderleser
    let ablage: any Austauschablage
    @Environment(Navigation.self) private var navigation
    private let spalten = [GridItem(.adaptive(minimum: 96), spacing: 16)]
    /// iPhone: Kacheln untereinander. iPad und Mac: zwei Spalten, sobald Platz ist (NAVIGATION.md 4).
    private let kachelSpalten = [GridItem(.adaptive(minimum: 320), spacing: LifeMass.kartenAbstand, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: LifeMass.kartenAbstand) {
                    DatumUndUhr()
                    LazyVGrid(columns: kachelSpalten, spacing: LifeMass.kartenAbstand) {
                        WetterKachel(ablage: ablage)
                        TermineKachel(kalender: kalender)
                        LifeCard("Tägliche Aufgaben", symbol: "checklist", farbe: LifeTheme.meinLeben.farbe) {
                            KachelHinweis("Noch keine Aufgaben. Aufgaben melden später die Apps, zum Beispiel „Gießen – Mein Garten“.")
                        }
                        LifeCard("Nachrichten", symbol: "bell.badge", farbe: LifeTheme.meinLeben.farbe) {
                            KachelHinweis("Noch keine Nachrichten. Hier erscheinen später Mitteilungen deiner Apps.")
                        }
                    }
                    // ⌘R (Mac, iPad mit Tastatur): Kacheln neu laden.
                    .id(navigation.aktualisierung)

                    Text("Apps")
                        .font(.headline)
                        .padding(.top, 8)
                    LazyVGrid(columns: spalten, alignment: .leading, spacing: 20) {
                        ForEach(AppKatalog.verfuegbareFuerHeute) { AppSymbol(app: $0) }
                    }
                }
                .padding()
                .frame(maxWidth: LifeMass.inhaltBreiteMax)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Heute")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)              // damit Datum und Uhr ganz oben stehen
            #endif
        }
    }
}

/// Hinweistext in einer Kachel.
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

/// Wetter-Kachel: Kurzinfo von Mein Wetter oder Hinweis, dazu Sprung zu Mein Wetter.
private struct WetterKachel: View {
    let ablage: any Austauschablage
    @Environment(\.openURL) private var oeffnen
    @Environment(\.scenePhase) private var phase
    @State private var wetter: WetterKurzinfo?
    @State private var nichtInstalliert = false

    var body: some View {
        LifeCard("Wetter", symbol: LifeTheme.meinWetter.symbol, farbe: LifeTheme.meinWetter.farbe) {
            if let wetter {
                WetterKurzAnsicht(wetter: wetter)
            } else if ablage.istVerfuegbar {
                KachelHinweis("Noch kein Wetter. Öffne Mein Wetter einmal und lege deinen Wohnort fest.")
            } else {
                KachelHinweis("Das Wetter ist hier gerade nicht verfügbar, weil diese Version der App keinen Zugang zum Datenaustausch hat.")
            }
            Button("Mein Wetter öffnen") {
                guard let adresse = AppKennung.meinWetter.adresse else { return }
                oeffnen(adresse) { if !$0 { nichtInstalliert = true } }
            }
            .buttonStyle(.bordered)
        }
        .alert("Mein Wetter ist auf diesem Gerät nicht installiert.", isPresented: $nichtInstalliert) {
            Button("OK", role: .cancel) {}
        }
        .onAppear(perform: laden)
        .onChange(of: phase) { if phase == .active { laden() } }
    }

    /// Liest die Ablage beim Öffnen und beim Zurückkehren in die App (ARCHITECTURE.md 3.1).
    private func laden() {
        wetter = ablage.lesenAlle().first { $0.appNummer == AppKennung.meinWetter.nummer }?.wetter
    }
}

private struct WetterKurzAnsicht: View {
    let wetter: WetterKurzinfo

    private func grad(_ wert: Double?) -> String {
        wert.map { "\(Int($0.rounded()))°" } ?? "–"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(wetter.ort).font(.headline)
                Spacer()
                Text(grad(wetter.temperatur)).font(.title.weight(.light))
            }
            Text("\(wetter.symbol.bezeichnung) · H: \(grad(wetter.hoechstwert))  T: \(grad(wetter.tiefstwert))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let warnung = wetter.warnung {
                LifeNotice(.warnung, warnung)
            }
            LifeStaleLabel(Zeitangaben().stand(wetter.stand))
        }
        .accessibilityElement(children: .combine)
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
        LifeCard("Termine", symbol: "calendar", farbe: LifeTheme.meinLeben.farbe) {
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
            Text(termin.ganztaegig ? "ganztägig" : Zeitangaben().uhrzeit(termin.beginn))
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
    HeuteAnsicht(kalender: BeispielKalender(), ablage: OrdnerAblage(ordner: nil))
        .environment(Navigation())
}
