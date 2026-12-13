// Mein Wetter – Bereich „Orte“ (NAVIGATION.md 3.3).
// Liste der gespeicherten Orte: hinzufügen (Suche), entfernen, Reihenfolge ändern, Wohnort festlegen.

import LifeConnect
import SwiftData
import SwiftUI

struct OrteAnsicht: View {
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Ort.reihenfolge) private var orte: [Ort]
    @State private var suchtOrt = false

    private var dienst: OrteDienst { OrteDienst(kontext: kontext) }

    var body: some View {
        NavigationStack {
            Group {
                if orte.isEmpty {
                    ContentUnavailableView {
                        Label("Noch kein Ort", systemImage: "mappin.slash")
                    } description: {
                        Text("Der erste Ort, den du hinzufügst, wird dein Wohnort.")
                    } actions: {
                        Button("Ort hinzufügen") { suchtOrt = true }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("ort-hinzufuegen-leer")
                    }
                } else {
                    liste
                }
            }
            .navigationTitle("Orte")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { suchtOrt = true } label: { Label("Ort hinzufügen", systemImage: "plus") }
                        .accessibilityIdentifier("ort-hinzufuegen")
                }
                #if os(iOS)
                if !orte.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                }
                #endif
            }
            .sheet(isPresented: $suchtOrt) {
                OrtSucheAnsicht(ortssuche: dienste.ortssuche) { treffer in
                    dienst.hinzufuegen(treffer)
                    // Beim ersten Ort einmal nach der Erlaubnis für Warnungs-Mitteilungen fragen.
                    Task { _ = await dienste.mitteilungen.erlaubnisAnfragen() }
                    suchtOrt = false
                }
            }
        }
    }

    private var liste: some View {
        List {
            Section {
                ForEach(orte) { ort in
                    OrtZeile(ort: ort)
                        .swipeActions(edge: .leading) {
                            if !ort.istWohnort {
                                Button { dienst.alsWohnort(ort) } label: { Label("Als Wohnort", systemImage: "house") }
                                    .tint(.blue)
                            }
                        }
                        .contextMenu {
                            if !ort.istWohnort {
                                Button { dienst.alsWohnort(ort) } label: { Label("Als Wohnort festlegen", systemImage: "house") }
                            }
                            Button(role: .destructive) { dienst.entfernen(ort) } label: { Label("Entfernen", systemImage: "trash") }
                        }
                }
                .onDelete { positionen in
                    positionen.map { orte[$0] }.forEach(dienst.entfernen)
                }
                .onMove { quellen, ziel in dienst.verschieben(von: quellen, nach: ziel) }
            } footer: {
                Text("Zum Entfernen nach links wischen, zum Festlegen als Wohnort nach rechts. Im Bereich „Wetter“ kommt der Wohnort zuerst, danach die Orte in dieser Reihenfolge.")
            }
        }
    }
}

private struct OrtZeile: View {
    let ort: Ort

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(ort.name)
                if let zusatz = ort.zusatz {
                    Text(zusatz).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if ort.istWohnort {
                Label("Wohnort", systemImage: "house.fill")
                    .labelStyle(.titleAndIcon)
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ort-\(ort.name)")
    }
}

/// Suche nach einem Ort per Name.
struct OrtSucheAnsicht: View {
    let ortssuche: any Ortssuche
    let gewaehlt: (Ortstreffer) -> Void
    @Environment(\.dismiss) private var schliessen
    @State private var suchtext = ""
    @State private var treffer: [Ortstreffer] = []
    @State private var fehler = false

    var body: some View {
        NavigationStack {
            List(treffer) { eintrag in
                Button { gewaehlt(eintrag) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(eintrag.name).foregroundStyle(.primary)
                        if let zusatz = eintrag.zusatz {
                            Text(zusatz).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityIdentifier("treffer-\(eintrag.name)")
            }
            .overlay {
                if fehler {
                    ContentUnavailableView("Suche nicht möglich", systemImage: "wifi.exclamationmark",
                                           description: Text("Für die Ortssuche wird eine Internetverbindung gebraucht."))
                } else if treffer.isEmpty && suchtext.count >= 2 {
                    ContentUnavailableView.search(text: suchtext)
                } else if treffer.isEmpty {
                    ContentUnavailableView("Ort suchen", systemImage: "magnifyingglass",
                                           description: Text("Gib den Namen einer Stadt oder Gemeinde ein."))
                }
            }
            .searchable(text: $suchtext, placement: .automatic, prompt: "Stadt oder Gemeinde")
            .task(id: suchtext) {
                // Kurz warten, bis die Eingabe ruht, dann suchen.
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
                do {
                    treffer = try await ortssuche.suche(suchtext)
                    fehler = false
                } catch is CancellationError {
                } catch {
                    treffer = []
                    fehler = suchtext.count >= 2
                }
            }
            .navigationTitle("Ort hinzufügen")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() } }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 420)
        #endif
    }
}
