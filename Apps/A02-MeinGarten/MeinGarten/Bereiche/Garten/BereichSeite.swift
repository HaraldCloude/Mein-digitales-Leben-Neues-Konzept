// Mein Garten – ein Gartenbereich mit dem, was darin liegt, Etappe MG4.

import LifeDesign
import SwiftData
import SwiftUI

struct BereichSeite: View {
    @Query private var treffer: [Gartenbereich]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Gartenbereich> { $0.kennung == kennung })
    }

    var body: some View {
        if let bereich = treffer.first, let garten = bereich.garten {
            BereichInhalt(bereich: bereich, garten: garten)
        } else {
            LifeEmptyState("Diesen Bereich gibt es nicht mehr", symbol: "map")
        }
    }
}

private struct BereichInhalt: View {
    private enum Blatt: String, Identifiable {
        case bearbeiten, unterbereich, beet
        var id: String { rawValue }
    }

    let bereich: Gartenbereich
    let garten: Garten
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        List {
            Section("Angaben") {
                LabeledContent("Art", value: bereich.bereichsArt.bezeichnung)
                LabeledContent("Liegt in", value: bereich.eltern?.name ?? garten.name)
                if let licht = bereich.lichtLage { LabeledContent("Licht", value: licht.bezeichnung) }
                if !bereich.notiz.isEmpty { Text(bereich.notiz) }
            }
            Section("Beete") {
                ForEach(bereich.aktiveBeete) { BeetLink(beet: $0) }
                Button { blatt = .beet } label: { Label("Beet hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("beet-anlegen")
            }
            Section("Bereiche darin") {
                ForEach((bereich.unterbereiche ?? []).nachName()) { unter in
                    NavigationLink(value: Ziel.bereich(unter.kennung)) { BereichZeile(bereich: unter) }
                        .accessibilityIdentifier("bereich-\(unter.name)")
                }
                Button { blatt = .unterbereich } label: { Label("Bereich hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("bereich-anlegen")
            }
            FlaechenAbschnitt(flaechen: Flaechen(bereich))
            ArbeitenAbschnitt(arbeiten: bereich.arbeiten ?? [], zuordnung: .bereich(bereich.kennung))
            Section {
                Button("Bereich löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("bereich-loeschen")
            }
        }
        .navigationTitle(bereich.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: BereichFormular(bereich: bereich, garten: garten)
            case .unterbereich: BereichFormular(bereich: nil, garten: garten, eltern: bereich.kennung)
            case .beet: BeetFormular(beet: nil, garten: garten.kennung, bereich: bereich.kennung)
            }
        }
        .confirmationDialog("„\(bereich.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                do {
                    try GartenDienst(kontext: kontext).loeschen(bereich)
                    schliessen()
                } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Beete und Bereiche darin bleiben erhalten und gehören dann zu „\(bereich.eltern?.name ?? garten.name)“. Arbeiten gelten danach für den ganzen Garten. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }
}
