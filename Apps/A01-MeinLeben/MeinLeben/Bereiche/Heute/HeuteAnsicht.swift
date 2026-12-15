// Mein Leben – Bereich „Heute“ (NAVIGATION.md 2.2).
// Ganz oben Wochentag, Datum, Kalenderwoche und Uhrzeit (DatumUndUhr.swift).
// Darunter die Karten des gewählten Profils (Modelle/HeuteKarten.swift, Etappe ML1).
//
// Wetter: kommt über die Austauschablage (LifeConnect) von Mein Wetter, seit D100 über die App-Gruppe.
// Ohne Zugang zur App-Gruppe zeigt die Kachel einen Hinweis (D032).
// Aufgaben: eigene und die von Mein Garten (AufgabenKachel.swift). Weitere Meldungen: MeldungsKacheln.swift.

import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct HeuteAnsicht: View {
    let kalender: any Kalenderleser
    let kalenderwahl: KalenderEinstellungen
    let ablage: any Austauschablage
    @Bindable var einstellungen: HeuteEinstellungen
    @Environment(Navigation.self) private var navigation
    @State private var anpassen = false
    private let spalten = [GridItem(.adaptive(minimum: 96), spacing: 16)]
    /// iPhone: Kacheln untereinander. iPad und Mac: zwei Spalten, sobald Platz ist (NAVIGATION.md 4).
    private let kachelSpalten = [GridItem(.adaptive(minimum: 320), spacing: LifeMass.kartenAbstand, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: LifeMass.kartenAbstand) {
                    DatumUndUhr()
                    Group {
                        if !einstellungen.auswahl.istSichtbar(.wetter), !einstellungen.auswahl.istSichtbar(.nachrichten) {
                            WarnungsHinweis(ablage: ablage)
                        }
                        LazyVGrid(columns: kachelSpalten, spacing: LifeMass.kartenAbstand) {
                            ForEach(einstellungen.auswahl.sichtbar) { kachel($0) }
                        }
                    }
                    // ⌘R (Mac, iPad mit Tastatur): Kacheln neu laden.
                    .id(navigation.aktualisierung)
                    if einstellungen.auswahl.sichtbar.isEmpty {
                        LifeEmptyState("Keine Karten", symbol: "rectangle.on.rectangle.slash",
                                       text: "Im Profil „\(einstellungen.profil.titel)“ sind alle Karten ausgeblendet.") {
                            Button("Karten anpassen") { anpassen = true }
                        }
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
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Profil", selection: $einstellungen.profil) {
                            ForEach(HeuteProfil.allCases) { Label($0.titel, systemImage: $0.symbol).tag($0) }
                        }
                        .pickerStyle(.inline)
                        Button("Karten anpassen", systemImage: "slider.horizontal.3") { anpassen = true }
                    } label: {
                        // Kein Label: In der Leiste bliebe davon auf dem iPhone nur das Symbol übrig.
                        HStack(spacing: 6) {
                            Image(systemName: einstellungen.profil.symbol)
                            Text(einstellungen.profil.titel)
                        }
                    }
                    .accessibilityLabel("Profil \(einstellungen.profil.titel)")
                    .accessibilityIdentifier("profil-menue")
                }
            }
            .sheet(isPresented: $anpassen) { KartenAnpassenAnsicht(einstellungen: einstellungen) }
        }
    }

    @ViewBuilder
    private func kachel(_ karte: HeuteKarte) -> some View {
        switch karte {
        case .wetter: WetterKachel(ablage: ablage)
        case .termine: TermineKachel(kalender: kalender, wahl: kalenderwahl, jetzt: navigation.jetzt)
        case .termineMorgen: TermineKachel(kalender: kalender, wahl: kalenderwahl, jetzt: navigation.jetzt, morgen: true)
        case .aufgaben: AufgabenKachel(ablage: ablage, jetzt: navigation.jetzt)
        case .nachrichten: NachrichtenKachel(ablage: ablage)
        case .garten: GartenKachel(ablage: ablage)
        case .training: TrainingKachel(ablage: ablage)
        case .apps:
            LifeCard("Apps", symbol: HeuteKarte.apps.symbol, farbe: LifeTheme.meinLeben.farbe) {
                LazyVGrid(columns: spalten, alignment: .leading, spacing: 20) {
                    ForEach(AppKatalog.verfuegbareFuerHeute) { AppSymbol(app: $0) }
                }
            }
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

/// Termine-Kachel: eigene Termine (Etappe ML3), Feiertage und die Termine aus dem Apple Kalender, diese nur zur Anzeige (D012).
private struct TermineKachel: View {
    let kalender: any Kalenderleser
    let wahl: KalenderEinstellungen
    let jetzt: Date
    var morgen = false
    @Environment(Navigation.self) private var navigation
    @Query private var eigene: [Kalendertermin]
    @State private var freigabe: Freigabe = .nichtGefragt
    @State private var apple: [Termin] = []
    private let zeit = Zeitangaben()

    private var tag: Date {
        let heute = zeit.kalender.startOfDay(for: jetzt)
        return morgen ? zeit.kalender.date(byAdding: .day, value: 1, to: heute) ?? heute : heute
    }

    var body: some View {
        let eintraege = Kalenderdaten(eigene: eigene, apple: apple, feiertage: wahl.werte.feiertage, zeit: zeit).jeTag([tag])[tag] ?? []
        LifeCard((morgen ? HeuteKarte.termineMorgen : .termine).titel, symbol: "calendar", farbe: LifeTheme.meinLeben.farbe) {
            if !eintraege.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(eintraege.prefix(6)) { eintrag in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(eintrag.art == .feiertag ? "Feiertag" : eintrag.ganztaegig || eintrag.beginn < tag ? eintrag.zeitText(am: tag, zeit: zeit) : zeit.uhrzeit(eintrag.beginn))
                                .font(.callout.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 70, alignment: .leading)
                            Text(eintrag.titel)
                                .font(.callout)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if eintraege.count > 6 {
                        Text("und \(eintraege.count - 6) weitere").font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else if freigabe == .erteilt || !wahl.werte.apple {
                KachelHinweis(morgen ? "Morgen keine Termine." : "Heute keine Termine.")
            }
            if wahl.werte.apple, freigabe == .nichtGefragt {
                KachelHinweis("Mein Leben kann auch deine Termine aus dem Apple Kalender zeigen. Sie werden nur angezeigt, nicht kopiert.")
                Button("Kalender freigeben") {
                    Task {
                        _ = await kalender.freigabeAnfragen()
                        laden()
                    }
                }
                .buttonStyle(.bordered)
            } else if wahl.werte.apple, freigabe == .abgelehnt {
                KachelHinweis("Kein Zugriff auf den Apple Kalender. Du kannst ihn in den Einstellungen freigeben.")
            }
            Button("Kalender öffnen") {
                navigation.planteil = .kalender
                navigation.bereich = .planen
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("kalender-oeffnen")
        }
        .ladenBeimOeffnen(laden)
        .onChange(of: jetzt) { laden() }
    }

    private func laden() {
        freigabe = kalender.freigabe
        apple = wahl.werte.apple ? kalender.termine(am: tag, kalender: zeit.kalender).filter { !wahl.werte.ausgeblendet.contains($0.kalender) } : []
    }
}

/// Öffnet die Kalender-App von Apple.
enum KalenderApp {
    /// - Parameter datum: Tag, an dem sich der Kalender öffnen soll (nur iPhone und iPad).
    @MainActor static func oeffnen(am datum: Date) {
        #if os(iOS)
        if let url = URL(string: "calshow:\(Int(datum.timeIntervalSinceReferenceDate))") { UIApplication.shared.open(url) }
        #elseif os(macOS)
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
        #endif
    }
}

#Preview {
    HeuteAnsicht(kalender: BeispielKalender(), kalenderwahl: KalenderEinstellungen(speicher: .standard, anbieter: BeispielFerien()), ablage: OrdnerAblage(ordner: nil),
                 einstellungen: HeuteEinstellungen(speicher: .standard))
        .environment(Navigation())
        .modelContainer(Speicher.erstellen(nurImArbeitsspeicher: true).speicher)
}
