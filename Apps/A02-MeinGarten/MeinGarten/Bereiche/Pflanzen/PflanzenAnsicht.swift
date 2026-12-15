// Mein Garten – Bereich „Pflanzen“: alle Pflanzen mit Suche (Konzept Abschnitt 2).

import LifeDesign
import SwiftData
import SwiftUI

struct PflanzenAnsicht: View {
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @State private var suchtext = ""
    @State private var neu = false

    var body: some View {
        let treffer = pflanzen.filter { $0.passt(zu: suchtext) }
        NavigationStack {
            Group {
                if pflanzen.isEmpty {
                    LifeEmptyState("Noch keine Pflanze", symbol: "leaf",
                                   text: "Trage ein, was in deinem Garten wächst. Ein Beet ist dafür nicht nötig.") {
                        Button("Pflanze eintragen") { neu = true }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("pflanze-anlegen-leer")
                    }
                } else {
                    List {
                        abschnitt("Aktiv", treffer.filter { $0.pflanzenStatus == .aktiv && $0.beet?.ruht != true })
                        abschnitt("Im Archiv", treffer.filter { $0.pflanzenStatus == .aktiv && $0.beet?.ruht == true })
                        abschnitt("Früher", treffer.filter { $0.pflanzenStatus != .aktiv })
                    }
                    .overlay { if treffer.isEmpty { ContentUnavailableView.search(text: suchtext) } }
                    .searchable(text: $suchtext, prompt: "Name, Sorte oder Beet")
                }
            }
            .navigationTitle("Pflanzen")
            .gartenZiele()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { neu = true } label: { Label("Pflanze eintragen", systemImage: "plus") }
                        .accessibilityIdentifier("pflanze-anlegen")
                }
            }
            .sheet(isPresented: $neu) { PflanzeFormular(pflanze: nil, beet: nil) }
        }
    }

    @ViewBuilder
    private func abschnitt(_ titel: String, _ liste: [Pflanze]) -> some View {
        if !liste.isEmpty {
            Section(titel) {
                ForEach(liste) { pflanze in
                    NavigationLink(value: Ziel.pflanze(pflanze.kennung)) { PflanzenZeile(pflanze: pflanze) }
                        .accessibilityIdentifier("pflanze-\(pflanze.name)")
                }
            }
        }
    }
}

struct PflanzenZeile: View {
    let pflanze: Pflanze
    var mitBeet = true
    @Environment(\.gartenWetter) private var wetter

    private var frostGefahr: Bool { pflanze.frostGefahr(wetter) }

    private var untertitel: String {
        var teile: [String] = []
        if !pflanze.sorte.isEmpty { teile.append(pflanze.sorte) }
        if pflanze.anzahl > 1 { teile.append("\(pflanze.anzahl) Stück") }
        if mitBeet { teile.append(pflanze.beet?.name ?? "ohne Beet") }
        if pflanze.pflanzenStatus != .aktiv { teile.append(pflanze.pflanzenStatus.bezeichnung) }
        return teile.joined(separator: " · ")
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(pflanze.name)
                if !untertitel.isEmpty {
                    Text(untertitel).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if pflanze.frostempfindlich {
                if frostGefahr {
                    Label("Frost", systemImage: "snowflake")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityLabel("frostempfindlich, heute Frost erwartet")
                } else {
                    Image(systemName: "snowflake")
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("frostempfindlich")
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
