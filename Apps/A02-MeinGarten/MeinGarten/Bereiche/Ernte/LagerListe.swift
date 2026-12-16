// Mein Garten – Gartenbestand als Liste mit Filter, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct Lagerfilter: Equatable {
    var gruppe: Lagergruppe?
    var nurHinweise = false
    var aktiv: Bool { self != Lagerfilter() }
}

struct LagerFilterMenue: View {
    @Binding var filter: Lagerfilter

    var body: some View {
        Menu {
            Toggle("Nur mit Hinweis", isOn: $filter.nurHinweise)
            Picker("Gruppe", selection: $filter.gruppe) {
                Text("Alle Gruppen").tag(Lagergruppe?.none)
                ForEach(Lagergruppe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
            }
            if filter.aktiv { Button("Filter zurücksetzen") { filter = Lagerfilter() } }
        } label: {
            Label("Filter", systemImage: filter.aktiv ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityValue(filter.aktiv ? "aktiv" : "aus")
        .accessibilityIdentifier("bestand-filter")
    }
}

struct LagerListe: View {
    @Query(sort: [SortDescriptor(\Lagerartikel.name), SortDescriptor(\Lagerartikel.angelegtAm)]) private var artikel: [Lagerartikel]
    let suchtext: String
    let jetzt: Date
    @Binding var filter: Lagerfilter
    let neu: () -> Void

    var body: some View {
        if artikel.isEmpty {
            LifeEmptyState("Noch kein Gartenbestand", symbol: "shippingbox",
                           text: "Trage Saatgut, Dünger, Erde oder Werkzeug ein. Die App zeigt dir dann, was knapp wird oder bald abläuft.") {
                Button("Artikel eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("artikel-anlegen-leer")
            }
        } else {
            let treffer = artikel.filter {
                $0.passt(zu: suchtext) && (filter.gruppe == nil || $0.lagergruppe == filter.gruppe) && (!filter.nurHinweise || !$0.hinweise(am: jetzt).isEmpty)
            }
            List {
                ForEach(Lagergruppe.allCases) { gruppe in
                    let liste = treffer.filter { $0.lagergruppe == gruppe }
                    if !liste.isEmpty {
                        Section(gruppe.bezeichnung) {
                            ForEach(liste) { eintrag in
                                NavigationLink(value: Ziel.lager(eintrag.kennung)) { LagerZeile(artikel: eintrag, jetzt: jetzt) }
                                    .accessibilityIdentifier("artikel-\(eintrag.name)")
                            }
                        }
                    }
                }
            }
            .overlay {
                if treffer.isEmpty {
                    if filter.aktiv {
                        ContentUnavailableView {
                            Label("Kein Treffer", systemImage: "line.3.horizontal.decrease.circle")
                        } description: { Text("Mit diesem Filter gibt es keinen Artikel.") } actions: { Button("Filter zurücksetzen") { filter = Lagerfilter() } }
                    } else {
                        ContentUnavailableView.search(text: suchtext)
                    }
                }
            }
        }
    }
}

private struct LagerZeile: View {
    let artikel: Lagerartikel
    let jetzt: Date

    var body: some View {
        let hinweise = artikel.hinweise(am: jetzt)
        let untertitel = [artikel.charge, artikel.lagerort].filter { !$0.isEmpty }.joined(separator: " · ")
        MengenZeile {
            Text(artikel.name)
            if !untertitel.isEmpty { Text(untertitel).font(.subheadline).foregroundStyle(.secondary) }
            if !hinweise.isEmpty {
                Text("\(Image(systemName: "exclamationmark.circle")) \(hinweise.joined(separator: " · "))")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityLabel(hinweise.joined(separator: ", "))
            }
        } rechts: {
            Text(artikel.mengeText)
        }
    }
}
