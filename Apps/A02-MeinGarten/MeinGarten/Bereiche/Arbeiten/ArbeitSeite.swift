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
    @Query private var eigene: [EigeneArbeitsvorlage]
    @State private var traegtEin = false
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
                if let minuten = arbeit.geplanteMinuten { LabeledContent("Geschätzte Dauer", value: dauerText(minuten)) }
            }
            Section {
                if !arbeit.abgeschlossen {
                    Button { if arbeit.gemesseneZeit { traegtEin = true } else { versuche { try $0.abhaken(arbeit) } } } label: { Label("Abhaken", systemImage: "checkmark.circle") }
                        .accessibilityIdentifier("arbeit-abhaken")
                    Button { traegtEin = true } label: { Label("Mit Dauer oder Notiz abhaken", systemImage: "square.and.pencil") }
                        .accessibilityIdentifier("arbeit-ausfuehrung")
                        .sheet(isPresented: $traegtEin) { AusfuehrungFormular(arbeit: arbeit) }
                }
                if let letzte = verlauf.first {
                    Button { versuche { try $0.rueckgaengig(letzte) } } label: {
                        Label("Letztes Abhaken rückgängig machen", systemImage: "arrow.uturn.backward")
                    }
                    .accessibilityIdentifier("letztes-rueckgaengig")
                }
            }
            if !arbeit.abgeschlossen {
                ZeitAbschnitt(arbeit: arbeit)
                if !arbeit.anleitung.isEmpty {
                    Section("Schritte") { ForEach(Array(zeilen(arbeit.anleitung).enumerated()), id: \.offset) { Text("\($0.offset + 1). \($0.element)") } }
                }
                if let vorlage = eigene.finde(arbeit.vorlage) { VorlagenHinweise(vorlage: vorlage, tag: arbeit.faelligAm, garten: arbeit.imGarten) }
            }
            if arbeit.arbeitsArt == .giessen, !arbeit.abgeschlossen { WetterHinweis(mitFrost: false, garten: arbeit.imGarten) }
            if !verlauf.isEmpty {
                Section("Zuletzt erledigt") {
                    ForEach(verlauf.prefix(10)) { e in
                        NavigationLink(value: Ziel.erledigung(e.kennung)) {
                            LabeledContent(e.erledigtAm.formatted(date: .long, time: .omitted), value: [e.teilweise ? "teilweise" : nil, e.minuten.map(dauerText)].compactMap(\.self).joined(separator: " · "))
                        }
                    }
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
                    ArbeitszeitAbschnitt(verlauf: verlauf)
                    ForEach(tage.keys.sorted(by: >), id: \.self) { tag in
                        Section(tag.formatted(date: .long, time: .omitted)) {
                            ForEach(tage[tag] ?? []) { eintrag in
                                NavigationLink(value: Ziel.erledigung(eintrag.kennung)) { zeile(eintrag) }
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
            let zusatz = [eintrag.wofuer, eintrag.teilweise ? "teilweise" : nil, eintrag.minuten.map(dauerText)].compactMap(\.self).joined(separator: " · ")
            if !zusatz.isEmpty { Text(zusatz).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("verlauf-\(eintrag.titel)")
    }
}
