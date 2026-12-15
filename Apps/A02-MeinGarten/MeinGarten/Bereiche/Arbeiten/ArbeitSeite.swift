// Mein Garten – eine Gartenarbeit im Detail und der Verlauf aller Arbeiten, Etappe MG2.

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct ArbeitSeite: View {
    @Query private var treffer: [Gartenarbeit]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Gartenarbeit> { $0.kennung == kennung })
    }

    var body: some View {
        if let arbeit = treffer.first {
            ArbeitInhalt(arbeit: arbeit)
        } else {
            LifeEmptyState("Diese Arbeit gibt es nicht mehr", symbol: "checklist")
        }
    }
}

private struct ArbeitInhalt: View {
    let arbeit: Gartenarbeit
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let verlauf = arbeit.verlauf
        List {
            Section("Angaben") {
                LabeledContent("Art", value: arbeit.arbeitsArt.bezeichnung)
                LabeledContent("Für", value: arbeit.wofuer ?? "Alle Gärten")
                if let garten = arbeit.imGarten, arbeit.garten == nil { LabeledContent("Garten", value: garten.name) }
                LabeledContent("Fällig", value: arbeit.abgeschlossen ? "erledigt" : faelligText(arbeit.faelligAm, jetzt: Date()))
                LabeledContent("Wiederholung", value: arbeit.rhythmus.text)
                LabeledContent("Erinnerung", value: arbeit.erinnern ? "Ja" : "Nein")
            }
            Section {
                if !arbeit.abgeschlossen {
                    Button { versuche { try $0.abhaken(arbeit) } } label: { Label("Abhaken", systemImage: "checkmark.circle") }
                        .accessibilityIdentifier("arbeit-abhaken")
                }
                if let letzte = verlauf.first {
                    Button { versuche { try $0.rueckgaengig(letzte) } } label: {
                        Label("Letztes Abhaken rückgängig machen", systemImage: "arrow.uturn.backward")
                    }
                    .accessibilityIdentifier("letztes-rueckgaengig")
                }
            }
            if arbeit.arbeitsArt == .giessen, !arbeit.abgeschlossen { WetterHinweis(mitFrost: false, garten: arbeit.imGarten) }
            if !verlauf.isEmpty {
                Section("Zuletzt erledigt") {
                    ForEach(verlauf.prefix(10)) { Text($0.erledigtAm.formatted(date: .long, time: .omitted)) }
                }
            }
            Section {
                Button("Arbeit löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("arbeit-loeschen")
            }
        }
        .navigationTitle(arbeit.titel)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }
                    .disabled(arbeit.abgeschlossen)
                    .accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(isPresented: $bearbeitet) { ArbeitFormular(arbeit: arbeit, zuordnung: .ueberall) }
        .confirmationDialog("„\(arbeit.titel)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                versuche { try $0.loeschen(arbeit); schliessen() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Was du schon erledigt hast, bleibt im Verlauf. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Alles Erledigte, neueste Tage zuerst.
struct VerlaufSeite: View {
    @Query(sort: \Erledigung.erledigtAm, order: .reverse) private var verlauf: [Erledigung]

    var body: some View {
        let kalender = Calendar.current
        let tage = Dictionary(grouping: verlauf) { kalender.startOfDay(for: $0.erledigtAm) }
        Group {
            if verlauf.isEmpty {
                LifeEmptyState("Noch nichts erledigt", symbol: "clock.arrow.circlepath", text: "Abgehakte Arbeiten erscheinen hier.")
            } else {
                List {
                    ForEach(tage.keys.sorted(by: >), id: \.self) { tag in
                        Section(tag.formatted(date: .long, time: .omitted)) {
                            ForEach(tage[tag] ?? []) { eintrag in
                                if let arbeit = eintrag.arbeit {
                                    NavigationLink(value: Ziel.arbeit(arbeit.kennung)) { zeile(eintrag) }
                                } else {
                                    zeile(eintrag)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Verlauf")
    }

    private func zeile(_ eintrag: Erledigung) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(eintrag.titel)
            if let wofuer = eintrag.wofuer { Text(wofuer).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("verlauf-\(eintrag.titel)")
    }
}
