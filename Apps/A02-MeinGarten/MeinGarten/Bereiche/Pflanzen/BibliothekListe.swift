// Mein Garten – Pflanzenbibliothek: suchen, filtern, eigene Steckbriefe anlegen und importieren, Etappe MG5.

import LifeDesign
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct Bibliotheksfilter: Equatable {
    var gruppe: Pflanzengruppe?
    var licht: Lichtbedarf?
    var bluehtIm: Int?
    var farbe: Bluetenfarbe?
    var nurEigene = false

    var aktiv: Bool { self != Bibliotheksfilter() }

    /// Wer nach einer Eigenschaft filtert, sieht nur Pflanzen, bei denen sie bekannt ist.
    func passt(_ s: Steckbrief, in bibliothek: Bibliothek) -> Bool {
        (gruppe == nil || s.gruppe == gruppe) && (licht == nil || s.licht == licht)
            && (bluehtIm.map { s.bluete?.enthaelt($0) == true } ?? true)
            && (farbe.map { s.bluetenfarben?.contains($0) == true } ?? true)
            && (!nurEigene || bibliothek.herkunft(s.id) != .mitgeliefert)
    }
}

struct BibliothekListe: View {
    @Query private var eigene: [EigenerSteckbrief]
    let suchtext: String
    @Binding var filter: Bibliotheksfilter

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let treffer = bibliothek.alle.filter { $0.passt(zu: suchtext) && filter.passt($0, in: bibliothek) }
        List {
            if filter.aktiv {
                Section {
                    Button("Filter zurücksetzen") { filter = Bibliotheksfilter() }.accessibilityIdentifier("filter-zuruecksetzen")
                } footer: {
                    Text("\(treffer.count) von \(bibliothek.alle.count) Pflanzen. Pflanzen ohne bekannte Angabe sind nicht dabei.")
                }
            }
            ForEach(Pflanzengruppe.allCases) { gruppe in
                let liste = treffer.filter { $0.gruppe == gruppe }
                if !liste.isEmpty {
                    Section(gruppe.bezeichnung) {
                        ForEach(liste) { s in
                            NavigationLink(value: Ziel.steckbrief(s.id)) { SteckbriefZeile(steckbrief: s, herkunft: bibliothek.herkunft(s.id)) }
                                .accessibilityIdentifier("steckbrief-\(s.name)")
                        }
                    }
                }
            }
        }
        .overlay {
            if treffer.isEmpty {
                ContentUnavailableView("Nichts gefunden", systemImage: "magnifyingglass",
                                       description: Text("Über „Hinzufügen“ kannst du einen eigenen Steckbrief anlegen und die Pflanze dort im Internet nachschlagen."))
            }
        }
    }
}

struct SteckbriefZeile: View {
    let steckbrief: Steckbrief
    let herkunft: Bibliothek.Herkunft

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(steckbrief.name)
                if !steckbrief.botanisch.isEmpty { Text(steckbrief.botanisch).font(.subheadline).italic().foregroundStyle(.secondary) }
            }
            Spacer()
            if Giftliste.eintrag(fuer: steckbrief.botanisch) != nil {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.secondary).accessibilityLabel("giftig laut amtlicher Liste")
            }
            if herkunft != .mitgeliefert {
                Image(systemName: "person.crop.circle").foregroundStyle(.secondary)
                    .accessibilityLabel(herkunft == .eigen ? "eigener Steckbrief" : "von dir geändert")
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct FilterMenue: View {
    @Binding var filter: Bibliotheksfilter

    var body: some View {
        Menu {
            Picker("Gruppe", selection: $filter.gruppe) {
                Text("Alle Gruppen").tag(Pflanzengruppe?.none)
                ForEach(Pflanzengruppe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Picker("Standort", selection: $filter.licht) {
                Text("Jeder Standort").tag(Lichtbedarf?.none)
                ForEach(Lichtbedarf.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Picker("Blüht im", selection: $filter.bluehtIm) {
                Text("Jeder Monat").tag(Int?.none)
                ForEach(1...12, id: \.self) { Text(Monatsspanne.namen[$0 - 1]).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Picker("Blütenfarbe", selection: $filter.farbe) {
                Text("Jede Farbe").tag(Bluetenfarbe?.none)
                ForEach(Bluetenfarbe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Toggle("Nur eigene", isOn: $filter.nurEigene)
        } label: {
            Label("Filter", systemImage: filter.aktiv ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityIdentifier("filter")
    }
}

/// Ein Steckbrief für eine Pflanze oder einen Wunsch auswählen; `""` = die App sucht nach dem Namen.
struct SteckbriefWahl: View {
    @Binding var auswahl: String
    let name: String
    @Query private var eigene: [EigenerSteckbrief]

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        NavigationLink {
            SteckbriefAuswahl(auswahl: $auswahl, name: name, bibliothek: bibliothek)
        } label: {
            LabeledContent("Steckbrief", value: bibliothek[auswahl]?.name ?? bibliothek.finde(name).map { "\($0.name) (automatisch)" } ?? "keiner")
        }
        .accessibilityIdentifier("steckbrief-waehlen")
    }
}

private struct SteckbriefAuswahl: View {
    @Binding var auswahl: String
    let name: String
    let bibliothek: Bibliothek
    @Environment(\.dismiss) private var schliessen
    @State private var suchtext = ""

    var body: some View {
        List {
            Section {
                zeile("", "Automatisch", bibliothek.finde(name).map { "Passt zum Namen: \($0.name)" } ?? "Kein Steckbrief passt zum Namen.")
            }
            Section("Bibliothek") {
                ForEach(bibliothek.alle.filter { $0.passt(zu: suchtext) }) { zeile($0.id, $0.name, $0.botanisch) }
            }
        }
        .searchable(text: $suchtext, prompt: "Name")
        .navigationTitle("Steckbrief wählen")
    }

    private func zeile(_ id: String, _ titel: String, _ untertitel: String) -> some View {
        Button {
            auswahl = id
            schliessen()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titel).foregroundStyle(.primary)
                    if !untertitel.isEmpty { Text(untertitel).font(.subheadline).foregroundStyle(.secondary) }
                }
                Spacer()
                if auswahl == id { Image(systemName: "checkmark") }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(auswahl == id ? .isSelected : [])
    }
}
