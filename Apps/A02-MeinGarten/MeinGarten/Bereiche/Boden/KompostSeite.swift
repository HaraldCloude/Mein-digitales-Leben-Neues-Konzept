// Mein Garten – Kompostmieten mit Verlauf, Etappe MG9. Die Phase ändert sich nur von Hand.

import LifeDesign
import SwiftData
import SwiftUI

struct KompostListe: View {
    @Query(sort: [SortDescriptor(\Kompost.begonnenAm, order: .reverse), SortDescriptor(\Kompost.name)]) private var komposte: [Kompost]
    let neu: () -> Void

    var body: some View {
        if komposte.isEmpty {
            LifeEmptyState("Noch kein Kompost", symbol: "arrow.3.trianglepath",
                           text: "Lege für jeden Haufen oder Behälter einen Eintrag an und halte fest, was hineinkommt und wann du ihn umsetzt.") {
                Button("Kompost anlegen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("kompost-anlegen-leer")
            }
        } else {
            List {
                abschnitt("In Arbeit", komposte.filter { $0.kompostphase != .leer })
                abschnitt("Aufgebraucht", komposte.filter { $0.kompostphase == .leer })
            }
        }
    }

    @ViewBuilder
    private func abschnitt(_ titel: String, _ liste: [Kompost]) -> some View {
        if !liste.isEmpty {
            Section(titel) {
                ForEach(liste) { k in
                    NavigationLink(value: Ziel.kompost(k.kennung)) {
                        MengenZeile {
                            Text(k.name)
                            Text("begonnen \(k.begonnenAm.formatted(.dateTime.month(.wide).year()))").font(.subheadline).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } rechts: {
                            Text(k.kompostphase.bezeichnung).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("kompost-\(k.name)")
                }
            }
        }
    }
}

struct KompostSeite: View {
    @Query private var treffer: [Kompost]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Kompost> { $0.kennung == kennung })
    }

    var body: some View {
        if let kompost = treffer.first { KompostInhalt(kompost: kompost) } else { LifeEmptyState("Diesen Kompost gibt es nicht mehr", symbol: "arrow.3.trianglepath") }
    }
}

private struct KompostInhalt: View {
    private enum Blatt: String, Identifiable {
        case bearbeiten, ereignis
        var id: String { rawValue }
    }

    let kompost: Kompost
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        List {
            Section {
                LabeledContent("Stand", value: kompost.kompostphase.bezeichnung)
                LabeledContent("Begonnen am", value: kompost.begonnenAm.formatted(date: .long, time: .omitted))
                if !kompost.ort.isEmpty { LabeledContent("Standort", value: kompost.ort) }
                if !kompost.notiz.isEmpty { Text(kompost.notiz) }
            } header: {
                Text("Angaben")
            } footer: {
                Text("Ob Kompost reif ist, sagt nicht das Alter. Reifer Kompost ist dunkel, krümelig und riecht nach Waldboden.")
            }
            Section("Verlauf") {
                Button { blatt = .ereignis } label: { Label("Eintrag hinzufügen", systemImage: "plus") }.accessibilityIdentifier("ereignis-anlegen")
                ForEach(kompost.verlauf) { e in
                    VStack(alignment: .leading, spacing: 2) {
                        Text([e.kompostart.bezeichnung, e.wertText].compactMap(\.self).joined(separator: ": "))
                        Text([e.datum.formatted(date: .abbreviated, time: .omitted), e.notiz].filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("ereignis-\(e.kompostart.bezeichnung)")
                    .loeschbar("Diesen Eintrag löschen") { versuche { try $0.loeschen(e) } }
                }
            }
            Section { Button("Kompost löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("kompost-loeschen") }
        }
        .navigationTitle(kompost.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: KompostFormular(entwurf: KompostEntwurf(kompost), kompost: kompost)
            case .ereignis: EreignisFormular(kompost: kompost)
            }
        }
        .confirmationDialog("„\(kompost.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(kompost); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der Verlauf wird mitgelöscht. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ aktion: (GartenDienst) throws -> Void) {
        do { try aktion(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

struct KompostFormular: View {
    @State var entwurf: KompostEntwurf
    var kompost: Kompost?
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: kompost == nil ? "Neuer Kompost" : "Kompost bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: kompost)
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Linker Behälter").accessibilityIdentifier("feld-name")
                EingabeZeile("Standort", text: $entwurf.ort, hinweis: "freiwillig").accessibilityIdentifier("feld-ort")
                DatePicker("Begonnen am", selection: $entwurf.begonnenAm, in: ...Date(), displayedComponents: .date)
                Picker("Stand", selection: $entwurf.phase) { ForEach(Kompostphase.allCases) { Text($0.bezeichnung).tag($0) } }.accessibilityIdentifier("wahl-phase")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

private struct EreignisFormular: View {
    let kompost: Kompost
    @State private var entwurf = KompostereignisEntwurf()
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Eintrag zum Kompost", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).eintragen(entwurf, bei: kompost)
        } inhalt: {
            Section {
                Picker("Was", selection: $entwurf.art) { ForEach(Kompostart.allCases) { Text($0.bezeichnung).tag($0) } }.accessibilityIdentifier("wahl-ereignis")
                if let einheit = entwurf.art.einheit {
                    EingabeZeile(einheit == "Liter" ? "Menge in Liter" : "Temperatur in °C", text: $entwurf.wert, hinweis: "freiwillig")
                        .accessibilityIdentifier("feld-wert").zahlenTastatur(mitKomma: true)
                    if !entwurf.gueltig { LifeNotice(.warnung, entwurf.art == .temperatur ? "Bitte gib eine Zahl bis 100 ein oder lass das Feld leer." : "Bitte gib eine Zahl über 0 ein oder lass das Feld leer.") }
                }
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig").accessibilityIdentifier("feld-notiz")
            } footer: {
                Text("Der Stand des Komposts ändert sich dadurch nicht. Du stellst ihn unter „Bearbeiten“ um.")
            }
        }
    }
}
