// Mein Garten – Boden, Messwerte, Düngung und Wasser eines Beetes, Etappe MG9.

import LifeDesign
import SwiftData
import SwiftUI

struct BeetBodenSeite: View {
    @Query private var treffer: [Beet]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Beet> { $0.kennung == kennung })
    }

    var body: some View {
        if let beet = treffer.first { BeetBodenInhalt(beet: beet) } else { LifeEmptyState("Dieses Beet gibt es nicht mehr", symbol: "square.split.2x2") }
    }
}

private struct BeetBodenInhalt: View {
    private enum Blatt: String, Identifiable {
        case boden, messung, gabe, giessen
        var id: String { rawValue }
    }

    let beet: Beet
    @Environment(\.modelContext) private var kontext
    @State private var blatt: Blatt?
    @State private var alleGaben = false
    @State private var alleWasser = false
    @State private var fehler = false

    var body: some View {
        let messungen = (beet.messungen ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) }
        let gaben = (beet.gaben ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) }
        let wasser = (beet.wasser ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) }
        List {
            boden
            Section {
                let reihen = Dictionary(grouping: messungen, by: \.reihe)
                ForEach(reihen.keys.sorted(), id: \.self) { MessreiheZeile(messungen: reihen[$0] ?? []) { m in versuche { try $0.loeschen(m) } } }
                Button { blatt = .messung } label: { Label("Messwert eintragen", systemImage: "plus") }.accessibilityIdentifier("messung-anlegen")
            } header: {
                Text("Messwerte")
            } footer: {
                Text("Die App bewertet die Werte nicht. Verschiedene Messverfahren lassen sich nur schwer vergleichen.")
            }
            Section {
                ForEach(alleGaben ? gaben : Array(gaben.prefix(5))) { g in
                    zeile("\(g.bezeichnung): \(g.mengeText)", [g.datum.formatted(date: .abbreviated, time: .omitted), g.ausBestand ? "aus dem Bestand" : "", g.notiz], loeschen: "„\(g.bezeichnung)“ löschen") {
                        versuche { try $0.loeschen(g) }
                    }
                    .accessibilityIdentifier("gabe-\(g.bezeichnung)")
                }
                if gaben.count > 5, !alleGaben { Button("Alle \(gaben.count) zeigen") { alleGaben = true } }
                Button { blatt = .gabe } label: { Label("Düngung eintragen", systemImage: "plus") }.accessibilityIdentifier("gabe-anlegen")
            } header: {
                Text("Dünger, Kompost und Mulch")
            } footer: {
                Text("Wie viel nötig ist, sagen Bodenbefund und Packung. Die App empfiehlt keine Mengen.")
            }
            Section("Gegossen") {
                ForEach(alleWasser ? wasser : Array(wasser.prefix(5))) { WasserZeile(eintrag: $0, mitOrt: false) }
                if wasser.count > 5, !alleWasser { Button("Alle \(wasser.count) zeigen") { alleWasser = true } }
                Button { blatt = .giessen } label: { Label("Gießen eintragen", systemImage: "drop") }.accessibilityIdentifier("giessen-anlegen")
            }
        }
        .navigationTitle(beet.name)
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .boden: BodenFormular(beet: beet)
            case .messung: MessungFormular(beet: beet)
            case .gabe: GabeFormular(beet: beet)
            case .giessen: WasserFormular(entwurf: WasserEntwurf(.gegossen, ort: beet.kennung))
            }
        }
        .fehlerHinweis($fehler)
    }

    private var boden: some View {
        let e = BodenEntwurf(beet)
        return Section("Boden") {
            LabeledContent("Bodenart", value: e.bodenart?.bezeichnung ?? "unbekannt")
            if let humus = e.humus { LabeledContent("Humus", value: humus.bezeichnung) }
            if let fest = e.verdichtung { LabeledContent("Verdichtung", value: fest.bezeichnung) }
            if let abzug = e.wasserabzug { LabeledContent("Wasser versickert", value: abzug.bezeichnung) }
            if !e.notiz.isEmpty { Text(e.notiz) }
            Button(e.leer ? "Boden beschreiben" : "Angaben ändern") { blatt = .boden }.accessibilityIdentifier("boden-bearbeiten")
        }
    }

    private func zeile(_ titel: String, _ zusatz: [String], loeschen: String, _ aktion: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titel)
            Text(zusatz.filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .loeschbar(loeschen, aktion)
    }

    private func versuche(_ aktion: (GartenDienst) throws -> Void) {
        do { try aktion(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

extension View {
    /// Löschen durch Wischen oder langes Drücken, immer mit Rückfrage.
    func loeschbar(_ titel: String, _ aktion: @escaping () -> Void) -> some View { modifier(Loeschbar(titel: titel, aktion: aktion)) }
}

private struct Loeschbar: ViewModifier {
    let titel: String
    let aktion: () -> Void
    @State private var fragt = false

    func body(content: Content) -> some View {
        content
            .swipeActions { Button("Löschen") { fragt = true }.tint(.red) }
            .contextMenu { Button("Löschen", systemImage: "trash", role: .destructive) { fragt = true } }
            .confirmationDialog(titel + "?", isPresented: $fragt, titleVisibility: .visible) {
                Button("Löschen", role: .destructive, action: aktion)
                Button("Abbrechen", role: .cancel) {}
            }
    }
}

/// Neuester Wert einer Messreihe; aufgeklappt die früheren.
private struct MessreiheZeile: View {
    /// Neueste zuerst, gleiche Größe und Einheit.
    let messungen: [Bodenmessung]
    let loeschen: (Bodenmessung) -> Void

    var body: some View {
        if let neu = messungen.first {
            if messungen.count == 1 {
                angabe(neu)
            } else {
                DisclosureGroup {
                    ForEach(messungen.dropFirst()) { angabe($0) }
                } label: { angabe(neu) }
            }
        }
    }

    private func angabe(_ m: Bodenmessung) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            LabeledContent(m.bezeichnung, value: m.wertText)
            Text([m.herkunft, m.notiz].filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("messung-\(m.bezeichnung)")
        .loeschbar("„\(m.bezeichnung) \(m.wertText)“ löschen") { loeschen(m) }
    }
}

private struct BodenFormular: View {
    let beet: Beet
    @State private var entwurf: BodenEntwurf
    @Environment(\.modelContext) private var kontext

    init(beet: Beet) {
        self.beet = beet
        _entwurf = State(initialValue: BodenEntwurf(beet))
    }

    var body: some View {
        FormularRahmen(titel: "Boden", gueltig: true) {
            try GartenDienst(kontext: kontext).sichern(entwurf, bei: beet)
        } inhalt: {
            Section {
                Picker("Bodenart", selection: $entwurf.bodenart) {
                    Text("Unbekannt").tag(Bodenart?.none)
                    ForEach(Bodenart.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                .accessibilityIdentifier("wahl-bodenart")
                stufe("Humus", $entwurf.humus)
                stufe("Verdichtung", $entwurf.verdichtung)
                Picker("Wasser versickert", selection: $entwurf.wasserabzug) {
                    Text("Unbekannt").tag(Wasserabzug?.none)
                    ForEach(Wasserabzug.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
            } footer: {
                Text("Deine eigene Einschätzung. Sandiger Boden rieselt durch die Finger, lehmiger lässt sich formen, Ton glänzt beim Verreiben.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }

    private func stufe(_ titel: String, _ wahl: Binding<Bodenstufe?>) -> some View {
        Picker(titel, selection: wahl) {
            Text("Unbekannt").tag(Bodenstufe?.none)
            ForEach(Bodenstufe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
        }
    }
}

private struct MessungFormular: View {
    let beet: Beet
    @State private var entwurf = MessungEntwurf()
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Messwert", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).eintragen(entwurf, bei: beet)
        } inhalt: {
            Section {
                Picker("Gemessen", selection: $entwurf.groesse) { ForEach(Messgroesse.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-groesse")
                if entwurf.groesse == .sonstige { EingabeZeile("Bezeichnung", text: $entwurf.eigenerName, hinweis: "z. B. Bor").accessibilityIdentifier("feld-name") }
                // Minusgrade brauchen die volle Tastatur.
                if entwurf.groesse == .temperatur {
                    EingabeZeile("Wert", text: $entwurf.wert).accessibilityIdentifier("feld-wert")
                } else {
                    EingabeZeile("Wert", text: $entwurf.wert).accessibilityIdentifier("feld-wert").zahlenTastatur(mitKomma: true)
                }
                if entwurf.groesse.einheiten.count > 1 {
                    Picker("Einheit", selection: $entwurf.einheit) { ForEach(entwurf.groesse.einheiten, id: \.self) { Text($0).tag($0) } }
                } else if entwurf.groesse == .sonstige {
                    EingabeZeile("Einheit", text: $entwurf.einheit, hinweis: "z. B. mg/kg").accessibilityIdentifier("feld-einheit")
                }
                if !entwurf.wert.isEmpty && entwurf.wertGelesen == nil {
                    let b = entwurf.groesse.moeglich(entwurf.einheit)
                    LifeNotice(.warnung, "Bitte gib eine Zahl von \(Zahleneingabe.text(b.lowerBound)) bis \(Zahleneingabe.text(b.upperBound)) ein.")
                }
            }
            Section {
                DatePicker("Gemessen am", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Womit", text: $entwurf.verfahren, hinweis: "z. B. Teststreifen, Labor").accessibilityIdentifier("feld-verfahren")
                EingabeZeile("Tiefe in cm", text: $entwurf.tiefe, hinweis: "freiwillig").accessibilityIdentifier("feld-tiefe").zahlenTastatur(mitKomma: true)
                if !entwurf.tiefeGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl von 0 bis 500 ein oder lass das Feld leer.") }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

private struct GabeFormular: View {
    let beet: Beet
    @State private var entwurf = GabeEntwurf()
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Lagerartikel.name) private var artikel: [Lagerartikel]

    var body: some View {
        let waehlbar = artikel.filter { [.duenger, .erde, .verbrauch].contains($0.lagergruppe) && $0.menge > 0 }
        let gewaehlt = waehlbar.first { $0.kennung == entwurf.artikel }
        let gueltig = entwurf.gueltig(bestand: gewaehlt?.menge)
        FormularRahmen(titel: "Düngung", gueltig: gueltig) {
            try GartenDienst(kontext: kontext).eintragen(entwurf, bei: beet)
        } inhalt: {
            Section {
                Picker("Art", selection: $entwurf.art) { ForEach(Gabenart.allCases) { Text($0.bezeichnung).tag($0) } }.accessibilityIdentifier("wahl-gabe")
                if !waehlbar.isEmpty {
                    Picker("Aus dem Bestand", selection: Binding(get: { entwurf.artikel }, set: { k in entwurf.waehlen(waehlbar.first { $0.kennung == k }) })) {
                        Text("Nein").tag(UUID?.none)
                        ForEach(waehlbar) { Text("\($0.anzeigename), \($0.mengeText)").tag(Optional($0.kennung)) }
                    }
                    .accessibilityIdentifier("wahl-artikel")
                }
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Hornspäne").accessibilityIdentifier("feld-name")
                EingabeZeile(gewaehlt.map { "Menge in \($0.mengeneinheit.bezeichnung)" } ?? "Menge", text: $entwurf.menge, hinweis: gewaehlt == nil ? "freiwillig" : "")
                    .accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                if gewaehlt == nil { Picker("Einheit", selection: $entwurf.einheit) { ForEach(Mengeneinheit.allCases) { Text($0.bezeichnung).tag($0) } } }
                if !gueltig, !entwurf.menge.isEmpty {
                    LifeNotice(.warnung, gewaehlt.map { "Bitte gib eine Zahl über 0 und höchstens \(Zahleneingabe.text($0.menge)) ein." } ?? "Bitte gib eine Zahl über 0 ein oder lass das Feld leer.")
                }
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
            } footer: {
                Text(gewaehlt == nil ? "Wie viel du brauchst, steht auf der Packung und im Bodenbefund." : "Die Menge geht beim Sichern vom Gartenbestand ab.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}
