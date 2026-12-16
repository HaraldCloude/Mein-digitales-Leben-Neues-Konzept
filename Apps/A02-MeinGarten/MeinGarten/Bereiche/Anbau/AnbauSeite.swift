// Mein Garten – ein Eintrag im Anbauplan, seine Eingabe und die Übersicht je Beet, Etappe MG8.

import LifeDesign
import SwiftData
import SwiftUI

/// Hinweise zur Fruchtfolge und zu Nachbarn; gleich in Formular, Eintrag und Beet.
struct WiederholungHinweis: View {
    let wiederholung: Anbauberatung.Wiederholung

    var body: some View { LifeNotice(wiederholung.zuFrueh ? .warnung : .info, wiederholung.text) }
}

struct NachbarZeile: View {
    let n: Anbauberatung.Nachbarschaft

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(n.namen)
                Text(n.urteil.bezeichnung + (n.eigen ? " (eigene Angabe)" : "")).font(.subheadline).foregroundStyle(.secondary)
                if let hinweis = n.hinweis { Text(hinweis).font(.subheadline).foregroundStyle(.secondary) }
            }
        } icon: {
            Image(systemName: n.urteil.symbol)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Steht unter jeder Aussage zur Mischkultur.
let mischkulturHinweis = "Mischkultur beruht meist auf Überlieferung und ist kaum wissenschaftlich geprüft. Nimm es als Anregung, nicht als Regel."

struct AnbauFormular: View {
    @State var entwurf: AnbauEntwurf
    var anbau: Anbau?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query private var eigene: [EigenerSteckbrief]

    private var waehlbar: [Beet] { beete.filter { !$0.ruht || $0.kennung == entwurf.beet } }

    var body: some View {
        FormularRahmen(titel: anbau == nil ? "Anbau eintragen" : "Anbau bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: anbau)
        } inhalt: {
            let mehrere = Set(waehlbar.map { $0.garten?.kennung }).count > 1
            Section {
                EingabeZeile("Pflanze", text: $entwurf.name, hinweis: "z. B. Möhre").accessibilityIdentifier("feld-name")
                EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig").accessibilityIdentifier("feld-sorte")
                SteckbriefWahl(auswahl: $entwurf.steckbrief, name: entwurf.name)
            }
            Section {
                Picker("Beet", selection: $entwurf.beet) {
                    Text("Bitte wählen").tag(UUID?.none)
                    ForEach(waehlbar) { Text($0.nameMitGarten(mehrere)).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("wahl-beet")
                DatePicker("Im Beet ab", selection: $entwurf.beginn, displayedComponents: .date)
                Toggle("Ende angeben", isOn: $entwurf.mitEnde).accessibilityIdentifier("schalter-ende")
                if entwurf.mitEnde { DatePicker("Im Beet bis", selection: $entwurf.ende, displayedComponents: .date) }
                if !entwurf.endeGueltig { LifeNotice(.warnung, "Das Ende liegt vor dem Beginn.") }
                Picker("Stand", selection: $entwurf.stand) { ForEach(Anbaustand.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-stand")
                EingabeZeile("Anzahl", text: $entwurf.anzahl, hinweis: "freiwillig").accessibilityIdentifier("feld-anzahl").zahlenTastatur(mitKomma: false)
                if !entwurf.anzahlGueltig { LifeNotice(.warnung, "Bitte gib eine ganze Zahl ab 1 ein oder lass das Feld leer.") }
            } footer: {
                Text("Frühere Jahre trägst du genauso ein, mit dem Stand „Beendet“.")
            }
            hinweise
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
        .onAppear { if entwurf.beet == nil, waehlbar.count == 1 { entwurf.beet = waehlbar[0].kennung } }
    }

    @ViewBuilder
    private var hinweise: some View {
        let beratung = Anbauberatung(bibliothek: Bibliothek(eigene: eigene))
        let steckbrief = beratung.bibliothek[entwurf.steckbrief] ?? beratung.bibliothek.finde(entwurf.name)
        if let steckbrief, [.geplant, .angebaut].contains(entwurf.stand), let beet = beete.first(where: { $0.kennung == entwurf.beet }) {
            let zeit = Anbauberatung.zeithinweis(steckbrief, beginn: entwurf.beginn)
            let vorher = beratung.wiederholung(steckbrief, jahr: Calendar.current.component(.year, from: entwurf.beginn), in: beet, ohne: anbau?.kennung)
            let kultur = Anbauberatung.Kultur(id: anbau?.kennung ?? UUID(), name: entwurf.name, steckbrief: steckbrief, beginn: entwurf.beginn,
                                              ende: entwurf.mitEnde ? max(entwurf.ende, entwurf.beginn) : nil, offen: true)
            let nachbarn = beratung.nachbarschaften(von: kultur, in: beet)
            if zeit != nil || vorher != nil || !nachbarn.isEmpty {
                Section {
                    if let zeit { LifeNotice(.info, zeit) }
                    if let vorher { WiederholungHinweis(wiederholung: vorher) }
                    ForEach(nachbarn) { NachbarZeile(n: $0) }
                } header: {
                    Text("Hinweise")
                } footer: {
                    Text("Du kannst trotzdem sichern." + (nachbarn.isEmpty ? "" : " " + mischkulturHinweis))
                }
            }
        }
    }
}

struct AnbauSeite: View {
    @Query private var treffer: [Anbau]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Anbau> { $0.kennung == kennung })
    }

    var body: some View {
        if let anbau = treffer.first {
            AnbauInhalt(anbau: anbau)
        } else {
            LifeEmptyState("Diesen Eintrag gibt es nicht mehr", symbol: "calendar")
        }
    }
}

private struct AnbauInhalt: View {
    let anbau: Anbau
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @State private var bearbeitet = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let beratung = Anbauberatung(bibliothek: Bibliothek(eigene: eigene))
        let steckbrief = anbau.steckbrief(in: beratung.bibliothek)
        List {
            Section("Angaben") {
                LabeledContent("Stand", value: anbau.anbaustand.bezeichnung)
                LabeledContent("Beet", value: anbau.anzeigebeet.isEmpty ? "ohne Beet" : anbau.anzeigebeet)
                LabeledContent("Im Beet", value: "\(anbau.zeitraum) (\(String(anbau.jahr)))")
                if !anbau.sorte.isEmpty { LabeledContent("Sorte", value: anbau.sorte) }
                if let anzahl = anbau.anzahl { LabeledContent("Anzahl", value: String(anzahl)) }
                if let steckbrief {
                    NavigationLink(value: Ziel.steckbrief(steckbrief.id)) { LabeledContent("Steckbrief", value: steckbrief.name) }
                }
                if let pflanze = anbau.pflanze {
                    NavigationLink(value: Ziel.pflanze(pflanze.kennung)) { LabeledContent("Pflanze", value: pflanze.name) }
                        .accessibilityIdentifier("zur-pflanze")
                }
            }
            if let beet = anbau.beet, [.geplant, .angebaut].contains(anbau.anbaustand),
               let vorher = beratung.wiederholung(steckbrief, jahr: anbau.jahr, in: beet, ohne: anbau.kennung) {
                Section { WiederholungHinweis(wiederholung: vorher) }
            }
            if let beet = anbau.beet {
                Section {
                    NavigationLink("Fruchtfolge und Nachbarn im Beet", value: Ziel.beetAnbau(beet.kennung)).accessibilityIdentifier("zur-fruchtfolge")
                }
            }
            if !anbau.notiz.isEmpty { Section("Notiz") { Text(anbau.notiz) } }
            Section {
                if anbau.pflanze == nil, anbau.beet != nil, [.geplant, .angebaut].contains(anbau.anbaustand) {
                    Button("Als Pflanze in den Garten eintragen") { versuche { try $0.pflanzen(anbau) } }.accessibilityIdentifier("anbau-pflanzen")
                }
                Button("Eintrag löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("anbau-loeschen")
            }
        }
        .navigationTitle(anbau.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(isPresented: $bearbeitet) { AnbauFormular(entwurf: AnbauEntwurf(anbau), anbau: anbau) }
        .confirmationDialog("„\(anbau.name)“ aus dem Anbauplan löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(anbau); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der Eintrag fehlt dann auch in der Fruchtfolge. Deine Pflanze im Garten bleibt. Ist etwas nicht gewachsen, wähle lieber den Stand „Ausgefallen“.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Fruchtfolge über vier Jahre und Nachbarn in einem Beet.
struct BeetAnbauSeite: View {
    @Query private var treffer: [Beet]
    @Query private var eigene: [EigenerSteckbrief]
    @State private var neu = false

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Beet> { $0.kennung == kennung })
    }

    var body: some View {
        if let beet = treffer.first {
            inhalt(beet)
        } else {
            LifeEmptyState("Dieses Beet gibt es nicht mehr", symbol: "square.split.2x2")
        }
    }

    private func inhalt(_ beet: Beet) -> some View {
        let beratung = Anbauberatung(bibliothek: Bibliothek(eigene: eigene))
        let nachbarn = beratung.nachbarschaften(in: beet)
        return List {
            ForEach(beratung.fruchtfolge(in: beet), id: \.jahr) { eintrag in
                Section(String(eintrag.jahr)) {
                    if eintrag.kulturen.isEmpty { Text("Nichts eingetragen").foregroundStyle(.secondary) }
                    ForEach(eintrag.kulturen) { kultur(beet, $0, eintrag.jahr, beratung) }
                }
            }
            Section {
                Button { neu = true } label: { Label("Anbau eintragen", systemImage: "plus") }.accessibilityIdentifier("anbau-im-beet")
            } footer: {
                Text("Die Fruchtfolge zeigt deinen Anbauplan und Gemüse und Kräuter mit Pflanzdatum in diesem Beet. Wechselt die Pflanzenfamilie, haben es Krankheiten und Schädlinge im Boden schwerer.")
            }
            Section {
                if nachbarn.isEmpty { Text("Für die Pflanzen, die jetzt oder bald hier stehen, gibt es keine Aussage.").foregroundStyle(.secondary) }
                ForEach(nachbarn) { NachbarZeile(n: $0) }
            } header: {
                Text("Nachbarn im Beet")
            } footer: {
                Text(mischkulturHinweis + " Quelle vor allem: Wikipedia (englisch), List of companion plants (CC BY-SA 4.0).")
            }
        }
        .navigationTitle(beet.name)
        .sheet(isPresented: $neu) { AnbauFormular(entwurf: AnbauEntwurf(beet: beet.kennung)) }
    }

    private func kultur(_ beet: Beet, _ k: Anbauberatung.Kultur, _ jahr: Int, _ beratung: Anbauberatung) -> some View {
        let heute = Calendar.current.component(.year, from: Date())
        let vorher = jahr >= heute ? beratung.wiederholung(k.steckbrief, jahr: jahr, in: beet, ohne: k.id) : nil
        return VStack(alignment: .leading, spacing: 6) {
            MengenZeile {
                Text(k.name)
            } rechts: {
                Text(k.steckbrief.flatMap { $0.familieDeutsch ?? $0.familie } ?? "Familie unbekannt").font(.subheadline).foregroundStyle(.secondary)
            }
            if let vorher { WiederholungHinweis(wiederholung: vorher) }
        }
    }
}

/// Zeile im Beet: führt zu Plan, Fruchtfolge und Nachbarn.
struct BeetAnbauAbschnitt: View {
    let beet: Beet
    @Query private var eigene: [EigenerSteckbrief]

    var body: some View {
        let beratung = Anbauberatung(bibliothek: Bibliothek(eigene: eigene))
        let schlechte = beratung.nachbarschaften(in: beet).filter { $0.urteil == .schlecht }
        Section("Anbau") {
            ForEach((beet.anbauten ?? []).filter { [.geplant, .angebaut].contains($0.anbaustand) }.sorted { $0.beginn < $1.beginn }) { AnbauLink(anbau: $0) }
            NavigationLink(value: Ziel.beetAnbau(beet.kennung)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fruchtfolge und Nachbarn")
                    if !schlechte.isEmpty {
                        Text("Keine guten Nachbarn: \(schlechte.map(\.namen).joined(separator: "; "))").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .accessibilityIdentifier("beet-fruchtfolge")
        }
    }
}
