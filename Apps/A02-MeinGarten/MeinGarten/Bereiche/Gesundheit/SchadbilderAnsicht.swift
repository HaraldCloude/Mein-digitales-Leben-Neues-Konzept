// Mein Garten – Sammlung häufiger Schadbilder zum Nachschlagen (M02.09), Etappe MG12.

import SwiftUI
import LifeDesign

struct SchadbilderAnsicht: View {
    @State private var suche = ""
    @State private var symptom: Symptom?
    @State private var art: Ursachenart?

    private var treffer: [Schadbilder.Eintrag] {
        Schadbilder.eintraege.filter { e in
            e.passt(zu: suche) && (symptom.map { e.symptome.contains($0) } ?? true) && (art.map { e.art == $0 } ?? true)
        }
    }

    var body: some View {
        List {
            Section {
                ForEach(treffer) { e in
                    NavigationLink { SchadbildSeite(eintrag: e) } label: { SchadbildZeile(eintrag: e) }
                        .accessibilityIdentifier("schadbild-\(e.id)")
                }
            } footer: {
                Text(Schadbilder.lizenz)
            }
        }
        .overlay {
            if treffer.isEmpty { ContentUnavailableView.search(text: suche) }
        }
        .searchable(text: $suche, prompt: "Name, Pflanze oder Merkmal")
        .navigationTitle("Schadbilder")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem {
                Menu {
                    Picker("Art", selection: $art) {
                        Text("Alle Arten").tag(Ursachenart?.none)
                        ForEach([Ursachenart.schaedling, .krankheit, .stress]) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                    Picker("Symptom", selection: $symptom) {
                        Text("Alle Symptome").tag(Symptom?.none)
                        ForEach(Symptom.allCases.filter { $0 != .sonstiges }) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                } label: {
                    Label("Filtern", systemImage: symptom == nil && art == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
                .accessibilityIdentifier("schadbild-filter")
            }
        }
    }
}

struct SchadbildZeile: View {
    let eintrag: Schadbilder.Eintrag

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(eintrag.name)
            Text("\(eintrag.art.bezeichnung) · \(eintrag.pflanzen)").font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SchadbildSeite: View {
    let eintrag: Schadbilder.Eintrag
    /// Gesetzt, wenn die Seite aus einem Fall geöffnet wurde: Dann lässt sich der Eintrag als Verdacht übernehmen.
    var uebernehmen: ((Verdacht) -> Void)?
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        List {
            Section {
                Text(eintrag.merkmal)
                if let b = eintrag.botanisch { LabeledContent("Wissenschaftlich", value: b) }
                LabeledContent("Art", value: eintrag.art.bezeichnung)
                LabeledContent("Betrifft", value: eintrag.pflanzen)
            }
            Section("Typische Symptome") {
                ForEach(eintrag.symptome) { Text($0.bezeichnung) }
            }
            if let uebernehmen {
                Section {
                    Button { uebernehmen(eintrag.verdacht); schliessen() } label: { Label("Als Verdacht eintragen", systemImage: "plus.circle") }
                        .accessibilityIdentifier("schadbild-uebernehmen")
                } footer: {
                    Text("Wird als „vermutet“ eingetragen. Ob es stimmt, sagt erst eine genaue Prüfung.")
                }
            }
            Section {
                if let adresse = eintrag.quelleAdresse { Link(eintrag.quelle, destination: adresse).accessibilityIdentifier("schadbild-quelle") }
            } header: {
                Text("Quelle")
            } footer: {
                Text(Schadbilder.lizenz)
            }
        }
        .navigationTitle(eintrag.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
