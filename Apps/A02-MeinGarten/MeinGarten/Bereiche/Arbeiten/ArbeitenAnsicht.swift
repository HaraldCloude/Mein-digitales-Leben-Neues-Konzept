// Mein Garten – Bereich „Arbeiten“: Überfällig, Heute, Demnächst (Konzept Abschnitt 2), Etappe MG2.

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct ArbeitenAnsicht: View {
    let jetzt: Date
    @Environment(\.modelContext) private var kontext
    @Query(filter: #Predicate<Gartenarbeit> { !$0.abgeschlossen },
           sort: [SortDescriptor(\Gartenarbeit.faelligAm), SortDescriptor(\Gartenarbeit.titel)])
    private var offene: [Gartenarbeit]
    /// Ohne Arbeiten aus dem Archiv.
    private var arbeiten: [Gartenarbeit] { offene.filter { !$0.ruht } }
    @Query(sort: \Erledigung.erledigtAm, order: .reverse) private var verlauf: [Erledigung]
    @Environment(\.gartenWetter) private var wetter
    @State private var neu = false
    /// Gerade abgehakt; dafür bietet die Leiste unten „Rückgängig“ an.
    @State private var zuletzt: UUID?
    @State private var fehler = false

    var body: some View {
        let zeit = Zeitangaben()
        NavigationStack {
            Group {
                if arbeiten.isEmpty && wetter.infos.isEmpty {
                    LifeEmptyState(verlauf.isEmpty ? "Noch keine Arbeit" : "Alles erledigt", symbol: "checklist",
                                   text: "Trage ein, was im Garten zu tun ist, zum Beispiel gießen alle 3 Tage.") {
                        Button("Arbeit eintragen") { neu = true }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("arbeit-anlegen-leer")
                    }
                } else {
                    List {
                        WetterHinweis()
                        if arbeiten.isEmpty {
                            Section {
                                Text(verlauf.isEmpty ? "Noch keine Arbeit eingetragen." : "Alles erledigt").foregroundStyle(.secondary)
                                Button("Arbeit eintragen") { neu = true }
                            }
                        }
                        abschnitt("Überfällig", arbeiten.filter { zeit.faelligkeit($0.faelligAm, jetzt: jetzt) == .ueberfaellig })
                        abschnitt("Heute", arbeiten.filter { zeit.faelligkeit($0.faelligAm, jetzt: jetzt) == .heute })
                        abschnitt("Demnächst", arbeiten.filter { zeit.faelligkeit($0.faelligAm, jetzt: jetzt) == .spaeter })
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { rueckgaengigLeiste }
            .navigationTitle("Arbeiten")
            .gartenZiele()
            .toolbar {
                ToolbarItem {
                    NavigationLink(value: Ziel.verlauf) { Label("Verlauf", systemImage: "clock.arrow.circlepath") }
                        .accessibilityIdentifier("verlauf")
                }
                ToolbarItem {
                    Menu {
                        NavigationLink(value: Ziel.arbeitsvorlagen) { Label("Arbeitsvorlagen", systemImage: "list.clipboard") }.accessibilityIdentifier("vorlagen-oeffnen")
                        NavigationLink(value: Ziel.vertretung) { Label("Urlaubsvertretung", systemImage: "person.2") }.accessibilityIdentifier("vertretung-oeffnen")
                    } label: { Label("Mehr", systemImage: "ellipsis.circle") }
                        .accessibilityIdentifier("arbeiten-menue")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { neu = true } label: { Label("Arbeit eintragen", systemImage: "plus") }
                        .accessibilityIdentifier("arbeit-anlegen")
                }
            }
            .sheet(isPresented: $neu) { ArbeitFormular(arbeit: nil, zuordnung: .ueberall) }
            .fehlerHinweis($fehler)
        }
    }

    @ViewBuilder
    private func abschnitt(_ titel: String, _ liste: [Gartenarbeit]) -> some View {
        if !liste.isEmpty {
            Section(titel) {
                ForEach(liste) { arbeit in
                    ArbeitZeile(arbeit: arbeit, jetzt: jetzt) { abhaken(arbeit) }
                }
            }
        }
    }

    @ViewBuilder
    private var rueckgaengigLeiste: some View {
        if let eintrag = verlauf.first(where: { $0.kennung == zuletzt }) {
            HStack {
                Label("„\(eintrag.titel)“ erledigt", systemImage: "checkmark.circle.fill")
                    .accessibilityIdentifier("gerade-erledigt")
                Spacer()
                Button("Rückgängig") {
                    do { try GartenDienst(kontext: kontext).rueckgaengig(eintrag) } catch { fehler = true }
                }
                .accessibilityIdentifier("rueckgaengig")
            }
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

    private func abhaken(_ arbeit: Gartenarbeit) {
        do { zuletzt = try GartenDienst(kontext: kontext).abhaken(arbeit) } catch { fehler = true }
    }
}

/// Haken links, Angaben rechts; ein Tipp auf die Angaben öffnet die Arbeit.
struct ArbeitZeile: View {
    let arbeit: Gartenarbeit
    let jetzt: Date
    var mitWofuer = true
    let abhaken: () -> Void
    /// Ist Zeit gemessen, fragt die App erst nach der Dauer.
    @State private var traegtEin = false

    private var untertitel: String {
        [arbeit.zeitSeit == nil ? nil : "Zeit läuft", faelligText(arbeit.faelligAm, jetzt: jetzt), mitWofuer ? arbeit.wofuer : nil,
         arbeit.rhythmus == .einmalig ? nil : arbeit.rhythmus.text]
            .compactMap(\.self).joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            Button { if arbeit.gemesseneZeit { traegtEin = true } else { abhaken() } } label: {
                Image(systemName: "circle")
                    .font(.title2)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("„\(arbeit.titel)“ abhaken")
            .accessibilityIdentifier("abhaken-\(arbeit.titel)")
            .sheet(isPresented: $traegtEin) { AusfuehrungFormular(arbeit: arbeit) }
            NavigationLink(value: Ziel.arbeit(arbeit.kennung)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(arbeit.titel)
                    Text(untertitel).font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("arbeit-\(arbeit.titel)")
        }
    }
}

/// „Heute“, „Morgen“, „seit Sa. 12.12.“; in einem anderen Jahr mit Jahreszahl.
func faelligText(_ datum: Date, jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> String {
    if !zeit.kalender.isDate(datum, equalTo: jetzt, toGranularity: .year),
       abs(datum.timeIntervalSince(jetzt)) > 60 * 86_400 {
        return datum.formatted(date: .numeric, time: .omitted)
    }
    let tag = zeit.tag(datum, jetzt: jetzt)
    return zeit.faelligkeit(datum, jetzt: jetzt) == .ueberfaellig ? "seit \(tag)" : tag
}

/// Arbeiten eines Gartens, Bereichs, Beetes oder einer Pflanze auf deren Seite.
struct ArbeitenAbschnitt: View {
    let arbeiten: [Gartenarbeit]
    let zuordnung: Zuordnung
    @Environment(\.modelContext) private var kontext
    @State private var neu = false
    @State private var fehler = false

    var body: some View {
        Section("Arbeiten") {
            ForEach(arbeiten.filter { !$0.abgeschlossen }.sorted { $0.faelligAm < $1.faelligAm }) { arbeit in
                ArbeitZeile(arbeit: arbeit, jetzt: Date(), mitWofuer: false) {
                    do { try GartenDienst(kontext: kontext).abhaken(arbeit) } catch { fehler = true }
                }
            }
            Button { neu = true } label: { Label("Arbeit hinzufügen", systemImage: "plus") }
                .accessibilityIdentifier("arbeit-hinzufuegen")
                .sheet(isPresented: $neu) { ArbeitFormular(arbeit: nil, zuordnung: zuordnung) }
                .fehlerHinweis($fehler)
        }
    }
}
