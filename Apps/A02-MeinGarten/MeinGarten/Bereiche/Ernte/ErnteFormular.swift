// Mein Garten – Ernte und Verwendung eintragen, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct ErnteFormular: View {
    @State var entwurf: ErnteEntwurf
    var ernte: Ernte?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @Query(sort: \Beet.name) private var beete: [Beet]

    private var gewaehlt: Pflanze? { pflanzen.first { $0.kennung == entwurf.pflanze } }

    private func titel(_ p: Pflanze) -> String { [p.name, p.sorte, p.beet?.name ?? ""].filter { !$0.isEmpty }.joined(separator: " · ") }

    var body: some View {
        FormularRahmen(titel: ernte == nil ? "Neue Ernte" : "Ernte bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: ernte)
        } inhalt: {
            Section {
                Picker("Pflanze", selection: $entwurf.pflanze) {
                    Text("Andere").tag(UUID?.none)
                    ForEach(pflanzen) { Text(titel($0)).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("wahl-pflanze")
                .onChange(of: entwurf.pflanze) { entwurf.waehlen(gewaehlt) }
                if entwurf.pflanze == nil {
                    EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Tomate").accessibilityIdentifier("feld-name")
                    EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig").accessibilityIdentifier("feld-sorte")
                }
                Picker("Beet", selection: $entwurf.beet) {
                    Text("Ohne Beet").tag(UUID?.none)
                    ForEach(beete.filter { !$0.ruht || $0.kennung == entwurf.beet }) { Text($0.nameMitGarten(true)).tag(Optional($0.kennung)) }
                }
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
            }
            Section {
                EingabeZeile("Menge", text: $entwurf.menge).accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                Picker("Einheit", selection: $entwurf.einheit) { ForEach(Mengeneinheit.fuerErnte) { Text($0.bezeichnung).tag($0) } }
                    .disabled(entwurf.verwendet > 0)
                    .accessibilityIdentifier("wahl-einheit")
                if !entwurf.menge.isEmpty && !entwurf.mengeGueltig {
                    LifeNotice(.warnung, entwurf.verwendet > 0
                               ? "Davon sind schon \(entwurf.einheit.text(entwurf.verwendet)) verwendet. Weniger kann die Ernte nicht sein."
                               : "Bitte gib eine Zahl über 0 ein.")
                }
                Picker("Qualität", selection: $entwurf.qualitaet) {
                    Text("Keine Angabe").tag(Erntequalitaet?.none)
                    ForEach(Erntequalitaet.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                if ernte == nil, gewaehlt?.pflanzenStatus == .aktiv {
                    Toggle("Letzte Ernte dieser Pflanze", isOn: $entwurf.letzteErnte).accessibilityIdentifier("schalter-letzte-ernte")
                }
            } footer: {
                if entwurf.letzteErnte { Text("Die Pflanze steht danach unter „Früher“.") }
            }
            Section {
                EingabeZeile("Verlust", text: $entwurf.verlust, hinweis: "freiwillig").accessibilityIdentifier("feld-verlust").zahlenTastatur(mitKomma: true)
                if entwurf.verlustGelesen == nil { LifeNotice(.warnung, "Bitte gib eine Zahl ein oder lass das Feld leer.") }
                if (entwurf.verlustGelesen ?? 0) > 0 {
                    EingabeZeile("Grund", text: $entwurf.verlustgrund, hinweis: "z. B. Fäule").accessibilityIdentifier("feld-grund")
                }
            } footer: {
                Text("Was schon bei der Ernte unbrauchbar war, in derselben Einheit. Es zählt nicht zur Menge.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

struct VerwendungFormular: View {
    let ernte: Ernte
    @State private var entwurf = VerwendungEntwurf()
    @Environment(\.modelContext) private var kontext

    var body: some View {
        let rest = ernte.rest
        let menge = entwurf.gelesen(rest: rest)
        FormularRahmen(titel: "Verwendung", gueltig: menge != nil) {
            try GartenDienst(kontext: kontext).verwenden(entwurf, von: ernte)
        } inhalt: {
            Section {
                Picker("Wofür", selection: $entwurf.art) { ForEach(Verwendungsart.allCases) { Text($0.bezeichnung).tag($0) } }
                EingabeZeile("Menge in \(ernte.mengeneinheit.bezeichnung)", text: $entwurf.menge)
                    .accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                Button("Ganzen Rest übernehmen") { entwurf.menge = Zahleneingabe.text(rest) }.accessibilityIdentifier("ganzer-rest")
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig")
            } footer: {
                Text(menge.map { "Danach übrig: \(ernte.mengeneinheit.text(Menge.runden(rest - $0)))" } ?? "Übrig: \(ernte.mengeneinheit.text(rest))")
            }
            if !entwurf.menge.isEmpty && menge == nil {
                LifeNotice(.warnung, "Bitte gib eine Zahl über 0 und höchstens \(Zahleneingabe.text(rest)) ein.")
            }
        }
    }
}
