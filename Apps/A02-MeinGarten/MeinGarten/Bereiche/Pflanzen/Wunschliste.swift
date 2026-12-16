// Mein Garten – Wunschliste: Pflanzen, die noch nicht im Garten stehen, Etappe MG5.

import LifeDesign
import SwiftData
import SwiftUI

struct WunschListe: View {
    @Query(sort: [SortDescriptor(\Pflanzenwunsch.dringlichkeit), SortDescriptor(\Pflanzenwunsch.name)]) private var wuensche: [Pflanzenwunsch]
    let suchtext: String
    let neu: () -> Void
    @State private var bearbeitet: Pflanzenwunsch?

    var body: some View {
        let treffer = wuensche.filter { suchtext.isEmpty || [$0.name, $0.sorte, $0.notiz].contains { $0.localizedStandardContains(suchtext) } }
        if wuensche.isEmpty {
            LifeEmptyState("Noch keine Wünsche", symbol: "heart",
                           text: "Merke dir hier, was du noch pflanzen möchtest. Zum Bestand zählt es erst, wenn du es in den Garten übernimmst.") {
                Button("Wunsch eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("wunsch-anlegen-leer")
            }
        } else {
            List {
                ForEach(Dringlichkeit.allCases) { stufe in
                    let liste = treffer.filter { $0.stufe == stufe }
                    if !liste.isEmpty {
                        Section(stufe.bezeichnung) {
                            ForEach(liste) { wunsch in
                                Button { bearbeitet = wunsch } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(wunsch.name)
                                        if !wunsch.beschreibung.isEmpty { Text(wunsch.beschreibung).font(.subheadline).foregroundStyle(.secondary) }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(.rect)
                                    .accessibilityElement(children: .combine)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("wunsch-\(wunsch.name)")
                            }
                        }
                    }
                }
            }
            .overlay { if treffer.isEmpty { ContentUnavailableView.search(text: suchtext) } }
            .sheet(item: $bearbeitet) { WunschFormular(entwurf: WunschEntwurf($0), wunsch: $0) }
        }
    }
}

struct WunschFormular: View {
    @State var entwurf: WunschEntwurf
    var wunsch: Pflanzenwunsch?
    var nachSichern: () -> Void = {}
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query(sort: \Beet.name) private var beete: [Beet]
    @State private var uebernimmt = false
    @State private var fehler = false

    var body: some View {
        FormularRahmen(titel: wunsch == nil ? "Neuer Wunsch" : "Wunsch", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: wunsch)
            nachSichern()
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Himbeere").accessibilityIdentifier("feld-name")
                EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig").accessibilityIdentifier("feld-sorte")
                EingabeZeile("Anzahl", text: $entwurf.anzahl).accessibilityIdentifier("feld-anzahl").zahlenTastatur(mitKomma: false)
                if !entwurf.anzahlGueltig { LifeNotice(.warnung, "Bitte gib eine ganze Zahl ab 1 ein.") }
                SteckbriefWahl(auswahl: $entwurf.steckbrief, name: entwurf.name)
            }
            Section {
                Picker("Wann", selection: $entwurf.dringlichkeit) { ForEach(Dringlichkeit.allCases) { Text($0.bezeichnung).tag($0) } }
                Picker("Beet", selection: $entwurf.beet) {
                    Text("Noch offen").tag(UUID?.none)
                    ForEach(beete.filter { !$0.ruht || $0.kennung == entwurf.beet }) { Text($0.nameMitGarten(true)).tag(Optional($0.kennung)) }
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
            if let wunsch {
                Section {
                    Button("In den Garten übernehmen") { uebernimmt = true }.accessibilityIdentifier("wunsch-uebernehmen")
                    Button("Wunsch löschen", role: .destructive) {
                        do {
                            schliessen()
                            try GartenDienst(kontext: kontext).loeschen(wunsch)
                        } catch { fehler = true }
                    }
                    .accessibilityIdentifier("wunsch-loeschen")
                }
            }
        }
        .fehlerHinweis($fehler)
        .sheet(isPresented: $uebernimmt) {
            if let wunsch { PflanzeFormular(wunsch: wunsch, beete: beete) { schliessen() } }
        }
        .onAppear { if let beet = entwurf.beet, !beete.contains(where: { $0.kennung == beet }) { entwurf.beet = nil } }
    }
}
