// Mein Garten – ein Garten mit Überblick, Bereichen und Beeten, Etappe MG4.

import LifeDesign
import SwiftData
import SwiftUI

struct GartenSeite: View {
    @Query private var treffer: [Garten]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Garten> { $0.kennung == kennung })
    }

    var body: some View {
        if let garten = treffer.first {
            GartenInhalt(garten: garten)
        } else {
            LifeEmptyState("Diesen Garten gibt es nicht mehr", symbol: "map")
        }
    }
}

private struct GartenInhalt: View {
    private enum Blatt: String, Identifiable {
        case bearbeiten, bereich, beet
        var id: String { rawValue }
    }

    let garten: Garten
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var blatt: Blatt?
    @State private var typ: BeetTyp?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let beete = garten.aktiveBeete
        let typen = BeetTyp.allCases.filter { typ in beete.contains { $0.beetTypen.contains(typ) } }
        let gewaehlt = typ.flatMap { typen.contains($0) ? $0 : nil }
        List {
            if garten.archiviert {
                Section { LifeNotice(.info, "Dieser Garten liegt im Archiv. Seine Arbeiten ruhen.") }
            }
            angaben
            Section("Gartenplan") {
                NavigationLink(value: Ziel.gartenplan(garten.kennung)) {
                    VStack(alignment: .leading, spacing: 8) {
                        PlanVorschau(garten: garten)
                        Text(garten.planGroesse == nil ? "Plan anlegen" : "Plan öffnen")
                    }
                }
                .accessibilityIdentifier("gartenplan-oeffnen")
            }
            Section("Bereiche") {
                ForEach(garten.obersteBereiche.alsBaum(), id: \.bereich.kennung) { eintrag in
                    NavigationLink(value: Ziel.bereich(eintrag.bereich.kennung)) {
                        BereichZeile(bereich: eintrag.bereich)
                            .padding(.leading, CGFloat(min(eintrag.tiefe, 4)) * 20)
                    }
                    .accessibilityIdentifier("bereich-\(eintrag.bereich.name)")
                }
                Button { blatt = .bereich } label: { Label("Bereich hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("bereich-anlegen")
            }
            Section("Beete") {
                if typen.count > 1 {
                    Picker("Anzeigen", selection: $typ) {
                        Text("Alle Beete").tag(BeetTyp?.none)
                        ForEach(typen) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("beet-filter")
                }
                ForEach(beete.filter { gewaehlt == nil || $0.beetTypen.contains(gewaehlt!) }) { BeetLink(beet: $0) }
                Button { blatt = .beet } label: { Label("Beet hinzufügen", systemImage: "plus") }
                    .accessibilityIdentifier("beet-anlegen")
            }
            FlaechenAbschnitt(flaechen: Flaechen(garten))
            ArbeitenAbschnitt(arbeiten: garten.arbeiten ?? [], zuordnung: .garten(garten.kennung))
            Section {
                Button("Duplizieren") { versuche { try $0.duplizieren(garten) } }
                    .accessibilityIdentifier("garten-duplizieren")
                Button(garten.archiviert ? "Aus dem Archiv holen" : "Archivieren") {
                    versuche { try $0.archivieren(garten, !garten.archiviert) }
                }
                .accessibilityIdentifier("garten-archivieren")
                Button("Garten löschen", role: .destructive) { fragtLoeschen = true }
                    .accessibilityIdentifier("garten-loeschen")
            } footer: {
                Text("Duplizieren kopiert Bereiche, Beete und den Gartenplan ohne Pflanzen und Arbeiten. Im Archiv bleibt alles erhalten, die Arbeiten ruhen so lange.")
            }
        }
        .navigationTitle(garten.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten")
            }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: GartenFormular(garten: garten)
            case .bereich: BereichFormular(bereich: nil, garten: garten)
            case .beet: BeetFormular(beet: nil, garten: garten.kennung)
            }
        }
        .confirmationDialog("„\(garten.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(garten); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text(loeschFolgen)
        }
        .fehlerHinweis($fehler)
    }

    /// Auch Beete im Archiv werden mitgelöscht und deshalb mitgezählt.
    private var loeschFolgen: String {
        let beete = anzahl(garten.beete?.count ?? 0, "Beet", "Beete")
        let bereiche = anzahl(garten.bereiche?.count ?? 0, "Bereich", "Bereiche")
        return "Mit dem Garten gelöscht: \(bereiche), \(beete) und der Gartenplan. Pflanzen und Arbeiten bleiben ohne Zuordnung erhalten. Das Löschen lässt sich nicht rückgängig machen. Willst du den Garten nur ausblenden, nimm „Archivieren“."
    }

    @ViewBuilder
    private var angaben: some View {
        if !garten.beschreibung.isEmpty || garten.lichtLage != nil || garten.himmelsrichtung != nil || garten.wetterort != nil
            || !(garten.adresse + garten.mikroklima + garten.zugang + garten.notiz).isEmpty {
            Section("Angaben") {
                if !garten.gartenArten.isEmpty {
                    LabeledContent("Art", value: garten.gartenArten.map(\.bezeichnung).joined(separator: ", "))
                }
                if !garten.adresse.isEmpty { LabeledContent("Adresse", value: garten.adresse) }
                if let licht = garten.lichtLage { LabeledContent("Licht", value: licht.bezeichnung) }
                if let richtung = garten.himmelsrichtung { LabeledContent("Ausrichtung", value: richtung.bezeichnung) }
                if let ort = garten.wetterort { LabeledContent("Wetterort", value: ort) }
                if !garten.mikroklima.isEmpty { LabeledContent("Wind und Mikroklima", value: garten.mikroklima) }
                if !garten.zugang.isEmpty { LabeledContent("Zugang", value: garten.zugang) }
                if !garten.notiz.isEmpty { Text(garten.notiz) }
            }
        }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Gesamt, belegt und frei; unvollständige Summen sind als „mindestens“ gekennzeichnet.
struct FlaechenAbschnitt: View {
    let flaechen: Flaechen

    private func text(_ wert: Double) -> String { "\(Zahleneingabe.text(wert)) m²" }

    var body: some View {
        if flaechen.gesamt != nil || !flaechen.leer {
            Section {
                if let gesamt = flaechen.gesamt { LabeledContent("Gesamt", value: text(gesamt)) }
                if flaechen.belegt > 0 {
                    LabeledContent("Davon eingeteilt", value: (flaechen.ohneGroesse > 0 ? "mindestens " : "") + text(flaechen.belegt))
                }
                if let rest = flaechen.rest, !flaechen.zuViel, flaechen.belegt > 0 {
                    LabeledContent("Frei", value: (flaechen.ohneGroesse > 0 ? "höchstens " : "") + text(max(rest, 0)))
                }
                if flaechen.zuViel, let rest = flaechen.rest {
                    LifeNotice(.warnung, "Die Teile sind zusammen \(text(-rest)) größer als die Gesamtfläche. Bitte prüfe die Größen.")
                        .accessibilityIdentifier("flaeche-zu-gross")
                }
            } header: {
                Text("Fläche")
            } footer: {
                Text("Von Hand eingetragene Größen. " + (flaechen.ohneGroesse > 0 ? "Ohne Größe: \(flaechen.ohneGroesse). " : "")
                    + "Sonnen- und Schattenbereiche zählen nicht mit, weil sie über anderen liegen.")
            }
        }
    }
}
