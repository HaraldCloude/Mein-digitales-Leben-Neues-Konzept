// Mein Garten – Bereich „Pflanzen“: Bestand, Bibliothek und Wunschliste (Konzept Abschnitt 2, MG5).

import LifeDesign
import SwiftData
import SwiftUI

struct PflanzenAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case bestand = "Im Garten", bibliothek = "Bibliothek", wuensche = "Wünsche"
        var id: String { rawValue }
        var suchhinweis: String {
            switch self {
            case .bestand: "Name, Sorte oder Beet"
            case .bibliothek: "Name, botanischer Name oder Familie"
            case .wuensche: "Name oder Sorte"
            }
        }
    }

    private enum Blatt: String, Identifiable {
        case pflanze, steckbrief, wunsch, bestimmung
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var kontext
    @State private var teil = Teil.bestand
    @State private var suchtext = ""
    @State private var filter = Bibliotheksfilter()
    @State private var blatt: Blatt?
    @State private var waehltDatei = false

    var body: some View {
        NavigationStack {
            Group {
                switch teil {
                case .bestand: BestandListe(suchtext: suchtext) { blatt = .pflanze }
                case .bibliothek: BibliothekListe(suchtext: suchtext, filter: $filter)
                case .wuensche: WunschListe(suchtext: suchtext) { blatt = .wunsch }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Als Leiste der Liste und nicht darüber: Sonst schiebt sich der Titel über den Umschalter, wenn sich die Schriftgröße ändert.
            .safeAreaBar(edge: .top, spacing: 0) {
                Picker("Ansicht", selection: $teil) { ForEach(Teil.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .accessibilityIdentifier("pflanzen-teil")
            }
            .searchable(text: $suchtext, placement: .immerSichtbar, prompt: teil.suchhinweis)
            .navigationTitle("Pflanzen")
            .gartenZiele()
            .toolbar {
                if teil == .bibliothek { ToolbarItem { FilterMenue(filter: $filter) } }
                ToolbarItem {
                    Button { blatt = .bestimmung } label: { Label("Pflanze per Foto bestimmen", systemImage: "camera.viewfinder") }
                        .accessibilityIdentifier("pflanze-bestimmen")
                }
                ToolbarItem(placement: .primaryAction) { hinzufuegen }
            }
            .sheet(item: $blatt) { blatt in
                switch blatt {
                case .pflanze: PflanzeFormular(pflanze: nil, beet: nil)
                case .steckbrief: SteckbriefFormular(steckbrief: nil)
                case .wunsch: WunschFormular(entwurf: WunschEntwurf())
                case .bestimmung: BestimmungAnsicht()
                }
            }
            .markdownImport(waehlt: $waehltDatei) {
                Bibliothek(eigene: (try? GartenDienst(kontext: kontext).eigeneSteckbriefe()) ?? [])
            }
        }
        .onChange(of: teil) { suchtext = "" }
    }

    @ViewBuilder
    private var hinzufuegen: some View {
        switch teil {
        case .bestand:
            Button { blatt = .pflanze } label: { Label("Pflanze eintragen", systemImage: "plus") }.accessibilityIdentifier("pflanze-anlegen")
        case .wuensche:
            Button { blatt = .wunsch } label: { Label("Wunsch eintragen", systemImage: "plus") }.accessibilityIdentifier("wunsch-anlegen")
        case .bibliothek:
            Menu {
                Button("Neuer Steckbrief", systemImage: "square.and.pencil") { blatt = .steckbrief }
                Button("Markdown-Datei importieren", systemImage: "doc.text") { waehltDatei = true }
            } label: { Label("Hinzufügen", systemImage: "plus") }
                .accessibilityIdentifier("steckbrief-anlegen")
        }
    }
}

private struct BestandListe: View {
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    let suchtext: String
    let neu: () -> Void

    var body: some View {
        let treffer = pflanzen.filter { $0.passt(zu: suchtext) }
        if pflanzen.isEmpty {
            LifeEmptyState("Noch keine Pflanze", symbol: "leaf",
                           text: "Trage ein, was in deinem Garten wächst. Ein Beet ist dafür nicht nötig.") {
                Button("Pflanze eintragen", action: neu)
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
                        .fixedSize()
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
