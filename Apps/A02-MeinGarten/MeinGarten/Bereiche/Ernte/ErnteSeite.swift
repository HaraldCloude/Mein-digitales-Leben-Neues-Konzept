// Mein Garten – eine Ernte im Detail und der Abschnitt „Ernten“ bei der Pflanze, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct ErnteSeite: View {
    @Query private var treffer: [Ernte]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Ernte> { $0.kennung == kennung })
    }

    var body: some View {
        if let ernte = treffer.first {
            ErnteInhalt(ernte: ernte)
        } else {
            LifeEmptyState("Diese Ernte gibt es nicht mehr", symbol: "basket")
        }
    }
}

private struct ErnteInhalt: View {
    let ernte: Ernte
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var verwendet = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let einheit = ernte.mengeneinheit
        List {
            Section("Angaben") {
                LabeledContent("Menge", value: ernte.mengeText)
                LabeledContent("Datum", value: ernte.datum.formatted(date: .long, time: .omitted))
                if !ernte.anzeigesorte.isEmpty { LabeledContent("Sorte", value: ernte.anzeigesorte) }
                if !ernte.anzeigebeet.isEmpty { LabeledContent("Beet", value: ernte.anzeigebeet) }
                if let qualitaet = ernte.erntequalitaet { LabeledContent("Qualität", value: qualitaet.bezeichnung) }
                if ernte.verlust > 0 {
                    LabeledContent("Verlust", value: einheit.text(ernte.verlust) + (ernte.verlustgrund.isEmpty ? "" : ", \(ernte.verlustgrund)"))
                }
                if let pflanze = ernte.pflanze {
                    NavigationLink(value: Ziel.pflanze(pflanze.kennung)) { LabeledContent("Pflanze", value: pflanze.name) }
                        .accessibilityIdentifier("zur-pflanze")
                }
            }
            Section("Verwendung") {
                LabeledContent("Noch übrig", value: einheit.text(ernte.rest))
                if ernte.rest > 0 {
                    Button { verwendet = true } label: { Label("Verwendung eintragen", systemImage: "fork.knife") }
                        .accessibilityIdentifier("verwenden")
                }
                ForEach(ernte.verlauf) { v in
                    EintragZeile(titel: v.verwendungsart.bezeichnung, datum: v.datum, notiz: v.notiz, wert: einheit.text(v.menge))
                }
                if let letzte = ernte.verlauf.first {
                    Button("Letzten Eintrag zurücknehmen") { versuche { try $0.zuruecknehmen(letzte) } }
                        .accessibilityIdentifier("verwendung-zuruecknehmen")
                }
            }
            FotoAbschnitt(bilder: ernte.bilder) { try GartenDienst(kontext: kontext).fotosHinzufuegen($0, zu: ernte) }
            if !ernte.notiz.isEmpty { Section("Notiz") { Text(ernte.notiz) } }
            Section {
                Button("Ernte löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("ernte-loeschen")
            }
        }
        .navigationTitle(ernte.anzeigename)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(isPresented: $verwendet) { VerwendungFormular(ernte: ernte) }
        .sheet(isPresented: $bearbeitet) { ErnteFormular(entwurf: ErnteEntwurf(ernte), ernte: ernte) }
        .confirmationDialog("Diese Ernte löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(ernte); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Verwendungen und Fotos werden mitgelöscht, und die Ernte fehlt dann im Jahresvergleich. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Links die Bezeichnung, rechts die Menge; bei sehr großer Schrift untereinander.
struct MengenZeile<Links: View, Rechts: View>: View {
    @ViewBuilder let links: Links
    @ViewBuilder let rechts: Rechts
    @Environment(\.dynamicTypeSize) private var schrift

    var body: some View {
        let gross = schrift.isAccessibilitySize
        let anordnung = gross ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
        anordnung {
            VStack(alignment: .leading, spacing: 2) { links }
            if !gross { Spacer() }
            VStack(alignment: gross ? .leading : .trailing, spacing: 2) { rechts }
                .monospacedDigit()
                .multilineTextAlignment(gross ? .leading : .trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Zeile in einem Verlauf: Was, wann, wie viel.
struct EintragZeile: View {
    let titel: String
    let datum: Date
    let notiz: String
    let wert: String

    var body: some View {
        MengenZeile {
            Text(titel)
            Text(datum.formatted(date: .abbreviated, time: .omitted) + (notiz.isEmpty ? "" : " · \(notiz)"))
                .font(.subheadline).foregroundStyle(.secondary)
        } rechts: {
            Text(wert)
        }
    }
}

struct ErntenAbschnitt: View {
    let pflanze: Pflanze
    @State private var neu = false
    @State private var alle = false

    var body: some View {
        let ernten = (pflanze.ernten ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) }
        Section("Ernten") {
            ForEach(Ernteuebersicht(ernten).pflanzen.first?.jahre ?? []) { LabeledContent("Summe \(String($0.jahr))", value: $0.summe.text) }
            ForEach(alle ? ernten : Array(ernten.prefix(5))) { ernte in
                NavigationLink(value: Ziel.ernte(ernte.kennung)) { ErnteZeile(ernte: ernte, mitName: false) }
                    .accessibilityIdentifier("ernte-\(ernte.anzeigename)")
            }
            if ernten.count > 5 && !alle { Button("Alle \(ernten.count) Ernten zeigen") { alle = true } }
            Button { neu = true } label: { Label("Ernte eintragen", systemImage: "basket") }
                .accessibilityIdentifier("ernte-bei-pflanze")
                .sheet(isPresented: $neu) { ErnteFormular(entwurf: ErnteEntwurf(pflanze)) }
        }
    }
}
