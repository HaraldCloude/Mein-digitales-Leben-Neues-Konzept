// Mein Garten – ein Artikel aus dem Gartenbestand im Detail, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct LagerSeite: View {
    @Query private var treffer: [Lagerartikel]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Lagerartikel> { $0.kennung == kennung })
    }

    var body: some View {
        if let artikel = treffer.first {
            LagerInhalt(artikel: artikel)
        } else {
            LifeEmptyState("Diesen Artikel gibt es nicht mehr", symbol: "shippingbox")
        }
    }
}

private struct LagerInhalt: View {
    private enum Blatt: String, Identifiable {
        case bearbeiten, zugang, verbrauch, inventur, keimtest, verleihen
        var id: String { rawValue }
    }

    let artikel: Lagerartikel
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var blatt: Blatt?
    @State private var alle = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let hinweise = artikel.hinweise(am: Date())
        List {
            if !hinweise.isEmpty { Section { LifeNotice(.warnung, hinweise.joined(separator: " · ")) } }
            if artikel.lagergruppe == .pflanzenschutz {
                Section { LifeNotice(.info, "Für Anwendung, Lagerung und Entsorgung gilt das Etikett. Die App gibt dazu keine Empfehlung.") }
            }
            Section("Angaben") {
                LabeledContent("Gruppe", value: artikel.lagergruppe.bezeichnung)
                if !artikel.charge.isEmpty { LabeledContent("Charge oder Jahrgang", value: artikel.charge) }
                LabeledContent("Lagerort", value: artikel.lagerort.isEmpty ? "nicht angegeben" : artikel.lagerort)
                if let datum = artikel.haltbarBis { LabeledContent("Haltbar bis", value: datum.formatted(date: .long, time: .omitted)) }
                if let mindest = artikel.mindestbestand { LabeledContent("Mindestbestand", value: artikel.mengeneinheit.text(mindest)) }
            }
            bestand
            if artikel.lagergruppe == .saatgut || !artikel.tests.isEmpty { keimtests }
            if artikel.lagergruppe == .werkzeug || !artikel.verleihungen.isEmpty { ausleihen }
            if !artikel.notiz.isEmpty { Section("Notiz") { Text(artikel.notiz) } }
            Section {
                Button("Artikel löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("artikel-loeschen")
            }
        }
        .navigationTitle(artikel.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: LagerFormular(entwurf: LagerEntwurf(artikel), artikel: artikel)
            case .zugang: BuchungFormular(artikel: artikel, entwurf: BuchungEntwurf(.zugang))
            case .verbrauch: BuchungFormular(artikel: artikel, entwurf: BuchungEntwurf(.verbrauch))
            case .inventur: BuchungFormular(artikel: artikel, entwurf: BuchungEntwurf(.inventur))
            case .keimtest: KeimtestFormular(artikel: artikel)
            case .verleihen: AusleiheFormular(artikel: artikel)
            }
        }
        .confirmationDialog("„\(artikel.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(artikel); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der ganze Verlauf wird mitgelöscht. Das lässt sich nicht rückgängig machen. Ist er nur aufgebraucht, trage stattdessen den Verbrauch ein.")
        }
        .fehlerHinweis($fehler)
    }

    private var bestand: some View {
        Section("Bestand") {
            let verlauf = artikel.verlauf
            LabeledContent("Vorhanden", value: artikel.mengeText)
            Button { blatt = .zugang } label: { Label("Zugang eintragen", systemImage: "plus.circle") }.accessibilityIdentifier("lager-zugang")
            Button { blatt = .verbrauch } label: { Label("Verbrauch eintragen", systemImage: "minus.circle") }
                .disabled(artikel.menge <= 0)
                .accessibilityIdentifier("lager-verbrauch")
            Button { blatt = .inventur } label: { Label("Inventur: nachgezählt", systemImage: "checklist") }.accessibilityIdentifier("lager-inventur")
            if !verlauf.isEmpty {
                ForEach(alle ? verlauf : Array(verlauf.prefix(5))) { b in
                    EintragZeile(titel: b.buchung.bezeichnung, datum: b.datum, notiz: b.notiz,
                                 wert: b.menge == 0 ? "stimmt" : (b.menge > 0 ? "+" : "−") + artikel.mengeneinheit.text(abs(b.menge)))
                }
                if verlauf.count > 5 && !alle { Button("Alle \(verlauf.count) Einträge zeigen") { alle = true } }
                LabeledContent("Anfangsbestand", value: artikel.mengeneinheit.text(artikel.anfangsbestand)).foregroundStyle(.secondary)
                Button("Letzten Eintrag zurücknehmen") { versuche { try $0.zuruecknehmen(verlauf[0]) } }
                    .accessibilityIdentifier("buchung-zuruecknehmen")
            }
        }
    }

    private var keimtests: some View {
        Section {
            ForEach(artikel.tests) { test in
                EintragZeile(titel: "\(test.gekeimt) von \(test.geprueft) gekeimt", datum: test.datum, notiz: test.notiz, wert: "\(test.prozent) %")
            }
            Button { blatt = .keimtest } label: { Label("Keimtest eintragen", systemImage: "leaf") }.accessibilityIdentifier("keimtest")
            if let letzter = artikel.tests.first {
                Button("Letzten Keimtest löschen", role: .destructive) { versuche { try $0.loeschen(letzter) } }
            }
        } header: {
            Text("Keimtests")
        } footer: {
            if !artikel.tests.isEmpty { Text("Ein Keimtest zeigt nur, wie diese Probe gekeimt ist. Im Beet kann es anders ausfallen.") }
        }
    }

    private var ausleihen: some View {
        Section("Ausleihe") {
            if let offen = artikel.offeneAusleihe {
                LabeledContent("Verliehen an", value: "\(offen.an), seit \(offen.seit.formatted(date: .abbreviated, time: .omitted))")
                Button { versuche { try $0.zurueckgeben(offen) } } label: { Label("Ist zurück", systemImage: "arrow.uturn.backward") }
                    .accessibilityIdentifier("ist-zurueck")
            } else {
                Button { blatt = .verleihen } label: { Label("Verleihen", systemImage: "person.badge.plus") }.accessibilityIdentifier("verleihen")
            }
            ForEach(artikel.verleihungen.filter { $0.zurueckAm != nil }) { a in
                EintragZeile(titel: a.an, datum: a.seit, notiz: a.notiz, wert: "zurück \((a.zurueckAm ?? a.seit).formatted(date: .abbreviated, time: .omitted))")
            }
        }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}
