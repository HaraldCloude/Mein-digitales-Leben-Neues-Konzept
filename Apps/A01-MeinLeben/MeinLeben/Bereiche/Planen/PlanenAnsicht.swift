// Mein Leben – Bereich „Planen“: eigene Aufgaben, daneben die Aufgaben der anderen Apps (Etappe ML2), und der Kalender (ML3).
// Erinnerungen und Countdowns kommen mit ML5 dazu.

import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

/// Eine Seite im Bereich „Planen“. Gemerkt wird nur die Kennung, nie der Eintrag selbst.
enum Planziel: Hashable {
    case aufgabe(UUID)
    /// Eigener Termin; bei Serien mit dem Anfang des angetippten Termins.
    case termin(UUID, vorkommen: Date)
}

enum Planteil: String, CaseIterable, Identifiable {
    case aufgaben, kalender

    var id: String { rawValue }
    var titel: String { self == .aufgaben ? "Aufgaben" : "Kalender" }
}

struct PlanenAnsicht: View {
    @Bindable var navigation: Navigation
    let ablage: any Austauschablage
    let kalender: any Kalenderleser
    let einstellungen: KalenderEinstellungen

    var body: some View {
        let jetzt = navigation.jetzt
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Bereich", selection: $navigation.planteil) {
                    ForEach(Planteil.allCases) { Text($0.titel).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 420)
                .padding(.horizontal)
                .padding(.vertical, 6)
                .accessibilityIdentifier("planteil")
                switch navigation.planteil {
                case .aufgaben: AufgabenAnsicht(jetzt: jetzt, ablage: ablage)
                case .kalender: KalenderAnsicht(jetzt: jetzt, ablage: ablage, kalender: kalender, einstellungen: einstellungen)
                }
            }
            .navigationTitle("Planen")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationDestination(for: Planziel.self) { ziel in
                switch ziel {
                case .aufgabe(let kennung): AufgabeSeite(kennung: kennung, jetzt: jetzt)
                case .termin(let kennung, let vorkommen): TerminSeite(kennung: kennung, vorkommen: vorkommen)
                }
            }
        }
    }
}

private struct AufgabenAnsicht: View {
    let jetzt: Date
    let ablage: any Austauschablage
    @Environment(\.modelContext) private var kontext
    @Query(filter: #Predicate<Aufgabe> { $0.erledigtAm == nil }) private var offene: [Aufgabe]
    @Query(sort: \Abschluss.erledigtAm, order: .reverse) private var verlauf: [Abschluss]
    @State private var sicht = Aufgabensicht.heute
    @State private var kategorie: Aufgabenkategorie?
    @State private var suche = ""
    @State private var schnell = ""
    @State private var neu = false
    @State private var ausApps: [FaelligeAufgabe] = []
    /// Gerade abgehakt; dafür bietet die Leiste unten „Rückgängig“ an.
    @State private var zuletzt: UUID?
    @State private var fehler = false

    var body: some View {
        List {
            if sicht == .erledigt {
                VerlaufAbschnitte(verlauf: verlauf.filter { passt($0.titel) })
            } else {
                Section {
                    TextField(sicht == .heute ? "Neue Aufgabe für heute" : "Neue Aufgabe ohne Termin", text: $schnell)
                        .onSubmit(schnellEintragen)
                        .submitLabel(.done)
                        .accessibilityIdentifier("schnelleingabe")
                }
                if let kategorie {
                    Section {
                        HStack {
                            Text("Nur „\(kategorie.bezeichnung)“")
                            Spacer()
                            Button("Alle zeigen") { self.kategorie = nil }.accessibilityIdentifier("filter-aus")
                        }
                    }
                }
                offeneAbschnitte
                appAbschnitt
            }
        }
        .searchable(text: $suche, prompt: "Aufgaben suchen")
        .safeAreaInset(edge: .bottom) { rueckgaengigLeiste }
        .toolbar {
            ToolbarItem { ansichtMenue }
            ToolbarItem(placement: .primaryAction) {
                Button { neu = true } label: { Label("Aufgabe eintragen", systemImage: "plus") }
                    .accessibilityIdentifier("aufgabe-anlegen")
            }
        }
        .sheet(isPresented: $neu) { AufgabeFormular(aufgabe: nil, faelligAm: sicht == .heute ? jetzt : nil) }
        .fehlerHinweis($fehler)
        .ladenBeimOeffnen(appAufgabenLesen)
        .onChange(of: jetzt) { appAufgabenLesen() }
        .onChange(of: sicht) { appAufgabenLesen() }
    }

    private var ansichtMenue: some View {
        Menu {
            Picker("Ansicht", selection: $sicht) {
                ForEach(Aufgabensicht.allCases) { Label($0.titel, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.inline)
            Picker("Kategorie", selection: $kategorie) {
                Text("Alle Kategorien").tag(Aufgabenkategorie?.none)
                ForEach(Aufgabenkategorie.allCases) { Text($0.bezeichnung).tag(Aufgabenkategorie?.some($0)) }
            }
            .pickerStyle(.menu)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: sicht.symbol)
                Text(sicht.titel)
            }
        }
        .accessibilityLabel("Ansicht \(sicht.titel)")
        .accessibilityIdentifier("ansicht-menue")
    }

    @ViewBuilder
    private var offeneAbschnitte: some View {
        let abschnitte = Aufgabenliste.abschnitte(offene.filter { Aufgabenliste.passt($0, suche: suche, kategorie: kategorie) },
                                                  sicht: sicht, jetzt: jetzt)
        if abschnitte.isEmpty {
            Section {
                Text(suche.isEmpty && kategorie == nil ? "Keine eigenen Aufgaben in dieser Ansicht." : "Keine passende Aufgabe gefunden.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("keine-aufgaben")
            }
        }
        ForEach(abschnitte) { abschnitt in
            Section(abschnitt.titel) {
                ForEach(abschnitt.aufgaben) { aufgabe in
                    AufgabeZeile(aufgabe: aufgabe, jetzt: jetzt) { abhaken(aufgabe) }
                        .swipeActions { verschieben(aufgabe) }
                        .contextMenu { verschieben(aufgabe) }
                }
            }
        }
    }

    @ViewBuilder
    private func verschieben(_ aufgabe: Aufgabe) -> some View {
        Button("Auf morgen", systemImage: "arrow.turn.down.right") { versuche { try $0.aufMorgen(aufgabe) } }
        if aufgabe.rhythmus != .einmalig {
            Button("Überspringen", systemImage: "forward.end") {
                versuche { zuletzt = try $0.abhaken(aufgabe, uebersprungen: true) }
            }
        }
    }

    /// Aufgaben der Apps haben immer einen Termin und keine Kategorie von Mein Leben.
    @ViewBuilder
    private var appAbschnitt: some View {
        let passende = sicht == .ohneTermin || sicht == .wartend || kategorie != nil ? [] : ausApps.filter { passt($0.aufgabe.titel) }
        if !passende.isEmpty {
            Section {
                ForEach(passende) { AppAufgabeZeile(eintrag: $0, jetzt: jetzt) }
            } header: {
                Text("Aus deinen Apps")
            } footer: {
                Text("Abgehakt wird in der App, zu der die Aufgabe gehört. Antippen öffnet sie.")
            }
        }
    }

    private func appAufgabenLesen() {
        let zeit = Zeitangaben()
        let meldungen = ablage.lesenAlle()
        let ende: Date? = switch sicht {
        case .heute: nil
        case .siebenTage: zeit.kalender.date(byAdding: .day, value: 7, to: zeit.kalender.startOfDay(for: jetzt))
        default: .distantFuture
        }
        ausApps = FaelligeAufgabe.auswahl(meldungen, jetzt: jetzt, bis: ende)
    }

    private func passt(_ titel: String) -> Bool {
        let text = suche.trimmingCharacters(in: .whitespaces)
        return text.isEmpty || titel.localizedStandardContains(text)
    }

    @ViewBuilder
    private var rueckgaengigLeiste: some View {
        if let eintrag = verlauf.first(where: { $0.kennung == zuletzt }) {
            HStack {
                Label("„\(eintrag.titel)“ \(eintrag.uebersprungen ? "übersprungen" : "erledigt")", systemImage: "checkmark.circle.fill")
                    .accessibilityIdentifier("gerade-erledigt")
                Spacer()
                Button("Rückgängig") { versuche { try $0.rueckgaengig(eintrag) } }
                    .accessibilityIdentifier("rueckgaengig")
            }
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

    private func schnellEintragen() {
        let entwurf = AufgabeEntwurf(titel: schnell, faelligAm: sicht == .heute ? jetzt : nil)
        guard entwurf.gueltig else { return }
        versuche {
            try $0.sichern(entwurf)
            schnell = ""
            // In „Nächste 7 Tage“ und „Wartend“ wäre die neue Aufgabe nicht zu sehen.
            if sicht == .siebenTage || sicht == .wartend { sicht = .alle }
        }
    }

    private func abhaken(_ aufgabe: Aufgabe) { versuche { zuletzt = try $0.abhaken(aufgabe) } }

    private func versuche(_ arbeit: (AufgabenDienst) throws -> Void) {
        do { try arbeit(AufgabenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Haken links, Angaben rechts; ein Tipp auf die Angaben öffnet die Aufgabe.
struct AufgabeZeile: View {
    let aufgabe: Aufgabe
    let jetzt: Date
    let abhaken: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HakenKnopf(titel: aufgabe.titel, aktion: abhaken)
            NavigationLink(value: Planziel.aufgabe(aufgabe.kennung)) {
                AufgabeAngaben(aufgabe: aufgabe, jetzt: jetzt)
            }
            .accessibilityIdentifier("eigene-\(aufgabe.titel)")
        }
    }
}

struct HakenKnopf: View {
    let titel: String
    let aktion: () -> Void

    var body: some View {
        Button(action: aktion) {
            Image(systemName: "circle")
                .font(.title2)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("„\(titel)“ abhaken")
        .accessibilityIdentifier("abhaken-\(titel)")
    }
}

/// Titel und Nebenzeile: Termin, Priorität, Status, Schritte, Wiederholung.
struct AufgabeAngaben: View {
    let aufgabe: Aufgabe
    let jetzt: Date
    @Environment(\.modelContext) private var kontext

    private var nebenzeile: String {
        var teile: [String] = []
        if let faellig = aufgabe.faelligAm {
            teile.append(terminText(faellig, jetzt: jetzt))
            let weitere = AufgabenDienst(kontext: kontext).versaeumt(aufgabe, jetzt: jetzt)
            if weitere > 0 { teile.append("\(weitere) \(weitere == 1 ? "weiterer Termin" : "weitere Termine") seitdem") }
        }
        if aufgabe.stufe != .normal { teile.append(aufgabe.stufe == .optional ? "optional" : "Priorität \(aufgabe.stufe.bezeichnung.lowercased())") }
        if aufgabe.stand != .offen { teile.append(aufgabe.stand.bezeichnung) }
        if !aufgabe.checkliste.isEmpty { teile.append("\(aufgabe.checkliste.filter(\.erledigt).count) von \(aufgabe.checkliste.count) Schritten") }
        if aufgabe.rhythmus != .einmalig { teile.append(aufgabe.rhythmus.text) }
        if aufgabe.art != .sonstiges { teile.append(aufgabe.art.bezeichnung) }
        return teile.joined(separator: " · ")
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if aufgabe.stufe == .sehrHoch || aufgabe.stufe == .hoch {
                Image(systemName: aufgabe.stufe == .sehrHoch ? "exclamationmark.2" : "exclamationmark")
                    .foregroundStyle(aufgabe.stufe == .sehrHoch ? .red : .orange)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(aufgabe.titel)
                if !nebenzeile.isEmpty { Text(nebenzeile).font(.subheadline).foregroundStyle(.secondary) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// „Heute“, „Morgen“, „seit Sa. 12.12.“; weit entfernte Termine mit Jahreszahl.
func terminText(_ datum: Date, jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> String {
    if !zeit.kalender.isDate(datum, equalTo: jetzt, toGranularity: .year), abs(datum.timeIntervalSince(jetzt)) > 60 * 86_400 {
        return datum.formatted(date: .numeric, time: .omitted)
    }
    let tag = zeit.tag(datum, jetzt: jetzt)
    return zeit.faelligkeit(datum, jetzt: jetzt) == .ueberfaellig ? "seit \(tag)" : tag
}

/// Aufgabe einer anderen App: kein Haken, Antippen öffnet die App.
struct AppAufgabeZeile: View {
    let eintrag: FaelligeAufgabe
    let jetzt: Date

    var body: some View {
        AppSprung(app: eintrag.app, ziel: eintrag.aufgabe.sprungziel) {
            VStack(alignment: .leading, spacing: 2) {
                Text(eintrag.aufgabe.titel)
                Text(eintrag.untertitel(jetzt: jetzt)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("aufgabe-\(eintrag.aufgabe.titel)")
    }
}

/// Alles Erledigte und Übersprungene, neueste Tage zuerst.
private struct VerlaufAbschnitte: View {
    let verlauf: [Abschluss]

    var body: some View {
        let tage = Dictionary(grouping: verlauf) { Calendar.current.startOfDay(for: $0.erledigtAm) }
        if verlauf.isEmpty {
            Text("Noch nichts erledigt.").foregroundStyle(.secondary)
        }
        ForEach(tage.keys.sorted(by: >), id: \.self) { tag in
            Section(tag.formatted(date: .long, time: .omitted)) {
                ForEach(tage[tag] ?? []) { eintrag in
                    if let aufgabe = eintrag.aufgabe {
                        NavigationLink(value: Planziel.aufgabe(aufgabe.kennung)) { zeile(eintrag) }
                    } else {
                        zeile(eintrag)
                    }
                }
            }
        }
    }

    private func zeile(_ eintrag: Abschluss) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(eintrag.titel)
            if eintrag.uebersprungen { Text("übersprungen").font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("verlauf-\(eintrag.titel)")
    }
}
