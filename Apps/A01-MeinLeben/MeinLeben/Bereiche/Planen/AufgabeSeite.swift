// Mein Leben – eine Aufgabe im Detail: Angaben, Schritte, abhaken, verschieben (Etappe ML2).

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct AufgabeSeite: View {
    let jetzt: Date
    @Query private var treffer: [Aufgabe]

    init(kennung: UUID, jetzt: Date) {
        self.jetzt = jetzt
        _treffer = Query(filter: #Predicate<Aufgabe> { $0.kennung == kennung })
    }

    var body: some View {
        if let aufgabe = treffer.first {
            AufgabeInhalt(aufgabe: aufgabe, jetzt: jetzt)
        } else {
            LifeEmptyState("Diese Aufgabe gibt es nicht mehr", symbol: "checklist")
        }
    }
}

private struct AufgabeInhalt: View {
    let aufgabe: Aufgabe
    let jetzt: Date
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var fragtLoeschen = false
    @State private var vorlageGesichert = false
    @State private var fehler = false

    private var erledigt: Bool { aufgabe.erledigtAm != nil }

    var body: some View {
        let verlauf = aufgabe.verlauf
        List {
            Section("Angaben") {
                LabeledContent("Fällig", value: erledigt ? "erledigt" : aufgabe.faelligAm.map { terminText($0, jetzt: jetzt) } ?? "ohne Termin")
                if !erledigt {
                    Picker("Status", selection: Binding(get: { aufgabe.stand }, set: { neu in versuche { try $0.setze(neu, bei: aufgabe) } })) {
                        ForEach(Aufgabenstatus.allCases) { Text($0.bezeichnung).tag($0) }
                    }
                    .accessibilityIdentifier("wahl-status")
                }
                LabeledContent("Priorität", value: aufgabe.stufe.bezeichnung)
                LabeledContent("Kategorie", value: aufgabe.art.bezeichnung)
                LabeledContent("Geschätzte Dauer", value: "\(aufgabe.dauer) Minuten")
                LabeledContent("Wiederholung", value: aufgabe.rhythmus.text + (aufgabe.abErledigung ? " nach dem Abhaken" : ""))
            }
            if !aufgabe.notiz.isEmpty { Section("Notiz") { Text(aufgabe.notiz) } }
            if !aufgabe.checkliste.isEmpty {
                Section("Schritte") {
                    ForEach(aufgabe.checkliste) { punkt in
                        Button { versuche { try $0.schalte(punkt, bei: aufgabe) } } label: {
                            Label { Text(punkt.titel).foregroundStyle(Color.primary) } icon: {
                                Image(systemName: punkt.erledigt ? "checkmark.circle.fill" : "circle")
                            }
                        }
                        .disabled(erledigt)
                        .accessibilityValue(punkt.erledigt ? "erledigt" : "offen")
                        .accessibilityIdentifier("schritt-\(punkt.titel)")
                    }
                }
            }
            Section {
                if !erledigt {
                    Button { versuche { try $0.abhaken(aufgabe) } } label: { Label("Abhaken", systemImage: "checkmark.circle") }
                        .accessibilityIdentifier("aufgabe-abhaken")
                    Button { versuche { try $0.aufMorgen(aufgabe) } } label: { Label("Auf morgen verschieben", systemImage: "arrow.turn.down.right") }
                        .accessibilityIdentifier("auf-morgen")
                    if aufgabe.rhythmus != .einmalig {
                        Button { versuche { try $0.abhaken(aufgabe, uebersprungen: true) } } label: {
                            Label("Diesen Termin überspringen", systemImage: "forward.end")
                        }
                        .accessibilityIdentifier("ueberspringen")
                    }
                }
                if let letzter = verlauf.first {
                    Button { versuche { try $0.rueckgaengig(letzter) } } label: {
                        Label(erledigt ? "Wieder öffnen" : "Letztes Abhaken rückgängig machen", systemImage: "arrow.uturn.backward")
                    }
                    .accessibilityIdentifier("letztes-rueckgaengig")
                }
                Button { versuche { try $0.alsVorlage(aufgabe); vorlageGesichert = true } } label: {
                    Label(vorlageGesichert ? "Als Vorlage gesichert" : "Als Vorlage sichern", systemImage: "doc.on.doc")
                }
                .disabled(vorlageGesichert)
                .accessibilityIdentifier("als-vorlage")
            }
            if !verlauf.isEmpty {
                Section("Verlauf") {
                    ForEach(verlauf.prefix(10)) {
                        Text($0.erledigtAm.formatted(date: .long, time: .omitted) + ($0.uebersprungen ? ", übersprungen" : ""))
                    }
                }
            }
            Section {
                Button("Aufgabe löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("aufgabe-loeschen")
            }
        }
        .navigationTitle(aufgabe.titel)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }
                    .disabled(erledigt)
                    .accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(isPresented: $bearbeitet) { AufgabeFormular(aufgabe: aufgabe, faelligAm: nil) }
        .confirmationDialog("„\(aufgabe.titel)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(aufgabe); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Was du schon erledigt hast, bleibt im Verlauf. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (AufgabenDienst) throws -> Void) {
        do { try arbeit(AufgabenDienst(kontext: kontext)) } catch { fehler = true }
    }
}
