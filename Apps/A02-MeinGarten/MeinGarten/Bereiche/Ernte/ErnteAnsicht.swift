// Mein Garten – Bereich „Ernte“: Ernten, Jahresvergleich und Gartenbestand, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct ErnteAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case ernten = "Ernten", vergleich = "Vergleich", bestand = "Bestand"
        var id: String { rawValue }
        var suchhinweis: String {
            switch self {
            case .ernten: "Pflanze, Sorte oder Beet"
            case .vergleich: "Pflanze"
            case .bestand: "Name, Charge oder Lagerort"
            }
        }
    }

    private enum Blatt: String, Identifiable {
        case ernte, artikel
        var id: String { rawValue }
    }

    let jetzt: Date
    @State private var teil = Teil.ernten
    @State private var suchtext = ""
    @State private var filter = Lagerfilter()
    @State private var blatt: Blatt?

    var body: some View {
        NavigationStack {
            Group {
                switch teil {
                case .ernten: ErntenListe(suchtext: suchtext) { blatt = .ernte }
                case .vergleich: VergleichListe(suchtext: suchtext)
                case .bestand: LagerListe(suchtext: suchtext, jetzt: jetzt, filter: $filter) { blatt = .artikel }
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
                    .accessibilityIdentifier("ernte-teil")
            }
            .searchable(text: $suchtext, placement: .immerSichtbar, prompt: teil.suchhinweis)
            .navigationTitle("Ernte")
            .gartenZiele()
            .toolbar {
                if teil == .bestand { ToolbarItem { LagerFilterMenue(filter: $filter) } }
                ToolbarItem(placement: .primaryAction) {
                    if teil == .bestand {
                        Button { blatt = .artikel } label: { Label("Artikel eintragen", systemImage: "plus") }.accessibilityIdentifier("artikel-anlegen")
                    } else {
                        Button { blatt = .ernte } label: { Label("Ernte eintragen", systemImage: "plus") }.accessibilityIdentifier("ernte-anlegen")
                    }
                }
            }
            .sheet(item: $blatt) { blatt in
                switch blatt {
                case .ernte: ErnteFormular(entwurf: ErnteEntwurf())
                case .artikel: LagerFormular(entwurf: LagerEntwurf())
                }
            }
        }
        .onChange(of: teil) { suchtext = "" }
    }
}

private struct ErntenListe: View {
    @Query(sort: [SortDescriptor(\Ernte.datum, order: .reverse), SortDescriptor(\Ernte.angelegtAm, order: .reverse)]) private var ernten: [Ernte]
    let suchtext: String
    let neu: () -> Void

    var body: some View {
        let treffer = ernten.filter { $0.passt(zu: suchtext) }
        if ernten.isEmpty {
            LifeEmptyState("Noch keine Ernte", symbol: "basket",
                           text: "Trage ein, was du geerntet hast. Danach kannst du festhalten, wofür du es verwendet hast, und die Jahre vergleichen.") {
                Button("Ernte eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("ernte-anlegen-leer")
            }
        } else {
            List {
                let jahre = Dictionary(grouping: treffer) { Calendar.current.component(.year, from: $0.datum) }
                ForEach(jahre.keys.sorted(by: >), id: \.self) { jahr in
                    Section(String(jahr)) {
                        ForEach(jahre[jahr] ?? []) { ernte in
                            NavigationLink(value: Ziel.ernte(ernte.kennung)) { ErnteZeile(ernte: ernte) }
                                .accessibilityIdentifier("ernte-\(ernte.anzeigename)")
                        }
                    }
                }
            }
            .overlay { if treffer.isEmpty { ContentUnavailableView.search(text: suchtext) } }
        }
    }
}

struct ErnteZeile: View {
    let ernte: Ernte
    var mitName = true

    private var untertitel: String {
        [mitName ? ernte.datum.formatted(date: .abbreviated, time: .omitted) : "", mitName ? ernte.anzeigesorte : "", ernte.anzeigebeet]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        MengenZeile {
            Text(mitName ? ernte.anzeigename : ernte.datum.formatted(date: .abbreviated, time: .omitted))
            if !untertitel.isEmpty { Text(untertitel).font(.subheadline).foregroundStyle(.secondary) }
        } rechts: {
            Text(ernte.mengeText)
            if ernte.verwendet > 0 {
                Text(ernte.rest > 0 ? "Rest \(ernte.mengeneinheit.text(ernte.rest))" : "aufgebraucht").font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

/// Was jede Pflanze in welchem Jahr gebracht hat.
private struct VergleichListe: View {
    @Query private var ernten: [Ernte]
    let suchtext: String

    var body: some View {
        if ernten.isEmpty {
            LifeEmptyState("Noch nichts zu vergleichen", symbol: "chart.bar", text: "Sobald Ernten eingetragen sind, siehst du hier die Summen je Pflanze und Jahr.")
        } else {
            let pflanzen = Ernteuebersicht(ernten).pflanzen.filter { suchtext.isEmpty || $0.name.localizedStandardContains(suchtext) }
            List {
                ForEach(pflanzen) { pflanze in
                    Section(pflanze.name) {
                        ForEach(pflanze.jahre) { jahr in
                            MengenZeile {
                                Text(String(jahr.jahr))
                                Text(jahr.ernten == 1 ? "1 Ernte" : "\(jahr.ernten) Ernten").font(.subheadline).foregroundStyle(.secondary)
                            } rechts: {
                                Text(jahr.summe.text)
                                if !jahr.verlust.leer { Text("Verlust \(jahr.verlust.text)").font(.subheadline).foregroundStyle(.secondary) }
                            }
                        }
                    }
                }
                if !pflanzen.isEmpty {
                    Section {} footer: { Text("Stück und Gewicht zählt die App getrennt, weil sie sich nicht sicher umrechnen lassen.") }
                }
            }
            .overlay { if pflanzen.isEmpty { ContentUnavailableView.search(text: suchtext) } }
        }
    }
}
