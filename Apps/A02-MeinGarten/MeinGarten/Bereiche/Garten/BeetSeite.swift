// Mein Garten – ein Beet mit seinen Pflanzen.

import LifeDesign
import SwiftData
import SwiftUI

struct BeetSeite: View {
    @Query private var treffer: [Beet]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Beet> { $0.kennung == kennung })
    }

    var body: some View {
        if let beet = treffer.first {
            BeetInhalt(beet: beet)
        } else {
            LifeEmptyState("Dieses Beet gibt es nicht mehr", symbol: "square.split.2x2")
        }
    }
}

private struct BeetInhalt: View {
    let beet: Beet
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var neuePflanze = false
    @State private var vorlageGesichert = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    private var pflanzen: [Pflanze] {
        (beet.pflanzen ?? []).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            if beet.ruht {
                Section { LifeNotice(.info, "Dieses Beet liegt im Archiv. Seine Arbeiten ruhen.") }
            }
            Section("Angaben") {
                if !beet.beetTypen.isEmpty {
                    LabeledContent("Typen", value: beet.beetTypen.map(\.bezeichnung).joined(separator: ", "))
                }
                if let garten = beet.garten {
                    LabeledContent("Garten", value: [garten.name, beet.bereich?.name].compactMap(\.self).joined(separator: ", "))
                }
                if !beet.ziel.isEmpty { LabeledContent("Nutzung", value: beet.ziel) }
                if let groesse = beet.groesse { LabeledContent("Größe", value: "\(Zahleneingabe.text(groesse)) m²") }
                if let hoehe = beet.hoehe { LabeledContent("Höhe", value: "\(Zahleneingabe.text(hoehe)) cm") }
                if !beet.zugang.isEmpty { LabeledContent("Zugang", value: beet.zugang) }
                if let lage = beet.beetLage { LabeledContent("Lage", value: lage.bezeichnung) }
                if !beet.notiz.isEmpty { Text(beet.notiz) }
            }
            Section("Pflanzen") {
                ForEach(pflanzen) { pflanze in
                    NavigationLink(value: Ziel.pflanze(pflanze.kennung)) { PflanzenZeile(pflanze: pflanze, mitBeet: false) }
                        .accessibilityIdentifier("pflanze-\(pflanze.name)")
                }
                Button { neuePflanze = true } label: { Label("Pflanze hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("pflanze-in-beet")
            }
            BeetPlanAbschnitt(beet: beet)
            BeetAnbauAbschnitt(beet: beet)
            BeetWasserAbschnitt(beet: beet)
            ArbeitenAbschnitt(arbeiten: beet.arbeiten ?? [], zuordnung: .beet(beet.kennung))
            Section {
                Button(vorlageGesichert ? "Als Vorlage gesichert" : "Als Vorlage sichern") {
                    versuche { try $0.alsVorlage(beet); vorlageGesichert = true }
                }
                .disabled(vorlageGesichert)
                .accessibilityIdentifier("beet-als-vorlage")
                Button(beet.archiviertAm == nil ? "Archivieren" : "Aus dem Archiv holen") {
                    versuche { try $0.archivieren(beet, beet.archiviertAm == nil) }
                }
                .accessibilityIdentifier("beet-archivieren")
                Button("Beet löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("beet-loeschen")
            }
        }
        .navigationTitle(beet.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(isPresented: $bearbeitet) { BeetFormular(beet: beet) }
        .sheet(isPresented: $neuePflanze) { PflanzeFormular(pflanze: nil, beet: beet.kennung) }
        .confirmationDialog("„\(beet.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                versuche { try $0.loeschen(beet); schliessen() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Pflanzen, Arbeiten, Ernten, Gießmengen und Messwerte bleiben erhalten, der Pflanzplan wird gelöscht. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}
