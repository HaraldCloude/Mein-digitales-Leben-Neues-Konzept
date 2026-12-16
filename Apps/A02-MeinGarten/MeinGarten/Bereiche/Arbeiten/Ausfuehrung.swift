// Mein Garten – Zeitmessung, Ausführung und ein Eintrag aus dem Verlauf, Etappe MG9.

import LifeDesign
import SwiftData
import SwiftUI

/// Stoppuhr einer Arbeit. Sie läuft weiter, auch wenn die App zu ist, und bucht nichts von allein.
struct ZeitAbschnitt: View {
    let arbeit: Gartenarbeit
    @Environment(\.modelContext) private var kontext
    @State private var fehler = false

    var body: some View {
        Section {
            if arbeit.gemesseneZeit {
                LabeledContent("Gemessen") {
                    if let seit = arbeit.zeitSeit {
                        Text(seit.addingTimeInterval(-arbeit.zeitGesammelt), style: .timer).monospacedDigit()
                    } else {
                        Text(Duration.seconds(arbeit.zeitGesammelt).formatted(.time(pattern: .hourMinuteSecond))).monospacedDigit()
                    }
                }
                .accessibilityIdentifier("zeit-gemessen")
            }
            if arbeit.zeitSeit == nil {
                Button { versuche { try $0.zeitStarten(arbeit) } } label: { Label(arbeit.gemesseneZeit ? "Weiter messen" : "Zeit messen", systemImage: "play") }
                    .accessibilityIdentifier("zeit-starten")
            } else {
                Button { versuche { try $0.zeitAnhalten(arbeit) } } label: { Label("Pause", systemImage: "pause") }.accessibilityIdentifier("zeit-pause")
            }
            if arbeit.gemesseneZeit {
                Button("Messung verwerfen", role: .destructive) { versuche { try $0.zeitVerwerfen(arbeit) } }.accessibilityIdentifier("zeit-verwerfen")
            }
        } header: {
            Text("Arbeitszeit")
        } footer: {
            if arbeit.gemesseneZeit { Text("Beim Abhaken schlägt die App diese Zeit vor. Du kannst sie ändern.") }
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ aktion: (GartenDienst) throws -> Void) {
        do { try aktion(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Was beim Erledigen wirklich war. Mit `eintrag` wird ein früherer Eintrag berichtigt.
struct AusfuehrungFormular: View {
    let arbeit: Gartenarbeit?
    let eintrag: Erledigung?
    @State private var entwurf: AusfuehrungEntwurf
    @Environment(\.modelContext) private var kontext

    init(arbeit: Gartenarbeit) {
        (self.arbeit, eintrag) = (arbeit, nil)
        _entwurf = State(initialValue: AusfuehrungEntwurf(arbeit))
    }

    init(eintrag: Erledigung) {
        (arbeit, self.eintrag) = (nil, eintrag)
        _entwurf = State(initialValue: AusfuehrungEntwurf(eintrag))
    }

    var body: some View {
        FormularRahmen(titel: eintrag == nil ? "Arbeit erledigt" : "Eintrag berichtigen", gueltig: entwurf.gueltig) {
            let dienst = GartenDienst(kontext: kontext)
            if let eintrag { try dienst.berichtigen(eintrag, entwurf) } else if let arbeit { try dienst.erledigen(arbeit, entwurf) }
        } inhalt: {
            if eintrag == nil {
                Section {
                    DatePicker("Erledigt am", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                    Toggle("Nur teilweise geschafft", isOn: $entwurf.teilweise).accessibilityIdentifier("schalter-teilweise")
                } footer: {
                    Text(entwurf.teilweise ? "Der Eintrag kommt in den Verlauf, die Arbeit bleibt fällig." : "Die Arbeit gilt danach als erledigt.")
                }
            }
            Section {
                MinutenZeile(titel: "Dauer in Minuten", text: $entwurf.minuten)
                Stepper(value: $entwurf.personen, in: 1...20) { LabeledContent("Personen", value: String(entwurf.personen)) }
            } footer: {
                Text("Dauer ohne Pausen. Ohne Angabe bleibt sie unbekannt.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
                    .accessibilityIdentifier("feld-notiz")
            }
        }
    }
}

struct ErledigungSeite: View {
    @Query private var treffer: [Erledigung]
    @State private var bearbeitet = false

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Erledigung> { $0.kennung == kennung })
    }

    var body: some View {
        if let e = treffer.first {
            List {
                Section("Angaben") {
                    LabeledContent("Erledigt am", value: e.erledigtAm.formatted(date: .long, time: .omitted))
                    LabeledContent("Umfang", value: e.teilweise ? "teilweise" : "ganz")
                    if let wofuer = e.wofuer { LabeledContent("Für", value: wofuer) }
                    if let art = e.arbeitsArt { LabeledContent("Art", value: art.bezeichnung) }
                }
                Section("Arbeitszeit") {
                    LabeledContent("Dauer", value: e.minuten.map(dauerText) ?? "unbekannt")
                    if let plan = e.geplanteMinuten { LabeledContent("Geschätzt", value: dauerText(plan)) }
                    if e.personen > 1 {
                        LabeledContent("Personen", value: String(e.personen))
                        if let alle = e.personenMinuten { LabeledContent("Zusammen", value: dauerText(alle)) }
                    }
                }
                if !e.notiz.isEmpty { Section("Notiz") { Text(e.notiz) } }
                Section {
                    if let arbeit = e.arbeit { NavigationLink("Zur Arbeit", value: Ziel.arbeit(arbeit.kennung)) }
                } footer: {
                    if let datum = e.geaendertAm { Text("Nachträglich geändert am \(datum.formatted(date: .long, time: .shortened)).") }
                }
            }
            .navigationTitle(e.titel)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten") }
            }
            .sheet(isPresented: $bearbeitet) { AusfuehrungFormular(eintrag: e) }
        } else {
            LifeEmptyState("Diesen Eintrag gibt es nicht mehr", symbol: "clock.arrow.circlepath")
        }
    }
}

/// Summe des laufenden Jahres im Verlauf.
struct ArbeitszeitAbschnitt: View {
    let verlauf: [Erledigung]

    var body: some View {
        let jahr = Calendar.current.component(.year, from: Date())
        let zeit = Arbeitszeit(verlauf.filter { Calendar.current.component(.year, from: $0.erledigtAm) == jahr })
        if zeit.mitDauer > 0 {
            Section {
                LabeledContent("Gesamt", value: dauerText(zeit.minuten))
                if zeit.personenMinuten != zeit.minuten { LabeledContent("Alle Personen zusammen", value: dauerText(zeit.personenMinuten)) }
                ForEach(zeit.jeArt.sorted { ($1.value, $0.key.rawValue) < ($0.value, $1.key.rawValue) }, id: \.key) { art, minuten in
                    LabeledContent(art.bezeichnung, value: dauerText(minuten))
                }
            } header: {
                Text("Arbeitszeit \(String(jahr))")
            } footer: {
                if zeit.mitDauer < zeit.erledigungen { Text("Bei \(zeit.mitDauer) von \(zeit.erledigungen) Einträgen steht eine Dauer. Die übrigen zählen nicht mit.") }
            }
        }
    }
}
