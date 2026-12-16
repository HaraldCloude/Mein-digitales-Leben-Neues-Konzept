// Mein Garten – Anzucht von der Aussaat bis zum Auspflanzen, Etappe MG8.

import LifeDesign
import SwiftData
import SwiftUI

struct AnzuchtListe: View {
    @Query(sort: [SortDescriptor(\Anzucht.gesaetAm, order: .reverse), SortDescriptor(\Anzucht.name)]) private var anzuchten: [Anzucht]
    let neu: () -> Void

    var body: some View {
        if anzuchten.isEmpty {
            LifeEmptyState("Noch keine Anzucht", symbol: "leaf",
                           text: "Ziehst du Pflanzen auf der Fensterbank oder im Frühbeet vor? Trage die Aussaat ein und halte fest, wie viel gekeimt ist.") {
                Button("Anzucht eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("anzucht-anlegen-leer")
            }
        } else {
            List {
                abschnitt("Läuft", anzuchten.filter(\.laeuft))
                abschnitt("Abgeschlossen", anzuchten.filter { !$0.laeuft })
            }
        }
    }

    @ViewBuilder
    private func abschnitt(_ titel: String, _ liste: [Anzucht]) -> some View {
        if !liste.isEmpty {
            Section(titel) {
                ForEach(liste) { a in
                    NavigationLink(value: Ziel.anzucht(a.kennung)) {
                        MengenZeile {
                            Text(a.sorte.isEmpty ? a.name : "\(a.name) \(a.sorte)")
                            Text("\(a.gesaet) gesät am \(a.gesaetAm.formatted(date: .abbreviated, time: .omitted))").font(.subheadline).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } rechts: {
                            Text(a.standText)
                            if let quote = a.keimquote { Text("\(quote) % gekeimt").font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                    .accessibilityIdentifier("anzucht-\(a.name)")
                }
            }
        }
    }
}

struct AnzuchtSeite: View {
    @Query private var treffer: [Anzucht]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Anzucht> { $0.kennung == kennung })
    }

    var body: some View {
        if let anzucht = treffer.first {
            AnzuchtInhalt(anzucht: anzucht)
        } else {
            LifeEmptyState("Diese Anzucht gibt es nicht mehr", symbol: "leaf")
        }
    }
}

private struct AnzuchtInhalt: View {
    private enum Blatt: String, Identifiable {
        case bearbeiten, stand, auspflanzen
        var id: String { rawValue }
    }

    let anzucht: Anzucht
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let steckbrief = anzucht.steckbrief(in: Bibliothek(eigene: eigene))
        List {
            Section("Aussaat") {
                LabeledContent("Gesät am", value: anzucht.gesaetAm.formatted(date: .long, time: .omitted))
                LabeledContent("Samen", value: String(anzucht.gesaet))
                if !anzucht.sorte.isEmpty { LabeledContent("Sorte", value: anzucht.sorte) }
                if !anzucht.ort.isEmpty { LabeledContent("Standort", value: anzucht.ort) }
                if let saatgut = anzucht.saatgut {
                    NavigationLink(value: Ziel.lager(saatgut.kennung)) { LabeledContent("Saatgut", value: saatgut.anzeigename) }
                } else if !anzucht.saatgutName.isEmpty {
                    LabeledContent("Saatgut", value: anzucht.saatgutName)
                }
                if let steckbrief {
                    NavigationLink(value: Ziel.steckbrief(steckbrief.id)) { LabeledContent("Steckbrief", value: steckbrief.name) }
                }
            }
            Section {
                LabeledContent("Gekeimt", value: anzucht.gekeimt.map { "\($0) von \(anzucht.gesaet)" } ?? "noch nicht eingetragen")
                if let quote = anzucht.keimquote { LabeledContent("Keimquote", value: "\(quote) %") }
                if let test = anzucht.saatgut?.tests.first { LabeledContent("Keimtest davor", value: "\(test.prozent) %") }
                if let datum = anzucht.pikiertAm { LabeledContent("Pikiert am", value: datum.formatted(date: .long, time: .omitted)) }
                if anzucht.verloren > 0 { LabeledContent("Verloren oder abgegeben", value: String(anzucht.verloren)) }
                if anzucht.ausgepflanzt > 0 { LabeledContent("Ausgepflanzt", value: String(anzucht.ausgepflanzt)) }
                if anzucht.gekeimt != nil { LabeledContent("Noch in der Anzucht", value: String(anzucht.uebrig)) }
                if !anzucht.beendet {
                    Button { blatt = .stand } label: { Label("Stand eintragen", systemImage: "square.and.pencil") }.accessibilityIdentifier("anzucht-stand")
                    Button { blatt = .auspflanzen } label: { Label("Auspflanzen", systemImage: "leaf") }
                        .disabled(anzucht.uebrig == 0)
                        .accessibilityIdentifier("anzucht-auspflanzen")
                }
            } header: {
                Text("Entwicklung")
            } footer: {
                if let zeit = steckbrief.flatMap({ Anbauangaben($0).text(.pflanzung) }) { Text("Übliche Zeit zum Auspflanzen: \(zeit).") }
            }
            if !anzucht.notiz.isEmpty { Section("Notiz") { Text(anzucht.notiz) } }
            Section {
                Button(anzucht.beendet ? "Wieder aufnehmen" : "Anzucht beenden") { versuche { try $0.beenden(anzucht, !anzucht.beendet) } }
                    .accessibilityIdentifier("anzucht-beenden")
                Button("Anzucht löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("anzucht-loeschen")
            }
        }
        .navigationTitle(anzucht.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: AnzuchtFormular(entwurf: AnzuchtEntwurf(anzucht), anzucht: anzucht)
            case .stand: AnzuchtstandFormular(anzucht: anzucht, entwurf: AnzuchtstandEntwurf(anzucht))
            case .auspflanzen: AuspflanzenFormular(anzucht: anzucht, entwurf: AuspflanzenEntwurf(anzucht))
            }
        }
        .confirmationDialog("Diese Anzucht löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(anzucht); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Schon ausgepflanzte Pflanzen und der Bestand an Saatgut bleiben, wie sie sind. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

struct AnzuchtFormular: View {
    @State var entwurf: AnzuchtEntwurf
    var anzucht: Anzucht?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Lagerartikel.name) private var artikel: [Lagerartikel]
    @Query private var eigene: [EigenerSteckbrief]

    var body: some View {
        let saatgut = artikel.filter { $0.lagergruppe == .saatgut && ($0.menge > 0 || $0.kennung == entwurf.saatgut) }
        let gewaehlt = saatgut.first { $0.kennung == entwurf.saatgut }
        let bestand = anzucht == nil ? gewaehlt?.menge : nil
        let bibliothek = Bibliothek(eigene: eigene)
        let steckbrief = bibliothek[entwurf.steckbrief] ?? bibliothek.finde(entwurf.name)
        FormularRahmen(titel: anzucht == nil ? "Anzucht eintragen" : "Anzucht bearbeiten", gueltig: entwurf.gueltig(bestand: bestand)) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: anzucht)
        } inhalt: {
            Section {
                EingabeZeile("Pflanze", text: $entwurf.name, hinweis: "z. B. Tomate").accessibilityIdentifier("feld-name")
                EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig").accessibilityIdentifier("feld-sorte")
                SteckbriefWahl(auswahl: $entwurf.steckbrief, name: entwurf.name)
            } footer: {
                if let zeit = steckbrief.flatMap({ Anbauangaben($0).text(.vorkultur) }) { Text("Übliche Zeit zum Vorziehen: \(zeit).") }
            }
            Section {
                EingabeZeile("Zahl der Samen", text: $entwurf.gesaet, hinweis: "z. B. 20").accessibilityIdentifier("feld-gesaet").zahlenTastatur(mitKomma: false)
                if !entwurf.gesaet.isEmpty && entwurf.gesaetGelesen == nil {
                    LifeNotice(.warnung, entwurf.gekeimt > 0 ? "Bitte gib mindestens \(entwurf.gekeimt) ein, so viele sind schon gekeimt." : "Bitte gib eine ganze Zahl ab 1 ein.")
                }
                DatePicker("Gesät am", selection: $entwurf.gesaetAm, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Standort", text: $entwurf.ort, hinweis: "z. B. Fensterbank").accessibilityIdentifier("feld-ort")
            }
            if !saatgut.isEmpty {
                Section {
                    Picker("Saatgut", selection: Binding(get: { entwurf.saatgut }, set: { k in entwurf.waehlen(artikel.first { $0.kennung == k }) })) {
                        Text("Keine Angabe").tag(UUID?.none)
                        ForEach(saatgut) { Text($0.anzeigename).tag(Optional($0.kennung)) }
                    }
                    .accessibilityIdentifier("wahl-saatgut")
                    if anzucht == nil, let gewaehlt {
                        EingabeZeile("Verbraucht in \(gewaehlt.mengeneinheit.bezeichnung)", text: $entwurf.verbrauch, hinweis: "freiwillig")
                            .accessibilityIdentifier("feld-verbrauch").zahlenTastatur(mitKomma: true)
                        if entwurf.verbrauchGelesen(bestand: bestand) == nil {
                            LifeNotice(.warnung, "Bitte gib eine Zahl über 0 und höchstens \(Zahleneingabe.text(gewaehlt.menge)) ein oder lass das Feld leer.")
                        }
                    }
                } header: {
                    Text("Aus dem Gartenbestand")
                } footer: {
                    if anzucht == nil { Text("Nur was du bei „Verbraucht“ einträgst, geht vom Bestand ab.") }
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

private struct AnzuchtstandFormular: View {
    let anzucht: Anzucht
    @State var entwurf: AnzuchtstandEntwurf
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Stand der Anzucht", gueltig: entwurf.werte != nil) {
            try GartenDienst(kontext: kontext).eintragen(entwurf, bei: anzucht)
        } inhalt: {
            Section {
                EingabeZeile("Gekeimt von \(entwurf.gesaet)", text: $entwurf.gekeimt, hinweis: "Anzahl").accessibilityIdentifier("feld-gekeimt").zahlenTastatur(mitKomma: false)
                DatePicker("Gekeimt am", selection: $entwurf.gekeimtAm, in: ...Date(), displayedComponents: .date)
                Toggle("Pikiert", isOn: $entwurf.pikiert).accessibilityIdentifier("schalter-pikiert")
                if entwurf.pikiert { DatePicker("Pikiert am", selection: $entwurf.pikiertAm, in: ...Date(), displayedComponents: .date) }
                EingabeZeile("Verloren oder abgegeben", text: $entwurf.verloren, hinweis: "insgesamt").accessibilityIdentifier("feld-verloren").zahlenTastatur(mitKomma: false)
            } footer: {
                Text("„Pikiert“ heißt: in größere Töpfe gesetzt. Bei den Verlusten zählt die Summe seit der Keimung.")
            }
            if !entwurf.gekeimt.isEmpty && entwurf.werte == nil {
                LifeNotice(.warnung, "Die Zahlen passen nicht zusammen. Es können nicht mehr keimen, als du gesät hast, und nicht mehr verloren oder ausgepflanzt sein, als gekeimt sind.")
            }
        }
    }
}

private struct AuspflanzenFormular: View {
    let anzucht: Anzucht
    @State var entwurf: AuspflanzenEntwurf
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query private var eigene: [EigenerSteckbrief]

    var body: some View {
        let offen = beete.filter { !$0.ruht }
        let mehrere = Set(offen.map { $0.garten?.kennung }).count > 1
        let gueltig = entwurf.gelesen(uebrig: anzucht.uebrig) != nil
        FormularRahmen(titel: "Auspflanzen", gueltig: gueltig) {
            try GartenDienst(kontext: kontext).auspflanzen(entwurf, aus: anzucht)
        } inhalt: {
            Section {
                EingabeZeile("Anzahl", text: $entwurf.anzahl).accessibilityIdentifier("feld-anzahl").zahlenTastatur(mitKomma: false)
                if !gueltig { LifeNotice(.warnung, "Bitte gib eine ganze Zahl von 1 bis \(anzucht.uebrig) ein.") }
                Picker("Beet", selection: $entwurf.beet) {
                    Text("Ohne Beet").tag(UUID?.none)
                    ForEach(offen) { Text($0.nameMitGarten(mehrere)).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("wahl-beet")
                DatePicker("Gepflanzt am", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
            } footer: {
                Text("Die App legt dafür eine Pflanze im Bereich „Pflanzen“ an.")
            }
            hinweise
        }
    }

    @ViewBuilder
    private var hinweise: some View {
        let beratung = Anbauberatung(bibliothek: Bibliothek(eigene: eigene))
        if let beet = beete.first(where: { $0.kennung == entwurf.beet }), let steckbrief = anzucht.steckbrief(in: beratung.bibliothek) {
            let vorher = beratung.wiederholung(steckbrief, jahr: Calendar.current.component(.year, from: entwurf.datum), in: beet)
            let nachbarn = beratung.nachbarschaften(von: .init(id: anzucht.kennung, name: anzucht.name, steckbrief: steckbrief, beginn: entwurf.datum, ende: nil, offen: true), in: beet)
            if vorher != nil || !nachbarn.isEmpty {
                Section {
                    if let vorher { WiederholungHinweis(wiederholung: vorher) }
                    ForEach(nachbarn) { NachbarZeile(n: $0) }
                } header: {
                    Text("Hinweise")
                } footer: {
                    if !nachbarn.isEmpty { Text(mischkulturHinweis) }
                }
            }
        }
    }
}
