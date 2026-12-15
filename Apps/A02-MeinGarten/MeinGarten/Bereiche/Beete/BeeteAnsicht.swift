// Mein Garten – Bereich „Beete“: Liste aller Beete (Konzept Abschnitt 2).

import LifeDesign
import SwiftData
import SwiftUI

struct BeeteAnsicht: View {
    @Query(sort: \Beet.name) private var beete: [Beet]
    @State private var neu = false

    var body: some View {
        NavigationStack {
            Group {
                if beete.isEmpty {
                    LifeEmptyState("Noch kein Beet", symbol: "square.split.2x2",
                                   text: "Lege dein erstes Beet an. Auch Töpfe, Gewächshaus und Rasen passen hierher.") {
                        Button("Beet anlegen") { neu = true }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("beet-anlegen-leer")
                    }
                } else {
                    List(beete) { beet in
                        NavigationLink(value: Ziel.beet(beet.kennung)) { BeetZeile(beet: beet) }
                            .accessibilityIdentifier("beet-\(beet.name)")
                    }
                }
            }
            .navigationTitle("Beete")
            .gartenZiele()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { neu = true } label: { Label("Beet anlegen", systemImage: "plus") }
                        .accessibilityIdentifier("beet-anlegen")
                }
            }
            .sheet(isPresented: $neu) { BeetFormular(beet: nil) }
        }
    }
}

private struct BeetZeile: View {
    let beet: Beet

    var body: some View {
        let anzahl = beet.aktivePflanzen.count
        VStack(alignment: .leading, spacing: 2) {
            Text(beet.name)
            Text(beet.beschreibung).font(.subheadline).foregroundStyle(.secondary)
            Text(anzahl == 0 ? "keine Pflanzen" : anzahl == 1 ? "1 Pflanze" : "\(anzahl) Pflanzen")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
