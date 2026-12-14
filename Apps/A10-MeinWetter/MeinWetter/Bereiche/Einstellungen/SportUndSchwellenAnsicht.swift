// Mein Wetter – Einstellungen für Sportwetter und eigene Schwellen (Mein Wetter 2.0, Etappe W3).

import SwiftData
import SwiftUI

/// Grenzwerte je Sportart.
struct SportGrenzwerteAnsicht: View {
    let sport: SportEinstellungen

    var body: some View {
        Form {
            ForEach(Sportart.allCases) { art in
                GrenzwerteAbschnitt(art: art, sport: sport)
            }
        }
        .navigationTitle("Sportwetter")
    }
}

private struct GrenzwerteAbschnitt: View {
    let art: Sportart
    let sport: SportEinstellungen

    private func bindung(_ pfad: WritableKeyPath<Grenzwerte, Int>) -> Binding<Int> {
        Binding(get: { sport.werte(art)[keyPath: pfad] },
                set: { var w = sport.werte(art); w[keyPath: pfad] = $0; sport.setze(w, fuer: art) })
    }

    var body: some View {
        let w = sport.werte(art)
        Section {
            Stepper("Dauer: \(w.dauer) Std.", value: bindung(\.dauer), in: 1...8)
            Stepper("Mindestens \(w.temperaturMin)°", value: bindung(\.temperaturMin), in: -15...(w.temperaturMax - 1))
            Stepper("Höchstens \(w.temperaturMax)°", value: bindung(\.temperaturMax), in: (w.temperaturMin + 1)...40)
            Stepper("Wind bis \(w.windMax) km/h", value: bindung(\.windMax), in: 5...80, step: 5)
                .accessibilityIdentifier("grenze-wind-\(art.rawValue)")
            Stepper("Böen bis \(w.boeenMax) km/h", value: bindung(\.boeenMax), in: 10...120, step: 5)
            Stepper("Regen bis \(w.regenMax) %", value: bindung(\.regenMax), in: 0...100, step: 10)
            Toggle("Nur bei Tageslicht", isOn: Binding(get: { w.nurBeiTageslicht },
                                                      set: { var n = w; n.nurBeiTageslicht = $0; sport.setze(n, fuer: art) }))
            if w != art.standard {
                Button("Standard wiederherstellen") { sport.zuruecksetzen(art) }
            }
        } header: {
            Label(art.name, systemImage: art.symbol)
        }
    }
}

/// Liste der eigenen Schwellen mit Hinzufügen und Löschen.
struct SchwellenAnsicht: View {
    let schwellen: SchwellenEinstellungen
    @Query(sort: \Ort.reihenfolge) private var orte: [Ort]
    @State private var neu: Schwelle?

    var body: some View {
        List {
            Section {
                if schwellen.liste.isEmpty {
                    Text("Noch keine Schwelle. Beispiel: Frost unter −2° für den Garten-Ort.").foregroundStyle(.secondary)
                }
                ForEach(schwellen.liste) { schwelle in
                    Button { neu = schwelle } label: {
                        Label {
                            VStack(alignment: .leading) {
                                Text(schwelle.titel)
                                Text(ortName(schwelle.ort)).font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: { Image(systemName: schwelle.art.symbol) }
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("schwelle-zeile")
                }
                .onDelete { stellen in schwellen.entfernen(Set(stellen.map { schwellen.liste[$0].id })) }
            } footer: {
                Text("Die App prüft die Vorhersage der nächsten 48 Stunden und schickt eine Mitteilung, wenn eine Schwelle erreicht wird. Das ist keine amtliche Warnung.")
            }
        }
        .navigationTitle("Eigene Schwellen")
        .toolbar {
            Button("Schwelle hinzufügen", systemImage: "plus") {
                neu = Schwelle(art: .frost, wert: SchwellenArt.frost.standardwert,
                               ort: orte.first { $0.ortRolle == .garten }?.kennung)
            }
            .accessibilityIdentifier("schwelle-hinzufuegen")
        }
        .sheet(item: $neu) { schwelle in
            NavigationStack {
                SchwelleBearbeiten(schwelle: schwelle, orte: orte, istNeu: !schwellen.liste.contains { $0.id == schwelle.id }) { ergebnis in
                    if schwellen.liste.contains(where: { $0.id == ergebnis.id }) {
                        schwellen.aendern(ergebnis)
                    } else {
                        schwellen.hinzufuegen(ergebnis)
                    }
                }
            }
        }
    }

    private func ortName(_ kennung: UUID?) -> String {
        guard let kennung else { return "Alle Orte" }
        return orte.first { $0.kennung == kennung }?.name ?? "Gelöschter Ort"
    }
}

private struct SchwelleBearbeiten: View {
    @State var schwelle: Schwelle
    let orte: [Ort]
    let istNeu: Bool
    let sichern: (Schwelle) -> Void
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        Form {
            Picker("Art", selection: $schwelle.art) {
                ForEach(SchwellenArt.allCases) { Label($0.name, systemImage: $0.symbol).tag($0) }
            }
            .onChange(of: schwelle.art) { _, art in schwelle.wert = art.standardwert }
            Stepper(schwelle.art.bedingung(schwelle.wert), value: $schwelle.wert, in: schwelle.art.bereich,
                    step: schwelle.art == .boeen || schwelle.art == .regen ? 5 : 1)
                .accessibilityIdentifier("schwelle-wert")
            Picker("Ort", selection: $schwelle.ort) {
                Text("Alle Orte").tag(UUID?.none)
                ForEach(orte) { Text($0.name).tag(Optional($0.kennung)) }
            }
        }
        .navigationTitle(istNeu ? "Neue Schwelle" : "Schwelle")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") { sichern(schwelle); schliessen() }.accessibilityIdentifier("schwelle-sichern")
            }
        }
    }
}
