// Mein Wetter – Bereich „Warnungen“ (NAVIGATION.md 3.4).
// Aktive amtliche Warnungen für alle gespeicherten Orte, schwerste zuerst. Quelle: DWD über Bright Sky.

import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct WarnungenAnsicht: View {
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Ort.reihenfolge) private var orte: [Ort]
    @State private var lagen: [UUID: WarnAnzeige] = [:]
    @State private var laedt = false
    /// Erreichte eigene Schwellen (Etappe W3), aus der Vorhersage.
    @State private var schwellenTreffer: [(ort: String, treffer: Schwellenpruefung.Treffer)] = []
    @State private var auswahl: WarnAuswahl?
    @State private var spalte: NavigationSplitViewColumn = .sidebar
    @Environment(Navigation.self) private var navigation

    /// Orte mit Warnungen, der Ort mit der schwersten Warnung zuerst.
    private var orteMitWarnungen: [(ort: Ort, warnungen: [Warnung])] {
        orte.compactMap { ort in
            guard let warnungen = lagen[ort.kennung]?.warnungen, !warnungen.isEmpty else { return nil }
            return (ort, warnungen)
        }
        .sorted { ($0.warnungen.first?.stufe ?? .unbekannt) > ($1.warnungen.first?.stufe ?? .unbekannt) }
    }

    private var hinweis: WetterFehler? { lagen.values.compactMap(\.hinweis).first }

    /// iPhone: Liste, Antippen zeigt den Text. iPad und Mac: Liste links, Text rechts (NAVIGATION.md 4).
    var body: some View {
        NavigationSplitView(preferredCompactColumn: $spalte) {
            Group {
                if orte.isEmpty {
                    LifeEmptyState("Noch kein Ort", symbol: "mappin.slash",
                                   text: "Warnungen gibt es für deine gespeicherten Orte.")
                } else if orteMitWarnungen.isEmpty && !laedt {
                    List {
                        if let hinweis { hinweisZeile(hinweis) }
                        LifeEmptyState("Keine Warnungen", symbol: "checkmark.shield",
                                       text: "Für deine Orte liegen gerade keine amtlichen Warnungen vor.")
                            .accessibilityIdentifier("keine-warnungen")
                        schwellenAbschnitt
                        quelle
                    }
                } else {
                    List(selection: $auswahl) {
                        if let hinweis { hinweisZeile(hinweis) }
                        ForEach(orteMitWarnungen, id: \.ort.kennung) { eintrag in
                            Section(eintrag.ort.name) {
                                ForEach(eintrag.warnungen) { warnung in
                                    NavigationLink(value: WarnAuswahl(ort: eintrag.ort.kennung, warnung: warnung.kennung)) {
                                        WarnungZeile(warnung: warnung)
                                    }
                                }
                            }
                        }
                        schwellenAbschnitt
                        quelle
                    }
                }
            }
            .overlay { if laedt && lagen.isEmpty { ProgressView() } }
            .refreshable { await laden(erzwingen: true) }
            .task(id: orte.map(\.kennung)) { await laden(erzwingen: false) }
            .onChange(of: navigation.aktualisierung) { Task { await laden(erzwingen: true) } }
            .navigationTitle("Warnungen")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 260, ideal: 320)
            #endif
        } detail: {
            if let gewaehlt {
                WarnungDetailAnsicht(warnung: gewaehlt.warnung, ortName: gewaehlt.ort.name)
            } else if !orteMitWarnungen.isEmpty {
                ContentUnavailableView("Warnung auswählen", systemImage: "exclamationmark.triangle",
                                       description: Text("Wähle links eine Warnung, um den ganzen Text zu lesen."))
            }
        }
    }

    private var gewaehlt: (ort: Ort, warnung: Warnung)? {
        guard let auswahl else { return nil }
        for eintrag in orteMitWarnungen where eintrag.ort.kennung == auswahl.ort {
            if let warnung = eintrag.warnungen.first(where: { $0.kennung == auswahl.warnung }) { return (eintrag.ort, warnung) }
        }
        return nil
    }

    private func hinweisZeile(_ fehler: WetterFehler) -> some View {
        LifeNotice(.fehler, WetterViewModel.hinweisText(fehler) + " Angezeigt wird der letzte Stand.")
    }

    @ViewBuilder private var schwellenAbschnitt: some View {
        if !schwellenTreffer.isEmpty {
            Section {
                ForEach(Array(schwellenTreffer.enumerated()), id: \.offset) { _, eintrag in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(eintrag.treffer.schwelle.titel) – \(eintrag.ort)")
                            Text("Vorhersage: \(eintrag.treffer.wertText), \(Zeitangaben().tag(eintrag.treffer.zeitpunkt))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    } icon: { Image(systemName: eintrag.treffer.schwelle.art.symbol) }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("schwelle-treffer")
                }
            } header: {
                Text("Eigene Schwellen")
            } footer: {
                Text(Schwellenpruefung.hinweis)
            }
        }
    }

    private var quelle: some View {
        Section {
            Text("Amtliche Warnungen des Deutschen Wetterdienstes, über Bright Sky. Nur für Orte in Deutschland.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func laden(erzwingen: Bool) async {
        laedt = true
        let dienst = WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext)
        for ort in orte {
            let abfrage = Ortsabfrage(ort)
            if lagen[ort.kennung] == nil, let gespeichert = dienst.gespeicherteWarnungen(abfrage) {
                lagen[ort.kennung] = gespeichert
            }
            if let neu = try? await dienst.warnungen(abfrage, erzwingen: erzwingen) {
                lagen[ort.kennung] = neu
            }
        }
        var treffer: [(ort: String, treffer: Schwellenpruefung.Treffer)] = []
        for ort in orte where !dienste.schwellen.fuer(ort: ort.kennung).isEmpty {
            let abfrage = Ortsabfrage(ort)
            guard let wetter = try? await dienst.wetter(abfrage, erzwingen: false) else { continue }
            for schwelle in dienste.schwellen.fuer(ort: ort.kennung) {
                if let t = Schwellenpruefung.pruefen(schwelle, stunden: wetter.vorhersage.stunden, jetzt: Date(), kalender: .current) {
                    treffer.append((ort.name, t))
                }
            }
        }
        schwellenTreffer = treffer
        laedt = false
    }
}

/// Ausgewählte Warnung: dieselbe Warnung kann bei mehreren Orten stehen.
struct WarnAuswahl: Hashable {
    let ort: UUID
    let warnung: String
}

struct WarnungZeile: View {
    let warnung: Warnung

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(warnung.stufe >= .schwer ? .red : .orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(warnung.art).font(.headline)
                Text(warnung.stufe.bezeichnung).font(.caption).foregroundStyle(.secondary)
                if let zeitraum = WarnungDetailAnsicht.zeitraum(warnung) {
                    Text(zeitraum).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Volltext einer Warnung.
struct WarnungDetailAnsicht: View {
    let warnung: Warnung
    let ortName: String

    var body: some View {
        List {
            Section {
                WarnungZeile(warnung: warnung)
                Text(warnung.ueberschrift).font(.subheadline.weight(.semibold))
            }
            Section("Beschreibung") {
                Text(warnung.text.isEmpty ? "Kein weiterer Text." : warnung.text)
                    .textSelection(.enabled)
            }
            Section {
                Text("Quelle: Deutscher Wetterdienst, über Bright Sky. Gilt für \(ortName).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(warnung.art)
    }

    static func zeitraum(_ warnung: Warnung) -> String? {
        Zeitangaben().zeitraum(von: warnung.gueltigVon, bis: warnung.gueltigBis)
    }
}
