// Mein Garten – Gartentagebuch (M02.12): Chronik, Rückblicke, Einträge mit früheren Fassungen, Papierkorb, Export, Etappe MG12.

import LifeDesign
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct TagebuchAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case chronik = "Chronik", rueckblick = "Rückblick"
        var id: String { rawValue }
    }

    private enum Blatt: Identifiable {
        case neu(Eintragswerte), export
        var id: String {
            switch self {
            case .neu(let w): w.id.uuidString
            case .export: "export"
            }
        }
    }

    @Query(filter: #Predicate<Tagebucheintrag> { $0.geloeschtAm == nil }, sort: \Tagebucheintrag.datum, order: .reverse) private var eintraege: [Tagebucheintrag]
    @State private var teil = Teil.chronik
    @State private var blatt: Blatt?

    var body: some View {
        Group {
            switch teil {
            case .chronik: ChronikListe(eintraege: eintraege) { blatt = .neu(Eintragswerte()) }
            case .rueckblick: RueckblickListe(eintraege: eintraege) { blatt = .neu($0) }
            }
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            Picker("Ansicht", selection: $teil) { ForEach(Teil.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("tagebuch-teil")
        }
        .navigationTitle("Gartentagebuch")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem {
                Menu {
                    Button { blatt = .export } label: { Label("Als Markdown exportieren …", systemImage: "square.and.arrow.up") }
                        .disabled(eintraege.isEmpty)
                        .accessibilityIdentifier("tagebuch-export")
                    NavigationLink(value: Ziel.papierkorb) { Label("Papierkorb", systemImage: "trash") }.accessibilityIdentifier("papierkorb-oeffnen")
                } label: { Label("Mehr", systemImage: "ellipsis.circle") }
                    .accessibilityIdentifier("tagebuch-menue")
            }
            ToolbarItem(placement: .primaryAction) {
                Button { blatt = .neu(Eintragswerte()) } label: { Label("Eintrag schreiben", systemImage: "square.and.pencil") }
                    .accessibilityIdentifier("eintrag-anlegen")
            }
        }
        .sheet(item: $blatt) { b in
            switch b {
            case .neu(let w): EintragFormular(werte: w, eintrag: nil)
            case .export: ExportBlatt(eintraege: eintraege)
            }
        }
    }
}

private struct ChronikListe: View {
    let eintraege: [Tagebucheintrag]
    let neu: () -> Void
    @State private var suche = ""
    @State private var schlagwort: String?

    var body: some View {
        let alle = eintraege.map { ($0, $0.werte) }
        let woerter = Array(Set(alle.flatMap(\.1.schlagwoerter))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        let gezeigt = alle.filter { _, w in w.passt(zu: suche) && (schlagwort.map { s in w.schlagwoerter.contains { $0.caseInsensitiveCompare(s) == .orderedSame } } ?? true) }
        let kalender = Calendar.current, heute = Date()
        let erinnerung = alle.filter { _, w in
            kalender.component(.year, from: w.datum) < kalender.component(.year, from: heute)
                && kalender.dateComponents([.month, .day], from: w.datum) == kalender.dateComponents([.month, .day], from: heute)
        }
        let monate = Dictionary(grouping: gezeigt) { kalender.dateInterval(of: .month, for: $0.1.datum)?.start ?? $0.1.datum }
        List {
            if alle.isEmpty {
                LifeEmptyState("Noch kein Eintrag", symbol: "book.closed",
                               text: "Halte fest, was im Garten los war: Gedanken, Fotos, was gelungen ist und was nicht. Unter „Rückblick“ fasst die App zusammen, was du eingetragen hast.") {
                    Button("Ersten Eintrag schreiben", action: neu).buttonStyle(.bordered).accessibilityIdentifier("eintrag-anlegen-leer")
                }
                .listRowBackground(Color.clear)
            } else if gezeigt.isEmpty {
                Text("Nichts gefunden.").foregroundStyle(.secondary)
            }
            if suche.isEmpty, schlagwort == nil, !erinnerung.isEmpty {
                Section("Heute vor einem Jahr und früher") {
                    ForEach(erinnerung, id: \.0.kennung) { e, w in EintragLink(eintrag: e, werte: w, mitJahr: true) }
                }
            }
            ForEach(monate.keys.sorted(by: >), id: \.self) { monat in
                Section(monat.formatted(.dateTime.month(.wide).year())) {
                    ForEach(monate[monat] ?? [], id: \.0.kennung) { e, w in EintragLink(eintrag: e, werte: w, mitJahr: false) }
                }
            }
        }
        .searchable(text: $suche, placement: .immerSichtbar, prompt: "Text oder Schlagwort")
        .toolbar {
            if !woerter.isEmpty {
                ToolbarItem {
                    Menu {
                        Picker("Schlagwort", selection: $schlagwort) {
                            Text("Alle Einträge").tag(String?.none)
                            ForEach(woerter, id: \.self) { Text($0).tag(Optional($0)) }
                        }
                    } label: { Label("Nach Schlagwort filtern", systemImage: schlagwort == nil ? "tag" : "tag.fill") }
                        .accessibilityIdentifier("schlagwort-filter")
                }
            }
        }
    }
}

private struct EintragLink: View {
    let eintrag: Tagebucheintrag
    let werte: Eintragswerte
    let mitJahr: Bool

    var body: some View {
        NavigationLink(value: Ziel.eintrag(eintrag.kennung)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(werte.ueberschrift)
                Text(([mitJahr ? werte.datum.formatted(date: .long, time: .omitted) : werte.datum.formatted(.dateTime.weekday(.wide).day().month(.wide)),
                       werte.bezugName.isEmpty ? nil : werte.bezugName] + werte.schlagwoerter.prefix(3).map { "#\($0)" }).compactMap(\.self).joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
        .accessibilityIdentifier("eintrag-\(werte.ueberschrift)")
    }
}

private struct RueckblickListe: View {
    let eintraege: [Tagebucheintrag]
    let uebernehmen: (Eintragswerte) -> Void
    @Environment(\.modelContext) private var kontext
    @State private var zeitraum = Rueckblickzeitraum(art: .monat, anker: .now)
    // Damit neue Arbeiten, Ernten und Fälle sofort mitzählen.
    @Query private var erledigungen: [Erledigung]
    @Query private var ernten: [Ernte]
    @Query private var faelle: [Gesundheitsfall]

    var body: some View {
        let intervall = zeitraum.intervall(), dienst = GartenDienst(kontext: kontext)
        let blick = Rueckblick(titel: zeitraum.titel(), ereignisse: (try? dienst.ereignisse(in: intervall)) ?? [], in: intervall,
                               vorjahr: (try? dienst.ereignisse(in: zeitraum.vorjahr().intervall())) ?? [])
        let geschrieben = eintraege.filter { intervall.contains($0.datum) && !$0.werte.schlagwoerter.contains("Rückblick") }
        List {
            Section {
                Picker("Zeitraum", selection: Binding(get: { zeitraum.art }, set: { zeitraum = Rueckblickzeitraum(art: $0, anker: zeitraum.anker) })) {
                    ForEach(Zeitraumart.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-zeitraum")
                HStack {
                    Button { zeitraum = zeitraum.verschoben(-1) } label: { Label("Davor", systemImage: "chevron.left").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        .labelStyle(.iconOnly).buttonStyle(.borderless).accessibilityIdentifier("zeitraum-davor")
                    Text(zeitraum.titel()).frame(maxWidth: .infinity).multilineTextAlignment(.center).accessibilityIdentifier("zeitraum-titel")
                    Button { zeitraum = zeitraum.verschoben(1) } label: { Label("Danach", systemImage: "chevron.right").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                        .labelStyle(.iconOnly).disabled(zeitraum.verschoben(1).istZukunft(jetzt: .now)).buttonStyle(.borderless).accessibilityIdentifier("zeitraum-danach")
                }
                .buttonStyle(.borderless)
            }
            if blick.ereignisse.isEmpty {
                Section { Text("In diesem Zeitraum ist in Mein Garten nichts eingetragen.").foregroundStyle(.secondary) }
            }
            ForEach(blick.jeArt, id: \.art) { art, liste in
                Section {
                    DisclosureGroup {
                        ForEach(liste) { e in
                            LabeledContent(e.text, value: e.datum.formatted(.dateTime.day().month(.abbreviated)))
                        }
                    } label: {
                        Label { Text(art.bezeichnung) + Text(" \(liste.count)").bold() + Text(blick.vergleich(art, anzahl: liste.count).map { " (\($0))" } ?? "").foregroundStyle(.secondary) } icon: { Image(systemName: art.symbol) }
                    }
                    .accessibilityIdentifier("rueckblick-\(art.rawValue)")
                }
            }
            if !geschrieben.isEmpty {
                Section("Deine Einträge") {
                    ForEach(geschrieben) { e in EintragLink(eintrag: e, werte: e.werte, mitJahr: false) }
                }
            }
            Section {
                Button("Als Tagebucheintrag übernehmen …") { uebernehmen(blick.vorschlag) }
                    .disabled(blick.ereignisse.isEmpty)
                    .accessibilityIdentifier("rueckblick-uebernehmen")
            } footer: {
                Text("Gezählt wird nur, was erledigt oder gemessen ist, nichts Geplantes. Im Tagebuch landet der Rückblick erst, wenn du ihn sicherst.")
            }
        }
    }
}

/// Neuer Eintrag oder Änderung; eine Änderung legt die vorige Fassung ab.
struct EintragFormular: View {
    @State var werte: Eintragswerte
    var eintrag: Tagebucheintrag?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Garten.name) private var gaerten: [Garten]
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @State private var woerter = ""

    init(werte: Eintragswerte, eintrag: Tagebucheintrag?) {
        _werte = State(initialValue: werte)
        self.eintrag = eintrag
        _woerter = State(initialValue: werte.schlagwoerter.joined(separator: ", "))
    }

    var body: some View {
        FormularRahmen(titel: eintrag == nil ? "Neuer Eintrag" : "Eintrag bearbeiten", gueltig: !werte.leer) {
            var w = werte
            w.schlagwoerter = Eintragswerte.schlagwoerter(aus: woerter)
            try GartenDienst(kontext: kontext).sichern(w, in: eintrag)
        } inhalt: {
            Section {
                DatePicker("Datum", selection: $werte.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Titel", text: $werte.titel, hinweis: "freiwillig").accessibilityIdentifier("feld-titel")
            }
            Section {
                TextField("Text", text: $werte.text, prompt: Text("Was war heute im Garten?"), axis: .vertical)
                    .labelsHidden().lineLimit(6...20).accessibilityIdentifier("feld-text")
            } header: {
                Text("Text")
            } footer: {
                Text("Markdown geht, z. B. **fett** oder *kursiv*.")
            }
            Section {
                EingabeZeile("Schlagwörter", text: $woerter, hinweis: "z. B. Tomaten, Regen").accessibilityIdentifier("feld-schlagwoerter")
                Picker("Bezieht sich auf", selection: $werte.bezug) {
                    Text("Nichts Bestimmtes").tag(Tagebuchbezug.keiner)
                    Section("Gärten") { ForEach(gaerten) { Text($0.name).tag(Tagebuchbezug.garten($0.kennung)) } }
                    Section("Beete") { ForEach(beete.filter { !$0.ruht || werte.bezug == .beet($0.kennung) }) { Text($0.nameMitGarten(true)).tag(Tagebuchbezug.beet($0.kennung)) } }
                    Section("Pflanzen") {
                        ForEach(pflanzen.filter { $0.beet?.ruht != true || werte.bezug == .pflanze($0.kennung) }) { p in
                            Text([p.name, p.beet?.name].compactMap(\.self).joined(separator: " · ")).tag(Tagebuchbezug.pflanze(p.kennung))
                        }
                    }
                }
                .accessibilityIdentifier("wahl-bezug")
            } footer: {
                Text("Fotos fügst du nach dem Sichern auf der Seite des Eintrags hinzu.")
            }
            if !werte.verweise.isEmpty {
                Section {
                    ForEach(werte.verweise) { e in LabeledContent(e.text, value: e.datum.formatted(.dateTime.day().month(.abbreviated))) }
                } header: {
                    Text("Aus Mein Garten (\(werte.verweise.count))")
                } footer: {
                    Text("Diese Ereignisse bleiben mit Datum im Eintrag, so wie sie jetzt eingetragen sind.")
                }
            }
        }
    }
}

struct EintragSeite: View {
    @Query private var treffer: [Tagebucheintrag]

    init(kennung: UUID) { _treffer = Query(filter: #Predicate<Tagebucheintrag> { $0.kennung == kennung }) }

    var body: some View {
        if let e = treffer.first { EintragInhalt(eintrag: e) } else { LifeEmptyState("Diesen Eintrag gibt es nicht mehr", symbol: "book.closed") }
    }
}

private struct EintragInhalt: View {
    let eintrag: Tagebucheintrag
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var bilder: [Gartenbild]
    @State private var bearbeitet = false
    @State private var fehler = false

    init(eintrag: Tagebucheintrag) {
        self.eintrag = eintrag
        let k = eintrag.kennung
        _bilder = Query(filter: #Predicate<Gartenbild> { $0.zu == k }, sort: \.aufgenommenAm)
    }

    var body: some View {
        let w = eintrag.werte, fassungen = eintrag.fassungen
        List {
            Section {
                if !w.text.isEmpty { Text(Self.markdown(w.text)).textSelection(.enabled).accessibilityIdentifier("eintrag-text") }
                if !w.schlagwoerter.isEmpty { Text(w.schlagwoerter.map { "#\($0)" }.joined(separator: " ")).foregroundStyle(.secondary) }
            } header: {
                Text(w.datum.formatted(date: .complete, time: .omitted))
            }
            if !w.bezugName.isEmpty {
                Section {
                    switch w.bezug {
                    case .pflanze(let k): NavigationLink(value: Ziel.pflanze(k)) { LabeledContent("Pflanze", value: w.bezugName) }
                    case .beet(let k): NavigationLink(value: Ziel.beet(k)) { LabeledContent("Beet", value: w.bezugName) }
                    case .garten(let k): NavigationLink(value: Ziel.garten(k)) { LabeledContent("Garten", value: w.bezugName) }
                    case .keiner: EmptyView()
                    }
                }
            }
            FotoAbschnitt(bilder: bilder) { try GartenDienst(kontext: kontext).fotosHinzufuegen($0, zu: eintrag.kennung) }
            if !w.verweise.isEmpty {
                Section("Aus Mein Garten") {
                    ForEach(w.verweise) { e in
                        LabeledContent(e.text, value: e.datum.formatted(.dateTime.day().month(.abbreviated).year()))
                    }
                }
            }
            if !fassungen.isEmpty {
                Section {
                    NavigationLink { FassungenSeite(fassungen: fassungen) } label: { LabeledContent("Frühere Fassungen", value: String(fassungen.count)) }
                        .accessibilityIdentifier("fassungen")
                } footer: {
                    if let g = eintrag.geaendertAm { Text("Zuletzt geändert am \(g.formatted(date: .long, time: .shortened)).") }
                }
            }
            Section {
                Button("In den Papierkorb", role: .destructive) {
                    do {
                        try GartenDienst(kontext: kontext).inDenPapierkorb(eintrag)
                        schliessen()
                    } catch { fehler = true }
                }
                .accessibilityIdentifier("eintrag-loeschen")
            } footer: {
                Text("Aus dem Papierkorb lässt er sich \(Papierkorb.tage) Tage lang zurückholen.")
            }
        }
        .navigationTitle(w.ueberschrift)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten") } }
        .sheet(isPresented: $bearbeitet) { EintragFormular(werte: w, eintrag: eintrag) }
        .fehlerHinweis($fehler)
    }

    static func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text)
    }
}

private struct FassungenSeite: View {
    let fassungen: [Fassung]

    var body: some View {
        List(Array(fassungen.enumerated().reversed()), id: \.offset) { _, f in
            Section {
                if !f.titel.isEmpty { Text(f.titel).font(.headline) }
                Text(EintragInhalt.markdown(f.text.isEmpty ? "(ohne Text)" : f.text))
                if !f.schlagwoerter.isEmpty { Text(f.schlagwoerter.map { "#\($0)" }.joined(separator: " ")).foregroundStyle(.secondary) }
            } header: {
                Text("Stand vom \(f.geaendertAm.formatted(date: .long, time: .shortened))")
            }
        }
        .navigationTitle("Frühere Fassungen")
    }
}

struct PapierkorbSeite: View {
    @Query(filter: #Predicate<Tagebucheintrag> { $0.geloeschtAm != nil }, sort: \Tagebucheintrag.geloeschtAm, order: .reverse) private var eintraege: [Tagebucheintrag]
    @Environment(\.modelContext) private var kontext
    @State private var fragtLeeren = false
    @State private var fehler = false

    var body: some View {
        List {
            if eintraege.isEmpty {
                LifeEmptyState("Der Papierkorb ist leer", symbol: "trash").listRowBackground(Color.clear)
            }
            ForEach(eintraege) { e in
                let w = e.werte
                VStack(alignment: .leading, spacing: 2) {
                    Text(w.ueberschrift)
                    Text("\(w.datum.formatted(date: .abbreviated, time: .omitted)) · noch \(anzahl(Papierkorb.restTage(geloeschtAm: e.geloeschtAm ?? .now), "Tag", "Tage"))")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .swipeActions(edge: .leading) { Button("Zurückholen") { versuche { try $0.zurueckholen(e) } }.tint(.green) }
                .contextMenu { Button("Zurückholen", systemImage: "arrow.uturn.backward") { versuche { try $0.zurueckholen(e) } } }
                .loeschbar("„\(w.ueberschrift)“ endgültig löschen") { versuche { try $0.endgueltigLoeschen([e]) } }
                .accessibilityIdentifier("papierkorb-\(w.ueberschrift)")
                .accessibilityAction(named: "Zurückholen") { versuche { try $0.zurueckholen(e) } }
            }
            if !eintraege.isEmpty {
                Section {
                    Button("Papierkorb leeren", role: .destructive) { fragtLeeren = true }.accessibilityIdentifier("papierkorb-leeren")
                } footer: {
                    Text("Nach \(Papierkorb.tage) Tagen löscht die App Einträge im Papierkorb endgültig, mit ihren Fotos. Zum Zurückholen nach rechts wischen.")
                }
            }
        }
        .navigationTitle("Papierkorb")
        .confirmationDialog("Papierkorb leeren?", isPresented: $fragtLeeren, titleVisibility: .visible) {
            Button("Endgültig löschen", role: .destructive) { versuche { try $0.endgueltigLoeschen(eintraege) } }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("\(anzahl(eintraege.count, "Eintrag", "Einträge")) mit ihren Fotos. Das lässt sich nicht rückgängig machen.") }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

private struct ExportBlatt: View {
    let eintraege: [Tagebucheintrag]
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var mitFotos = false
    @State private var exportiert = false
    @State private var dokument: OrdnerDokument?
    @State private var ergebnis: String?

    var body: some View {
        let werte = eintraege.map(\.werte)
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Einträge", value: String(werte.count))
                    Toggle("Fotos mitnehmen", isOn: $mitFotos).accessibilityIdentifier("export-fotos")
                } footer: {
                    Text("Je Eintrag eine Markdown-Datei mit Datum, Schlagwörtern und Bezug im Kopf, ohne Standort. Für Obsidian legst du den Ordner in deinen Tresor. Mein Garten liest nichts zurück und gleicht nichts ab.")
                }
                if let erste = werte.max(by: { $0.datum < $1.datum }) {
                    Section("Vorschau des neuesten Eintrags") {
                        Text(Tagebuchexport.markdown(erste)).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                            .accessibilityIdentifier("export-vorschau")
                    }
                }
                if let ergebnis { Section { LifeNotice(.info, ergebnis) } }
            }
            .formStyle(.grouped)
            .navigationTitle("Tagebuch exportieren")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Schließen") { schliessen() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Exportieren …") {
                        let dienst = GartenDienst(kontext: kontext)
                        var bilder: [UUID: [Tagebuchexport.Bild]] = [:]
                        if mitFotos { for w in werte { bilder[w.id] = ((try? dienst.bilder(zu: w.id)) ?? []).map { .init(kennung: $0.kennung, daten: $0.bild) } } }
                        dokument = OrdnerDokument(dateien: Tagebuchexport.dateien(werte, bilder: bilder, mitFotos: mitFotos))
                        exportiert = true
                    }
                    .accessibilityIdentifier("export-starten")
                }
            }
            .fileExporter(isPresented: $exportiert, document: dokument, contentType: .folder, defaultFilename: "Gartentagebuch") { r in
                switch r {
                case .success: ergebnis = "Exportiert: \(anzahl(werte.count, "Eintrag", "Einträge"))."
                case .failure: ergebnis = "Der Export hat nicht geklappt. Bitte versuche es noch einmal."
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 480)
        #endif
    }
}

/// Ein Ordner mit den Dateien des Exports.
struct OrdnerDokument: FileDocument {
    static var readableContentTypes: [UTType] { [.folder] }
    var dateien: [Tagebuchexport.Datei]

    init(dateien: [Tagebuchexport.Datei]) { self.dateien = dateien }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.fileReadUnsupportedScheme) }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        var inhalt: [String: FileWrapper] = [:]
        for d in dateien {
            let w = FileWrapper(regularFileWithContents: d.inhalt)
            w.preferredFilename = d.name
            inhalt[d.name] = w
        }
        return FileWrapper(directoryWithFileWrappers: inhalt)
    }
}
