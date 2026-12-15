// LifeSettings – gemeinsamer Grundblock der Einstellungen (PACKAGES.md 7.1, D034), Phase P11.
// Jede App setzt ihre eigenen Punkte darüber (Parameter `eigenes`).
//
// Abschnitte: iCloud-Abgleich (nur Hinweis), Sicherung, Mitteilungen mit Ruhezeit, Sperre, Freigaben,
// Daten löschen, Über die App.

import LifeBackup
import LifeConnect
import LifeDesign
import LifeNotify
import LifeTime
import SwiftUI

/// Eine Freigabe, die die App nutzt.
public struct FreigabeZeile: Identifiable {
    public let art: FreigabeArt
    public let stand: @MainActor () -> Freigabe
    public let anfragen: @MainActor () async -> Freigabe

    public var id: String { art.id }

    public init(art: FreigabeArt, stand: @escaping @MainActor () -> Freigabe, anfragen: @escaping @MainActor () async -> Freigabe) {
        self.art = art
        self.stand = stand
        self.anfragen = anfragen
    }
}

/// Wie die App ihre eigenen Daten sichert und zurückholt (LifeBackup).
public struct SicherungsAnbindung {
    /// Version des Datenmodells der App.
    public let datenVersion: Int
    /// Liefert die eigenen Daten als JSON (ohne Zwischenspeicher).
    public let exportieren: @MainActor () throws -> Data
    /// Ersetzt die eigenen Daten durch die gesicherten (Datenversion der Sicherung wird mitgegeben).
    public let wiederherstellen: @MainActor (Data, Int) throws -> Void

    public init(datenVersion: Int, exportieren: @escaping @MainActor () throws -> Data,
                wiederherstellen: @escaping @MainActor (Data, Int) throws -> Void) {
        self.datenVersion = datenVersion
        self.exportieren = exportieren
        self.wiederherstellen = wiederherstellen
    }
}

/// Alles, was der Grundblock über die App wissen muss.
public struct GrundblockKonfiguration {
    public let app: AppKennung
    /// z. B. [("Wetterdaten", "Deutscher Wetterdienst (DWD)")]
    public let datenquellen: [(String, String)]
    /// Satz unter „Über die App“ zum Verbleib der Daten.
    public let datenHinweis: String
    public let freigaben: [FreigabeZeile]
    /// Satz unter den Freigaben, z. B. wofür die App sie braucht.
    public let freigabenHinweis: String?
    /// `nil`: Die App hat keine Mitteilungen.
    public let mitteilungen: (dienst: any Mitteilungsdienst, einstellungen: MitteilungsEinstellungen)?
    /// Satz unter dem Schalter: wann die App sich meldet.
    public let mitteilungsHinweis: String
    /// Beschriftung des Schalters für wichtige Mitteilungen in der Ruhezeit; `nil`: Die App hat keine wichtigen.
    public let wichtigesInRuhezeit: String?
    /// `nil`: Die App lässt sich nicht sperren.
    public let sperre: AppSperre?
    /// `nil`: Die App hat keine eigenen Daten zum Sichern.
    public let sicherung: SicherungsAnbindung?
    public let sicherungsStand: SicherungsStand
    /// Was „Alle Daten löschen“ löscht, in einem Satz.
    public let loeschenText: String
    public let loeschen: @MainActor () -> Void

    public init(app: AppKennung, datenquellen: [(String, String)],
                datenHinweis: String = "Deine Daten bleiben auf diesem Gerät. Es gibt kein Konto, keine Werbung und keine Auswertung.",
                freigaben: [FreigabeZeile], freigabenHinweis: String? = nil,
                mitteilungen: (dienst: any Mitteilungsdienst, einstellungen: MitteilungsEinstellungen)?,
                mitteilungsHinweis: String = "Zum Beispiel bei neuen Warnungen oder wenn eine Sicherung fällig ist.",
                wichtigesInRuhezeit: String? = nil, sperre: AppSperre? = nil,
                sicherung: SicherungsAnbindung?, sicherungsStand: SicherungsStand = SicherungsStand(),
                loeschenText: String, loeschen: @escaping @MainActor () -> Void) {
        self.app = app
        self.datenquellen = datenquellen
        self.datenHinweis = datenHinweis
        self.freigaben = freigaben
        self.freigabenHinweis = freigabenHinweis
        self.mitteilungen = mitteilungen
        self.mitteilungsHinweis = mitteilungsHinweis
        self.wichtigesInRuhezeit = wichtigesInRuhezeit
        self.sperre = sperre
        self.sicherung = sicherung
        self.sicherungsStand = sicherungsStand
        self.loeschenText = loeschenText
        self.loeschen = loeschen
    }
}

/// Einstellungen-Bereich: eigene Punkte der App, darunter der Grundblock.
public struct LifeEinstellungen<Eigenes: View>: View {
    let konfiguration: GrundblockKonfiguration
    let eigenes: Eigenes

    public init(_ konfiguration: GrundblockKonfiguration, @ViewBuilder eigenes: () -> Eigenes) {
        self.konfiguration = konfiguration
        self.eigenes = eigenes()
    }

    public var body: some View {
        NavigationStack {
            Form {
                eigenes
                ICloudAbschnitt()
                SicherungsAbschnitt(konfiguration: konfiguration)
                if let mitteilungen = konfiguration.mitteilungen {
                    MitteilungsAbschnitt(dienst: mitteilungen.dienst, einstellungen: mitteilungen.einstellungen,
                                         hinweis: konfiguration.mitteilungsHinweis, wichtiges: konfiguration.wichtigesInRuhezeit)
                }
                if let sperre = konfiguration.sperre { SperrAbschnitt(sperre: sperre, appName: konfiguration.app.name) }
                FreigabenAbschnitt(freigaben: konfiguration.freigaben, hinweis: konfiguration.freigabenHinweis)
                LoeschenAbschnitt(text: konfiguration.loeschenText, loeschen: konfiguration.loeschen)
                UeberAbschnitt(konfiguration: konfiguration)
            }
            .formStyle(.grouped)
            .navigationTitle("Einstellungen")
        }
    }
}

extension LifeEinstellungen where Eigenes == EmptyView {
    public init(_ konfiguration: GrundblockKonfiguration) {
        self.init(konfiguration) { EmptyView() }
    }
}

// MARK: - Abschnitte

/// Der iCloud-Abgleich der eigenen Daten ist noch in keiner App eingebaut: nur ein Hinweis.
struct ICloudAbschnitt: View {
    var body: some View {
        Section("iCloud-Abgleich") {
            LifeNotice(.info, "Noch nicht verfügbar",
                       nebentext: "Der Abgleich deiner Daten über iCloud ist in dieser App noch nicht eingebaut. Deine Daten bleiben auf diesem Gerät.")
        }
    }
}

struct MitteilungsAbschnitt: View {
    let dienst: any Mitteilungsdienst
    let einstellungen: MitteilungsEinstellungen
    let hinweis: String
    let wichtiges: String?
    @State private var eingeschaltet = true
    @State private var zustellung: Zustellung
    @State private var erlaubnis: MitteilungsErlaubnis = .nichtGefragt

    init(dienst: any Mitteilungsdienst, einstellungen: MitteilungsEinstellungen, hinweis: String, wichtiges: String?) {
        self.dienst = dienst
        self.einstellungen = einstellungen
        self.hinweis = hinweis
        self.wichtiges = wichtiges
        _zustellung = State(initialValue: einstellungen.zustellung)
    }

    var body: some View {
        allgemein
            .onChange(of: zustellung) { einstellungen.zustellung = zustellung }
            .task {
                eingeschaltet = einstellungen.eingeschaltet
                erlaubnis = await dienst.erlaubnis()
            }
        if eingeschaltet { ruhezeit }
    }

    private var allgemein: some View {
        Section {
            Toggle("Mitteilungen", isOn: $eingeschaltet)
                .onChange(of: eingeschaltet) {
                    einstellungen.eingeschaltet = eingeschaltet
                    if eingeschaltet { Task { erlaubnis = await dienst.erlaubnisAnfragen() } }
                }
                .accessibilityIdentifier("mitteilungen-schalter")
            if eingeschaltet && erlaubnis == .abgelehnt {
                LifeNotice(.warnung, "Im System ausgeschaltet",
                           nebentext: "Erlaube Mitteilungen in den Systemeinstellungen, sonst kommen keine an.")
                SystemEinstellungenKnopf(art: nil)
            }
            if eingeschaltet {
                Toggle("Inhalt verbergen", isOn: $zustellung.inhaltVerbergen)
                    .accessibilityIdentifier("inhalt-verbergen")
            }
        } header: {
            Text("Mitteilungen")
        } footer: {
            Text(hinweis + (eingeschaltet ? " Ist „Inhalt verbergen“ an, steht in der Mitteilung nur der Name der App." : ""))
        }
    }

    private var ruhezeit: some View {
        Section {
            Toggle("Ruhezeit", isOn: $zustellung.ruhezeitAn)
                .accessibilityIdentifier("ruhezeit-schalter")
            if zustellung.ruhezeitAn {
                UhrzeitWahl("Von", minuten: $zustellung.ruheVon)
                    .accessibilityIdentifier("ruhezeit-von")
                UhrzeitWahl("Bis", minuten: $zustellung.ruheBis)
                    .accessibilityIdentifier("ruhezeit-bis")
                if let wichtiges {
                    Toggle(wichtiges, isOn: $zustellung.wichtigesImmer)
                        .accessibilityIdentifier("ruhezeit-wichtiges")
                }
            }
        } header: {
            Text("Ruhezeit")
        } footer: {
            Text("In der Ruhezeit kommen Mitteilungen ohne Ton und ohne Aufleuchten. Du findest sie danach in der Mitteilungszentrale.")
        }
    }
}

/// Uhrzeit, gespeichert als Minuten seit Mitternacht.
public struct UhrzeitWahl: View {
    let titel: String
    @Binding var minuten: Int

    public init(_ titel: String, minuten: Binding<Int>) {
        self.titel = titel
        _minuten = minuten
    }

    public var body: some View {
        let kalender = Calendar.current
        DatePicker(titel, selection: Binding {
            kalender.date(bySettingHour: minuten / 60, minute: minuten % 60, second: 0, of: Date()) ?? Date()
        } set: {
            let teile = kalender.dateComponents([.hour, .minute], from: $0)
            minuten = (teile.hour ?? 0) * 60 + (teile.minute ?? 0)
        }, displayedComponents: .hourAndMinute)
    }
}

struct FreigabenAbschnitt: View {
    let freigaben: [FreigabeZeile]
    let hinweis: String?
    @State private var staende: [String: Freigabe] = [:]

    var body: some View {
        if !freigaben.isEmpty {
            Section {
                ForEach(freigaben) { zeile in
                    let stand = staende[zeile.id] ?? .nichtGefragt
                    LabeledContent {
                        Text(stand.text)
                    } label: {
                        Label(zeile.art.name, systemImage: zeile.art.symbol)
                    }
                    .accessibilityIdentifier("freigabe-\(zeile.id)")
                    if stand == .nichtGefragt {
                        Button("\(zeile.art.name) freigeben") {
                            Task { staende[zeile.id] = await zeile.anfragen() }
                        }
                    } else {
                        SystemEinstellungenKnopf(art: zeile.art)
                    }
                }
            } header: {
                Text("Freigaben")
            } footer: {
                if let hinweis { Text(hinweis) }
            }
            .onAppear {
                for zeile in freigaben { staende[zeile.id] = zeile.stand() }
            }
        }
    }
}

struct SystemEinstellungenKnopf: View {
    let art: FreigabeArt?
    @Environment(\.openURL) private var oeffnen

    var body: some View {
        Button("In den Systemeinstellungen ändern") {
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) { oeffnen(url) }
            #else
            let ziel = art?.macEinstellungen ?? URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")
            if let ziel { oeffnen(ziel) }
            #endif
        }
    }
}

struct LoeschenAbschnitt: View {
    let text: String
    let loeschen: @MainActor () -> Void
    @State private var fragt = false
    @State private var geloescht = false

    var body: some View {
        Section {
            Button("Alle Daten löschen", role: .destructive) { fragt = true }
                .accessibilityIdentifier("alle-daten-loeschen")
        } footer: {
            Text(geloescht ? "Alle Daten wurden gelöscht." : text)
        }
        .confirmationDialog("Alle Daten löschen?", isPresented: $fragt, titleVisibility: .visible) {
            Button("Alle Daten löschen", role: .destructive) {
                loeschen()
                geloescht = true
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("\(text) Das lässt sich nicht rückgängig machen.")
        }
    }
}

struct UeberAbschnitt: View {
    let konfiguration: GrundblockKonfiguration

    var body: some View {
        Section("Über die App") {
            LabeledContent("App", value: konfiguration.app.name)
            LabeledContent("Version", value: Self.version)
            ForEach(konfiguration.datenquellen, id: \.0) { LabeledContent($0.0, value: $0.1) }
            Text(konfiguration.datenHinweis)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    static var version: String {
        let info = Bundle.main.infoDictionary
        let nummer = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(nummer) (\(build))"
    }
}
