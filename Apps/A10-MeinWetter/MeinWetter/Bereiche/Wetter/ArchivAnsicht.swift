// Mein Wetter – Kachel „Archiv und Statistik“ und die Archiv-Ansicht (Mein Wetter 2.0, Etappe W4, Konzept Bereich 9).

import Charts
import LifeConnect
import SwiftData
import SwiftUI

/// Kurzübersicht: dieser Monat bisher gegen denselben Zeitraum im Vorjahr; füllt das Archiv bei Bedarf.
struct ArchivKachel: View {
    let abfrage: Ortsabfrage
    let archiv: ArchivDienst
    @Environment(\.modelContext) private var kontext
    @Environment(\.calendar) private var kalender
    @Query private var tage: [Archivtag]
    @State private var fehler: WetterFehler?
    @State private var offen = false

    init(abfrage: Ortsabfrage, archiv: ArchivDienst) {
        self.abfrage = abfrage
        self.archiv = archiv
        let kennung = abfrage.kennung ?? UUID()
        _tage = Query(filter: #Predicate<Archivtag> { $0.ort == kennung }, sort: \Archivtag.tag)
    }

    var body: some View {
        if let kennung = abfrage.kennung {
            inhalt(kennung)
                .task(id: kennung) { await ergaenzen(kennung) }
        } else {
            Text("Das Archiv gibt es für gespeicherte Orte. Lege den Ort im Bereich „Orte“ an.")
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("kachel-archiv")
        }
    }

    @ViewBuilder private func inhalt(_ kennung: UUID) -> some View {
        if let stand = archiv.fortschritt[kennung], stand.gesamt > 1 {
            ProgressView(value: Double(stand.fertig), total: Double(stand.gesamt)) {
                Text("Archiv wird gefüllt …").font(.subheadline)
            }
        }
        if let fehler {
            Text("Archiv gerade nicht ergänzt: \(WetterViewModel.hinweisText(fehler))").font(.footnote).foregroundStyle(.secondary)
        }
        let alle = tage.map(\.werte)
        let jetzt = Date()
        let monat = Archivstatistik.monat(alle, jahr: kalender.component(.year, from: jetzt),
                                          monat: kalender.component(.month, from: jetzt), kalender: kalender)
        if monat.isEmpty {
            Text(tage.isEmpty ? "Noch keine Werte im Archiv." : "Für diesen Monat gibt es noch keine Werte.")
                .foregroundStyle(.secondary)
        } else {
            let dieses = Archivstatistik(monat, kalender: kalender)
            let vorjahr = Archivstatistik(Archivstatistik.vorjahr(von: monat, alle: alle, kalender: kalender), kalender: kalender)
            VergleichsTabelle(titel: "\(Anzeige.monatsname(jetzt)) bisher", dieses: dieses, vorjahr: vorjahr, kurz: true)
        }
        Button("Archiv öffnen") { offen = true }
            .accessibilityIdentifier("archiv-oeffnen")
            .sheet(isPresented: $offen) {
                NavigationStack { ArchivAnsicht(ort: kennung, name: abfrage.name) }
            }
        Text("\(tage.count) Tage gespeichert · Messwerte der DWD-Stationen über Bright Sky")
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("kachel-archiv")
    }

    private func ergaenzen(_ kennung: UUID) async {
        guard let ort = OrteDienst(kontext: kontext).orte().first(where: { $0.kennung == kennung }) else { return }
        do {
            try await archiv.ergaenzen(ort, kontext: kontext, kalender: kalender)
            fehler = nil
        } catch {
            fehler = error
        }
    }
}

/// Werte eines Zeitraums neben denen des Vorjahres.
private struct VergleichsTabelle: View {
    let titel: String
    let dieses: Archivstatistik
    let vorjahr: Archivstatistik
    var kurz = false

    private struct Zeile: Identifiable {
        let name: String
        let dieses: String
        let vorjahr: String
        var id: String { name }
    }

    private var zeilen: [Zeile] {
        let ohneVorjahr = vorjahr.tage == 0
        func v(_ text: String) -> String { ohneVorjahr ? "–" : text }
        var liste = [
            Zeile(name: "Mittel Höchst / Tiefst",
                  dieses: "\(Anzeige.temperatur(dieses.mittelHoechst)) / \(Anzeige.temperatur(dieses.mittelTiefst))",
                  vorjahr: v("\(Anzeige.temperatur(vorjahr.mittelHoechst)) / \(Anzeige.temperatur(vorjahr.mittelTiefst))")),
            Zeile(name: "Regen", dieses: dieses.regen.map(Anzeige.millimeterGanz) ?? "–",
                  vorjahr: v(vorjahr.regen.map(Anzeige.millimeterGanz) ?? "–")),
            Zeile(name: "Sonne", dieses: Anzeige.stundenGanz(dieses.sonne), vorjahr: v(Anzeige.stundenGanz(vorjahr.sonne))),
            Zeile(name: "Frosttage", dieses: "\(dieses.frosttage)", vorjahr: v("\(vorjahr.frosttage)")),
        ]
        if !kurz {
            liste += [
                Zeile(name: "Höchster / tiefster Wert",
                      dieses: "\(Anzeige.temperatur(dieses.hoechst)) / \(Anzeige.temperatur(dieses.tiefst))",
                      vorjahr: v("\(Anzeige.temperatur(vorjahr.hoechst)) / \(Anzeige.temperatur(vorjahr.tiefst))")),
                Zeile(name: "Eistage", dieses: "\(dieses.eistage)", vorjahr: v("\(vorjahr.eistage)")),
                Zeile(name: "Sommertage", dieses: "\(dieses.sommertage)", vorjahr: v("\(vorjahr.sommertage)")),
                Zeile(name: "Heiße Tage", dieses: "\(dieses.heisseTage)", vorjahr: v("\(vorjahr.heisseTage)")),
                Zeile(name: "Regentage (ab 1 mm)", dieses: "\(dieses.regentage)", vorjahr: v("\(vorjahr.regentage)")),
                Zeile(name: "Längste Trockenphase", dieses: "\(dieses.laengsteTrockenphase) Tage",
                      vorjahr: v("\(vorjahr.laengsteTrockenphase) Tage")),
                Zeile(name: "Tage mit Werten", dieses: "\(dieses.tage)", vorjahr: "\(vorjahr.tage)"),
            ]
        }
        return liste
    }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text(titel).font(.subheadline.bold())
                Text("Jetzt").font(.caption).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
                Text("Vorjahr").font(.caption).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(titel), Vergleich mit dem Vorjahr")
            ForEach(zeilen) { zeile in
                GridRow {
                    Text(zeile.name)
                    Text(zeile.dieses).monospacedDigit()
                    Text(zeile.vorjahr).monospacedDigit().foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(zeile.name): \(zeile.dieses), im Vorjahr \(zeile.vorjahr)")
            }
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("archiv-vergleich")
    }
}

/// Monat oder Jahr mit Diagramm und Statistik; Blättern zwischen Zeiträumen.
struct ArchivAnsicht: View {
    let ort: UUID
    let name: String
    @Environment(\.calendar) private var kalender
    @Environment(\.dismiss) private var schliessen
    @Query private var tage: [Archivtag]

    enum Zeitraum: String, CaseIterable, Identifiable {
        case monat = "Monat", jahr = "Jahr"
        var id: String { rawValue }
    }

    @State private var zeitraum: Zeitraum = .monat
    @State private var bezug = Date()

    init(ort: UUID, name: String) {
        self.ort = ort
        self.name = name
        _tage = Query(filter: #Predicate<Archivtag> { $0.ort == ort }, sort: \Archivtag.tag)
    }

    private var alle: [Tageswert] { tage.map(\.werte) }

    private var auswahl: [Tageswert] {
        let jahr = kalender.component(.year, from: bezug)
        return zeitraum == .monat
            ? Archivstatistik.monat(alle, jahr: jahr, monat: kalender.component(.month, from: bezug), kalender: kalender)
            : Archivstatistik.jahr(alle, jahr: jahr, kalender: kalender)
    }

    private var titel: String {
        zeitraum == .monat ? "\(Anzeige.monatsname(bezug)) \(kalender.component(.year, from: bezug))"
                           : "\(kalender.component(.year, from: bezug))"
    }

    private func blaettern(_ schritt: Int) {
        bezug = kalender.date(byAdding: zeitraum == .monat ? .month : .year, value: schritt, to: bezug) ?? bezug
    }

    private var kannZurueck: Bool {
        guard let erster = tage.first?.tag,
              let frueher = kalender.date(byAdding: zeitraum == .monat ? .month : .year, value: -1, to: bezug) else { return false }
        return zeitraum == .monat
            ? kalender.compare(frueher, to: erster, toGranularity: .month) != .orderedAscending
            : kalender.component(.year, from: frueher) >= kalender.component(.year, from: erster)
    }

    private var kannVor: Bool {
        guard let spaeter = kalender.date(byAdding: zeitraum == .monat ? .month : .year, value: 1, to: bezug) else { return false }
        return spaeter <= Date()
    }

    var body: some View {
        List {
            Section {
                Picker("Zeitraum", selection: $zeitraum) {
                    ForEach(Zeitraum.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("archiv-zeitraum")
                HStack {
                    Button("Früher", systemImage: "chevron.left") { blaettern(-1) }
                        .labelStyle(.iconOnly).disabled(!kannZurueck)
                    Spacer()
                    Text(titel).font(.headline).accessibilityIdentifier("archiv-titel")
                    Spacer()
                    Button("Später", systemImage: "chevron.right") { blaettern(1) }
                        .labelStyle(.iconOnly).disabled(!kannVor)
                }
                .buttonStyle(.borderless)
            }
            if auswahl.isEmpty {
                Text("Für diesen Zeitraum gibt es keine Werte.").foregroundStyle(.secondary)
            } else {
                Section("Temperatur und Regen") {
                    ArchivDiagramm(werte: auswahl, zeitraum: zeitraum, kalender: kalender)
                }
                Section {
                    let vorjahr = Archivstatistik.vorjahr(von: auswahl, alle: alle, kalender: kalender)
                    VergleichsTabelle(titel: titel, dieses: Archivstatistik(auswahl, kalender: kalender),
                                      vorjahr: Archivstatistik(vorjahr, kalender: kalender))
                } footer: {
                    Text("Frosttag: Tiefstwert unter 0°. Eistag: Höchstwert unter 0°. Sommertag: ab 25°, heißer Tag: ab 30°. Messwerte der nächstgelegenen DWD-Stationen über Bright Sky.")
                }
            }
        }
        .navigationTitle("Archiv \(name)")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Fertig") { schliessen() }.accessibilityIdentifier("archiv-fertig")
            }
        }
    }
}

private struct ArchivDiagramm: View {
    let werte: [Tageswert]
    let zeitraum: ArchivAnsicht.Zeitraum
    let kalender: Calendar

    /// Im Jahr: Mittelwerte und Summen je Monat.
    private var punkte: [Tageswert] {
        guard zeitraum == .jahr else { return werte }
        let jeMonat = Dictionary(grouping: werte) { kalender.date(from: kalender.dateComponents([.year, .month], from: $0.tag))! }
        return jeMonat.map { monat, tage in
            let s = Archivstatistik(tage, kalender: kalender)
            return Tageswert(tag: monat, hoechst: s.mittelHoechst, tiefst: s.mittelTiefst, mittel: nil, regen: s.regen,
                             sonne: s.sonne, boee: nil, stunden: tage.count)
        }
        .sorted { $0.tag < $1.tag }
    }

    var body: some View {
        let einheit: Calendar.Component = zeitraum == .monat ? .day : .month
        VStack(alignment: .leading) {
            Chart(punkte, id: \.tag) { p in
                if let tief = p.tiefst, let hoch = p.hoechst {
                    BarMark(x: .value("Tag", p.tag, unit: einheit), yStart: .value("Tiefst", tief), yEnd: .value("Höchst", hoch))
                        .foregroundStyle(.orange.gradient)
                }
            }
            .chartYAxisLabel("°C")
            .frame(height: 160)
            Chart(punkte, id: \.tag) { p in
                BarMark(x: .value("Tag", p.tag, unit: einheit), y: .value("Regen", p.regen ?? 0))
                    .foregroundStyle(.blue)
            }
            .chartYAxisLabel("mm")
            .frame(height: 100)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(zeitraum == .monat ? "Diagramm: Tageshöchst- und Tiefstwerte sowie Regen je Tag"
                                               : "Diagramm: mittlere Höchst- und Tiefstwerte sowie Regen je Monat")
        .accessibilityIdentifier("archiv-diagramm")
    }
}
