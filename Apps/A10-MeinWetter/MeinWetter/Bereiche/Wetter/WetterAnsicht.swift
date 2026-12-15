// Mein Wetter – Bereich „Wetter“ (NAVIGATION.md 3.2).
// Zuerst der aktuelle Standort, daneben Wohnort und gespeicherte Orte, erreichbar per Wischen.
// Ohne Standortfreigabe beginnt die Ansicht mit dem Wohnort.

import LifeConnect
import SwiftData
import SwiftUI

struct WetterAnsicht: View {
    @Bindable var navigation: Navigation
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Ort.reihenfolge) private var orte: [Ort]
    @State private var standortFreigabe: Freigabe = .nichtGefragt
    @State private var passtKachelnAn = false
    @State private var zeigtAssistent = false

    /// Wohnort zuerst, dann die übrigen Orte.
    private var gespeicherte: [Ort] { orte.filter(\.istWohnort) + orte.filter { !$0.istWohnort } }

    private var seiten: [Wetterseite] {
        (standortFreigabe == .abgelehnt ? [] : [.standort]) + gespeicherte.map { .ort($0.kennung) }
    }

    /// Startseite: Standort nur, wenn freigegeben; sonst der Wohnort (NAVIGATION.md 3.2).
    private var startseite: Wetterseite? {
        if standortFreigabe == .erteilt { return .standort }
        return gespeicherte.first.map { .ort($0.kennung) } ?? seiten.first
    }

    private var auswahl: Binding<Wetterseite?> {
        Binding(
            get: { navigation.wetterSeite.flatMap { seiten.contains($0) ? $0 : nil } ?? startseite },
            set: { navigation.wetterSeite = $0 }
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if orte.isEmpty && standortFreigabe == .abgelehnt {
                    ContentUnavailableView {
                        Label("Noch kein Ort", systemImage: "mappin.slash")
                    } description: {
                        Text("Füge im Bereich „Orte“ deinen Wohnort hinzu.")
                    } actions: {
                        Button("Ort hinzufügen") { navigation.bereich = .orte }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    seitenAnsicht
                }
            }
            .navigationTitle("Wetter")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { zeigtAssistent = true } label: {
                        Label("Wetter-Assistent", systemImage: "sparkles")
                    }
                    .accessibilityIdentifier("assistent-oeffnen")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { passtKachelnAn = true } label: {
                        Label("Kacheln anpassen", systemImage: "square.grid.2x2")
                    }
                    .accessibilityIdentifier("kacheln-anpassen")
                }
            }
            .sheet(isPresented: $zeigtAssistent) { AssistentAnsicht(dienste: dienste) }
            .sheet(isPresented: $passtKachelnAn) { KachelnAnpassenAnsicht(kacheln: dienste.kacheln) }
        }
        .onAppear { standortFreigabe = dienste.standort.freigabe }
    }

    @ViewBuilder private var seitenAnsicht: some View {
        #if os(iOS)
        TabView(selection: auswahl) {
            ForEach(seiten, id: \.self) { seite in
                seitenInhalt(seite).tag(Optional(seite))
            }
        }
        .tabViewStyle(.page(indexDisplayMode: seiten.count > 1 ? .always : .never))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        #else
        VStack(spacing: 0) {
            if seiten.count > 1 {
                Picker("Ort", selection: auswahl) {
                    ForEach(seiten, id: \.self) { Text(titel(fuer: $0)).tag(Optional($0)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding()
            }
            if let seite = auswahl.wrappedValue { seitenInhalt(seite).id(seite) }
        }
        #endif
    }

    @ViewBuilder private func seitenInhalt(_ seite: Wetterseite) -> some View {
        switch seite {
        case .standort:
            StandortSeite(dienste: dienste, freigabe: $standortFreigabe)
        case .ort(let kennung):
            if let ort = orte.first(where: { $0.kennung == kennung }) {
                OrtWetterAnsicht(viewModel: WetterViewModel(dienst: wetterDienst, abfrage: Ortsabfrage(ort)),
                                 istWohnort: ort.istWohnort,
                                 rolle: ort.ortRolle,
                                 kacheln: dienste.kacheln,
                                 dienste: dienste,
                                 ablage: ort.istWohnort ? dienste.ablage : nil)
            }
        }
    }

    private func titel(fuer seite: Wetterseite) -> String {
        switch seite {
        case .standort: "Standort"
        case .ort(let kennung): orte.first { $0.kennung == kennung }?.name ?? "Ort"
        }
    }

    private var wetterDienst: WetterDienst {
        WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext)
    }
}

/// Seite „Mein Standort“: fragt beim ersten Gebrauch nach der Freigabe.
private struct StandortSeite: View {
    let dienste: AppDienste
    @Binding var freigabe: Freigabe
    @Environment(\.modelContext) private var kontext
    @State private var koordinate: Koordinate?
    @State private var sucht = false

    var body: some View {
        Group {
            if freigabe == .nichtGefragt {
                ContentUnavailableView {
                    Label("Wetter hier", systemImage: "location.fill")
                } description: {
                    Text("Mein Wetter kann das Wetter an deinem aktuellen Standort zeigen. Der Standort wird auf etwa 1 km gerundet und nicht gespeichert.")
                } actions: {
                    Button("Standort verwenden") {
                        Task {
                            freigabe = await dienste.standort.freigabeAnfragen()
                            await ermitteln()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if let koordinate {
                OrtWetterAnsicht(
                    viewModel: WetterViewModel(
                        dienst: WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext),
                        abfrage: Ortsabfrage(standort: koordinate)),
                    istWohnort: false,
                    kacheln: dienste.kacheln,
                    dienste: dienste)
                .id(koordinate)
            } else if sucht {
                ProgressView("Standort wird ermittelt …")
            } else {
                ContentUnavailableView {
                    Label("Standort nicht ermittelbar", systemImage: "location.slash")
                } actions: {
                    Button("Erneut versuchen") { Task { await ermitteln() } }
                }
            }
        }
        .task { if freigabe == .erteilt && koordinate == nil { await ermitteln() } }
    }

    private func ermitteln() async {
        guard freigabe == .erteilt else { return }
        sucht = true
        koordinate = await dienste.standort.aktuellerStandort()
        sucht = false
    }
}
