// Mein Garten – „Stauden“: Blühkalender, Standort und Gestaltung (Modulkonzept M02.06), Etappe MG11.

import LifeDesign
import SwiftData
import SwiftUI

struct StaudenAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case bluete = "Blüte", standort = "Standort", gestaltung = "Gestaltung"
        var id: String { rawValue }
    }

    @State private var teil = Teil.bluete
    @State private var neu = false

    var body: some View {
        Group {
            switch teil {
            case .bluete: BluehkalenderListe()
            case .standort: StandortListe()
            case .gestaltung: MischungListe { neu = true }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaBar(edge: .top, spacing: 0) {
            Picker("Ansicht", selection: $teil) { ForEach(Teil.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("stauden-teil")
        }
        .navigationTitle("Stauden")
        #if os(iOS)
        // Ein großer Titel lag auf dem iPad halb unter dem Umschalter; Apples Prüfung meldete ihn als Text ohne Element.
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if teil == .gestaltung {
                ToolbarItem(placement: .primaryAction) {
                    Button { neu = true } label: { Label("Neue Kombination", systemImage: "plus") }.accessibilityIdentifier("mischung-anlegen")
                }
            }
        }
        .sheet(isPresented: $neu) { MischungFormular(entwurf: MischungEntwurf()) }
    }
}

// MARK: - Zwölf Monate

/// Zwölf Felder mit Monatsbuchstaben. Für VoiceOver und bei sehr großer Schrift steht alles im Text daneben.
struct Monatsstreifen: View {
    let monate: Set<Int>
    var farben: [Bluetenfarbe] = []
    /// Statt der Buchstabenreihe allein: eine Zahl je Monat darüber.
    var zahlen: [Int]?
    @Environment(\.dynamicTypeSize) private var schrift

    var body: some View {
        if !schrift.isAccessibilitySize {
            HStack(spacing: 2) {
                ForEach(1...12, id: \.self) { m in
                    let blueht = monate.contains(m)
                    VStack(spacing: 2) {
                        if let zahlen { Text(String(zahlen[m - 1])).font(.caption.weight(.semibold)).monospacedDigit() }
                        Text(Monatsspanne.namen[m - 1].prefix(1))
                            .font(.caption2)
                            .foregroundStyle(blueht ? .primary : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 3)
                            .background { if blueht { RoundedRectangle(cornerRadius: 4).fill(fuellung) } }
                            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(.secondary.opacity(blueht ? 0.6 : 0.2)) }
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // Nicht verstecken: Apples Prüfung meldet sonst sichtbaren Text ohne Element (iPad).
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(beschreibung)
        }
    }

    private var beschreibung: String {
        if let zahlen { return "Je Monat: " + (1...12).map { "\(Monatsspanne.namen[$0 - 1]) \(zahlen[$0 - 1])" }.joined(separator: ", ") }
        let liste = (1...12).filter(monate.contains).map { Monatsspanne.namen[$0 - 1] }
        return liste.isEmpty ? "Keine Blüte bekannt" : "Blüht im " + liste.formatted(.list(type: .and).locale(Locale(identifier: "de_DE")))
    }

    private var fuellung: AnyShapeStyle {
        farben.isEmpty ? AnyShapeStyle(.tint.opacity(0.35))
            : AnyShapeStyle(LinearGradient(colors: farben.prefix(2).map { $0 == .weiss ? .gray.opacity(0.25) : $0.farbe.opacity(0.45) }, startPoint: .top, endPoint: .bottom))
    }
}

extension Bluetenfarbe {
    /// Nur zur Veranschaulichung; der Name steht immer dabei.
    var farbe: Color {
        switch self {
        case .weiss: Color(white: 1, opacity: 1)
        case .gelb: .yellow
        case .orange: .orange
        case .rot: .red
        case .rosa: .pink.opacity(0.7)
        case .purpur: Color(red: 0.75, green: 0.1, blue: 0.5)
        case .violett: .purple
        case .blau: .blue
        case .gruen: .green
        case .braun: .brown
        }
    }
}

struct BluehzeileAnsicht: View {
    let zeile: Bluehzeile
    var mitOrt = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(zeile.name)
            Text([zeile.zeit, Bluetenfarbe.text(zeile.farben), mitOrt && !zeile.orte.isEmpty ? zeile.orte.joined(separator: ", ") : nil].compactMap(\.self).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Monatsstreifen(monate: zeile.monate, farben: zeile.farben)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// Anzahl je Monat und Lücken; auf der Kalenderseite und in einer Kombination.
struct BluehUebersicht: View {
    let kalender: Bluehkalender

    var body: some View {
        let zahlen = kalender.jeMonat
        VStack(alignment: .leading, spacing: 8) {
            Monatsstreifen(monate: Set((1...12).filter { zahlen[$0 - 1] > 0 }), zahlen: zahlen)
            if let meiste = zahlen.max(), meiste > 1 {
                let monate = (1...12).filter { zahlen[$0 - 1] == meiste }.map { Monatsspanne.namen[$0 - 1] }
                Text("Am meisten blüht im \(monate.formatted(.list(type: .and).locale(Locale(identifier: "de_DE")))): \(meiste) Pflanzen.")
            }
            Text(kalender.lueckenText)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("blueh-uebersicht")
    }
}

private struct BluehkalenderListe: View {
    private enum Umfang: Hashable { case alles, garten(UUID), beet(UUID), bibliothek }

    @Query private var eigene: [EigenerSteckbrief]
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @Query(sort: \Garten.name) private var gaerten: [Garten]
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query(sort: \Bluehbeobachtung.beginn) private var beobachtungen: [Bluehbeobachtung]
    /// `nil` = noch nicht gewählt: der eigene Garten, wenn dort etwas wächst.
    @State private var gewaehlt: Umfang?
    /// `nil` = laut Steckbrief.
    @State private var jahr: Int?
    @State private var monat: Int?

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let aktive = pflanzen.filter { $0.pflanzenStatus == .aktiv && $0.beet?.ruht != true }
        let umfang = gewaehlt ?? (aktive.isEmpty ? .bibliothek : .alles)
        let kalender = Bluehkalender(zeilen(umfang, aktive, bibliothek))
        let treffer = kalender.bekannt.filter { z in monat.map(z.monate.contains) ?? true }
        let jahre = Set(beobachtungen.map(\.jahr)).sorted(by: >)
        List {
            Section {
                Picker("Zeige", selection: Binding(get: { umfang }, set: { gewaehlt = $0 })) {
                    Text("Meine Pflanzen").tag(Umfang.alles)
                    if gaerten.filter({ !$0.archiviert }).count > 1 {
                        ForEach(gaerten.filter { !$0.archiviert }) { Text($0.name).tag(Umfang.garten($0.kennung)) }
                    }
                    ForEach(beete.filter { !$0.ruht }) { Text($0.nameMitGarten(gaerten.count > 1)).tag(Umfang.beet($0.kennung)) }
                    Text("Alle Stauden der Bibliothek").tag(Umfang.bibliothek)
                }
                .accessibilityIdentifier("bluete-umfang")
                if !jahre.isEmpty, umfang != .bibliothek {
                    Picker("Blütezeit", selection: $jahr) {
                        Text("laut Steckbrief").tag(Int?.none)
                        ForEach(jahre, id: \.self) { Text("beobachtet \(String($0))").tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("bluete-jahr")
                }
                Picker("Monat", selection: $monat) {
                    Text("Ganzes Jahr").tag(Int?.none)
                    ForEach(1...12, id: \.self) { Text(Monatsspanne.namen[$0 - 1]).tag(Optional($0)) }
                }
                .accessibilityIdentifier("bluete-monat")
            } footer: {
                Text(jahr == nil || umfang == .bibliothek ? "Übliche Blütezeiten, je nach Wetter, Ort und Sorte früher oder später. Gemüse zählt hier nicht mit."
                    : "Nur, was du in diesem Jahr selbst eingetragen hast. Gemüse zählt hier nicht mit.")
            }
            if kalender.leer {
                Section { Text("Hier wächst noch keine Pflanze. Wähle oben „Alle Stauden der Bibliothek“, um dich umzusehen.") }
            } else {
                Section("Übersicht") { BluehUebersicht(kalender: kalender) }
                if !kalender.bekannt.isEmpty {
                    Section(monat.map { "Blüht im \(Monatsspanne.namen[$0 - 1])" } ?? "Nach Beginn der Blüte") {
                        if treffer.isEmpty { Text("In diesem Monat blüht nach den bekannten Angaben nichts.") }
                        ForEach(treffer) { zeile($0) }
                    }
                }
                weitere(jahr == nil || umfang == .bibliothek ? "Blütezeit unbekannt" : "Nicht beobachtet", kalender.unbekannt,
                        jahr == nil || umfang == .bibliothek ? "Du kannst die Blütezeit im Steckbrief eintragen." : "Auf der Seite einer Pflanze kannst du eintragen, wann sie blüht.")
                weitere("Farne, sie blühen nicht", kalender.farne, "")
            }
        }
        .onChange(of: jahre) { if let jahr, !jahre.contains(jahr) { self.jahr = nil } }
    }

    @ViewBuilder
    private func zeile(_ z: Bluehzeile) -> some View {
        if z.steckbrief.isEmpty {
            BluehzeileAnsicht(zeile: z)
        } else {
            NavigationLink(value: Ziel.steckbrief(z.steckbrief)) { BluehzeileAnsicht(zeile: z) }.accessibilityIdentifier("bluete-\(z.name)")
        }
    }

    @ViewBuilder
    private func weitere(_ titel: String, _ zeilen: [Bluehzeile], _ hinweis: String) -> some View {
        if !zeilen.isEmpty {
            Section {
                DisclosureGroup("\(titel) (\(zeilen.count))") {
                    ForEach(zeilen) { z in
                        if z.steckbrief.isEmpty { Text(z.name) } else { NavigationLink(z.name, value: Ziel.steckbrief(z.steckbrief)) }
                    }
                }
            } footer: { if !hinweis.isEmpty { Text(hinweis) } }
        }
    }

    private func zeilen(_ umfang: Umfang, _ aktive: [Pflanze], _ bibliothek: Bibliothek) -> [Bluehzeile] {
        switch umfang {
        case .bibliothek: bibliothek.alle.filter { $0.gruppe == .stauden }.map(Bluehzeile.init)
        case .alles: Bluehkalender.zeilen(aktive, bibliothek, jahr: jahr)
        case .garten(let k): Bluehkalender.zeilen(aktive.filter { $0.beet?.garten?.kennung == k }, bibliothek, jahr: jahr)
        case .beet(let k): Bluehkalender.zeilen(aktive.filter { $0.beet?.kennung == k }, bibliothek, jahr: jahr)
        }
    }
}

// MARK: - Beobachtete Blüte einer Pflanze

struct BluetenAbschnitt: View {
    let pflanze: Pflanze
    @Query private var eigene: [EigenerSteckbrief]
    @State private var neu = false
    @State private var bearbeitet: Bluehbeobachtung?

    var body: some View {
        let steckbrief = pflanze.steckbrief(in: Bibliothek(eigene: eigene))
        if steckbrief?.gruppe != .gemuese && steckbrief?.istFarn != true {
            Section {
                LabeledContent("Laut Steckbrief", value: steckbrief?.bluete?.text ?? "unbekannt")
                ForEach((pflanze.blueten ?? []).sorted { $0.beginn > $1.beginn }) { b in
                    Button { bearbeitet = b } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(String(b.jahr)): \(b.zeitraum)\(b.bluehtNoch() ? ", blüht noch" : "")")
                            if !b.notiz.isEmpty { Text(b.notiz).font(.subheadline).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("beobachtung-\(String(b.jahr))")
                }
                // Die Blätter hängen an einer Zeile: Am Abschnitt schlössen sie sich sofort wieder.
                Button("Blüte eintragen") { neu = true }
                    .accessibilityIdentifier("bluete-eintragen")
                    .sheet(isPresented: $neu) { BluehFormular(pflanze: pflanze, entwurf: BluehEntwurf()) }
                    .sheet(item: $bearbeitet) { BluehFormular(pflanze: pflanze, entwurf: BluehEntwurf($0), beobachtung: $0) }
            } header: {
                Text("Blüte")
            } footer: {
                Text("Deine Beobachtungen stehen getrennt vom Steckbrief und ändern ihn nicht.")
            }
        }
    }
}

private struct BluehFormular: View {
    let pflanze: Pflanze
    @State var entwurf: BluehEntwurf
    var beobachtung: Bluehbeobachtung?
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    var body: some View {
        FormularRahmen(titel: beobachtung == nil ? "Blüte eintragen" : "Blüte", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, bei: pflanze, in: beobachtung)
        } inhalt: {
            Section {
                DatePicker("Erste Blüte", selection: $entwurf.beginn, in: ...Date(), displayedComponents: .date)
                Toggle("Schon verblüht", isOn: $entwurf.verblueht).accessibilityIdentifier("schalter-verblueht")
                if entwurf.verblueht { DatePicker("Letzte Blüte", selection: $entwurf.ende, in: ...Date(), displayedComponents: .date) }
                if !entwurf.gueltig { LifeNotice(.warnung, "Die letzte Blüte muss nach der ersten liegen, höchstens ein Jahr später.") }
            } footer: {
                if !entwurf.verblueht { Text("Wenn sie verblüht ist, kannst du das Ende hier nachtragen.") }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
            if let beobachtung {
                Section {
                    Button("Beobachtung löschen", role: .destructive) {
                        do {
                            schliessen()
                            try GartenDienst(kontext: kontext).loeschen(beobachtung)
                        } catch { fehler = true }
                    }
                    .accessibilityIdentifier("beobachtung-loeschen")
                }
            }
        }
        .fehlerHinweis($fehler)
    }
}
