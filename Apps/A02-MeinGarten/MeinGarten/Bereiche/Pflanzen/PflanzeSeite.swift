// Mein Garten – eine Pflanze im Detail.

import LifeDesign
import SwiftData
import SwiftUI

struct PflanzeSeite: View {
    @Query private var treffer: [Pflanze]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Pflanze> { $0.kennung == kennung })
    }

    var body: some View {
        if let pflanze = treffer.first {
            PflanzeInhalt(pflanze: pflanze)
        } else {
            LifeEmptyState("Diese Pflanze gibt es nicht mehr", symbol: "leaf")
        }
    }
}

private struct PflanzeInhalt: View {
    let pflanze: Pflanze
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @State private var bearbeitet = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        List {
            Section("Angaben") {
                if !pflanze.sorte.isEmpty { LabeledContent("Sorte", value: pflanze.sorte) }
                LabeledContent("Beet", value: pflanze.beet?.name ?? "ohne Beet")
                if let garten = pflanze.beet?.garten { LabeledContent("Garten", value: garten.name) }
                if let datum = pflanze.gepflanztAm {
                    LabeledContent("Gepflanzt am", value: datum.formatted(date: .long, time: .omitted))
                }
                LabeledContent("Status", value: pflanze.pflanzenStatus.bezeichnung)
                LabeledContent("Frostempfindlich", value: pflanze.frostempfindlich ? "Ja" : "Nein")
                if let steckbrief = pflanze.steckbrief(in: Bibliothek(eigene: eigene)) {
                    NavigationLink(value: Ziel.steckbrief(steckbrief.id)) { LabeledContent("Steckbrief", value: steckbrief.name) }
                        .accessibilityIdentifier("zum-steckbrief")
                }
            }
            BestandAbschnitt(pflanze: pflanze)
            BluetenAbschnitt(pflanze: pflanze)
            ErntenAbschnitt(pflanze: pflanze)
            FotoAbschnitt(bilder: pflanze.bilder) { try GartenDienst(kontext: kontext).fotosHinzufuegen($0, zu: pflanze) }
            if !pflanze.notiz.isEmpty { Section("Notiz") { Text(pflanze.notiz) } }
            GesundheitUndTagebuch(pflanze: pflanze)
            ArbeitenAbschnitt(arbeiten: pflanze.arbeiten ?? [], zuordnung: .pflanze(pflanze.kennung))
            Section {
                Button("Pflanze löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("pflanze-loeschen")
            }
        }
        .navigationTitle(pflanze.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(isPresented: $bearbeitet) { PflanzeFormular(pflanze: pflanze, beet: nil) }
        .confirmationDialog("„\(pflanze.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                do {
                    try GartenDienst(kontext: kontext).loeschen(pflanze)
                    schliessen()
                } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Bestandsverlauf, Fotos und Blühbeobachtungen werden mitgelöscht, ihre Arbeiten und Ernten bleiben erhalten. Das Löschen lässt sich nicht rückgängig machen. Wächst sie nur nicht mehr, kannst du stattdessen den Status ändern.")
        }
        .fehlerHinweis($fehler)
    }
}

/// Gesundheitsfälle und Tagebucheinträge dieser Pflanze, Etappe MG12.
private struct GesundheitUndTagebuch: View {
    let pflanze: Pflanze
    private enum Blatt: String, Identifiable {
        case fall, eintrag
        var id: String { rawValue }
    }

    @Query(sort: \Gesundheitsfall.angelegtAm, order: .reverse) private var faelle: [Gesundheitsfall]
    @Query(filter: #Predicate<Tagebucheintrag> { $0.geloeschtAm == nil }, sort: \Tagebucheintrag.datum, order: .reverse) private var eintraege: [Tagebucheintrag]
    @State private var blatt: Blatt?

    var body: some View {
        let eigene = faelle.map { ($0, $0.werte) }.filter { $0.1.pflanze == pflanze.kennung }
        let notizen = eintraege.map { ($0, $0.werte) }.filter { $0.1.bezug == .pflanze(pflanze.kennung) }
        Section {
            ForEach(eigene, id: \.0.kennung) { f, w in
                NavigationLink(value: Ziel.fall(f.kennung)) {
                    LabeledContent(w.titel, value: w.offen ? "offen" : (w.ausgang?.bezeichnung ?? "abgeschlossen"))
                }
                .accessibilityIdentifier("fall-\(w.titel)")
            }
            Button { blatt = .fall } label: { Label("Gesundheitsfall anlegen", systemImage: "cross.case") }.accessibilityIdentifier("pflanze-fall")
            ForEach(notizen.prefix(3), id: \.0.kennung) { e, w in
                NavigationLink(value: Ziel.eintrag(e.kennung)) { LabeledContent(w.ueberschrift, value: w.datum.formatted(date: .abbreviated, time: .omitted)) }
            }
            Button { blatt = .eintrag } label: { Label("Tagebucheintrag schreiben", systemImage: "square.and.pencil") }.accessibilityIdentifier("pflanze-eintrag")
                // Nicht an der Section: dort schließt sich das Blatt sofort wieder.
                .sheet(item: $blatt) { b in
                    switch b {
                    case .fall: FallFormular(werte: Fallwerte(pflanze: pflanze.kennung, beet: pflanze.beet?.kennung), fall: nil)
                    case .eintrag: EintragFormular(werte: Eintragswerte(bezug: .pflanze(pflanze.kennung)), eintrag: nil)
                    }
                }
        } header: {
            Text("Gesundheit und Tagebuch")
        }
    }
}
