// Mein Leben – ein eigener Termin im Detail (Etappe ML3). Bei Serien fragt die App, worauf sich eine Änderung bezieht.

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct TerminSeite: View {
    let vorkommen: Date
    @Query private var treffer: [Kalendertermin]

    init(kennung: UUID, vorkommen: Date) {
        self.vorkommen = vorkommen
        _treffer = Query(filter: #Predicate<Kalendertermin> { $0.kennung == kennung })
    }

    var body: some View {
        if let termin = treffer.first {
            TerminInhalt(termin: termin, vorkommen: termin.rhythmus == .einmalig ? termin.beginn : vorkommen)
        } else {
            LifeEmptyState("Diesen Termin gibt es nicht mehr", symbol: "calendar")
        }
    }
}

private struct TerminInhalt: View {
    let termin: Kalendertermin
    let vorkommen: Date
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet: Serienumfang?
    @State private var fragtUmfang = false
    @State private var fragtLoeschen = false
    @State private var fertig = false
    @State private var fehler = false
    private let zeit = Zeitangaben()

    private var serie: Bool { termin.rhythmus != .einmalig }

    var body: some View {
        let ende = termin.ende(fuer: vorkommen, kalender: zeit.kalender)
        List {
            Section("Angaben") {
                LabeledContent("Beginn", value: text(vorkommen))
                LabeledContent("Ende", value: text(ende))
                LabeledContent("Wiederholung", value: termin.rhythmus.text)
                if serie { LabeledContent("Letzter Tag", value: termin.serienende.map(zeit.datumLang) ?? "ohne Ende") }
                if !termin.ort.isEmpty { LabeledContent("Ort", value: termin.ort) }
                LabeledContent("Kategorie", value: termin.art.bezeichnung)
            }
            if !termin.notiz.isEmpty { Section("Notiz") { Text(termin.notiz) } }
            Section {
                Button("Termin löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("termin-loeschen")
                    .confirmationDialog("„\(termin.titel)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
                        if serie {
                            ForEach(Serienumfang.allCases) { umfang in
                                Button(umfang.bezeichnung, role: .destructive) { loeschen(umfang) }
                            }
                        } else {
                            Button("Löschen", role: .destructive) { loeschen(.alle) }
                        }
                        Button("Abbrechen", role: .cancel) {}
                    } message: {
                        Text("Das Löschen lässt sich nicht rückgängig machen.")
                    }
            }
        }
        .navigationTitle(termin.titel)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { if serie { fragtUmfang = true } else { bearbeitet = .alle } }
                    .accessibilityIdentifier("termin-bearbeiten")
                    .confirmationDialog("Was möchtest du ändern?", isPresented: $fragtUmfang, titleVisibility: .visible) {
                        ForEach(Serienumfang.allCases) { umfang in Button(umfang.bezeichnung) { bearbeitet = umfang } }
                        Button("Abbrechen", role: .cancel) {}
                    }
            }
        }
        .sheet(item: $bearbeitet) {
            // Nach einer Änderung an einer Serie gibt es den gezeigten Termin so nicht mehr: zurück zum Kalender.
            if fertig { schliessen() }
        } content: { umfang in
            TerminFormular(termin: termin, umfang: umfang, vorkommen: vorkommen) { [serie] in fertig = serie }
        }
        .fehlerHinweis($fehler)
    }

    private func text(_ datum: Date) -> String {
        "\(zeit.wochentagKurz(datum)) \(zeit.datumLang(datum))" + (termin.ganztaegig ? "" : ", \(zeit.uhrzeit(datum))")
    }

    private func loeschen(_ umfang: Serienumfang) {
        do {
            try TerminDienst(kontext: kontext).loeschen(termin, umfang: umfang, vorkommen: vorkommen)
            schliessen()
        } catch { fehler = true }
    }
}
