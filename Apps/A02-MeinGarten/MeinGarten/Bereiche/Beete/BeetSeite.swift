// Mein Garten – ein Beet mit seinen Pflanzen.

import LifeDesign
import SwiftData
import SwiftUI

struct BeetSeite: View {
    @Query private var treffer: [Beet]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Beet> { $0.kennung == kennung })
    }

    var body: some View {
        if let beet = treffer.first {
            BeetInhalt(beet: beet)
        } else {
            LifeEmptyState("Dieses Beet gibt es nicht mehr", symbol: "square.split.2x2")
        }
    }
}

private struct BeetInhalt: View {
    let beet: Beet
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var neuePflanze = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    private var pflanzen: [Pflanze] {
        (beet.pflanzen ?? []).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            Section("Angaben") {
                LabeledContent("Art", value: beet.beetArt.bezeichnung)
                if let groesse = beet.groesse { LabeledContent("Größe", value: "\(Zahleneingabe.text(groesse)) m²") }
                if let lage = beet.beetLage { LabeledContent("Lage", value: lage.bezeichnung) }
                if !beet.notiz.isEmpty { Text(beet.notiz) }
            }
            Section("Pflanzen") {
                ForEach(pflanzen) { pflanze in
                    NavigationLink(value: Ziel.pflanze(pflanze.kennung)) { PflanzenZeile(pflanze: pflanze, mitBeet: false) }
                        .accessibilityIdentifier("pflanze-\(pflanze.name)")
                }
                Button { neuePflanze = true } label: { Label("Pflanze hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("pflanze-in-beet")
            }
            ArbeitenAbschnitt(arbeiten: beet.arbeiten ?? [], zuordnung: .beet(beet.kennung))
            Section {
                Button("Beet löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("beet-loeschen")
            }
        }
        .navigationTitle(beet.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(isPresented: $bearbeitet) { BeetFormular(beet: beet) }
        .sheet(isPresented: $neuePflanze) { PflanzeFormular(pflanze: nil, beet: beet.kennung) }
        .confirmationDialog("„\(beet.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                do {
                    try GartenDienst(kontext: kontext).loeschen(beet)
                    schliessen()
                } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Pflanzen und Arbeiten bleiben ohne Beet erhalten. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }
}
