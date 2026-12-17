// Mein Garten – Objektbibliothek, Objekt bearbeiten, Liste, Ebenen und Flächen des Gartenplans, Etappe MG10.

import LifeDesign
import SwiftData
import SwiftUI

/// Rahmen für Blätter, die nichts zu sichern haben.
private struct BlattRahmen<Inhalt: View>: View {
    let titel: String
    var schliessenText = "Fertig"
    @ViewBuilder let inhalt: Inhalt
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        NavigationStack {
            inhalt
                .navigationTitle(titel)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(schliessenText) { schliessen() }.accessibilityIdentifier("blatt-schliessen") }
                }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 500)
        #endif
    }
}

// MARK: - Objekt einfügen

struct ObjektBibliothek: View {
    let garten: Garten
    let einfuegen: (Planwerte) -> Void
    let zeichnen: (Objektart) -> Void
    @Environment(\.dismiss) private var schliessen
    @State private var suchtext = ""
    @State private var selbst = false

    var body: some View {
        let mitte = Planpunkt((garten.planBreite ?? 0) / 2, (garten.planTiefe ?? 0) / 2)
        let beete = garten.aktiveBeete.filter { $0.planobjekt == nil }
        BlattRahmen(titel: "Objekt einfügen", schliessenText: "Abbrechen") {
            List {
                if !beete.isEmpty, suchtext.isEmpty {
                    Section {
                        ForEach(beete) { beet in
                            Button { schliessen(); einfuegen(werte(beet, mitte)) } label: {
                                zeile(beet.name, beet.groesse.map { "\(Zahleneingabe.text($0)) m²" } ?? "Größe unbekannt", Objektart.fuer(beet).farbe)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("plan-beet-\(beet.name)")
                        }
                    } header: {
                        Text("Deine Beete")
                    } footer: {
                        Text("Breite und Länge schätzt die App aus der eingetragenen Größe. Bitte passe sie danach an.")
                    }
                }
                Section {
                    Picker("Einfügen als", selection: $selbst) {
                        Text("Fertige Form").tag(false)
                        Text("Selbst zeichnen").tag(true)
                    }
                    .accessibilityIdentifier("wahl-zeichnen")
                } footer: {
                    Text(selbst ? "Du tippst danach im Plan die Ecken oder die Punkte einer Linie an." : "Das Objekt erscheint in der Mitte des Plans mit üblichen Startmaßen. Verschieben und anpassen kannst du es danach.")
                }
                ForEach(Objektgruppe.allCases) { gruppe in
                    let arten = Objektart.alle.filter { $0.gruppe == gruppe && $0.passt(zu: suchtext) }
                    if !arten.isEmpty {
                        Section(gruppe.rawValue) {
                            ForEach(arten) { art in
                                Button {
                                    schliessen()
                                    if selbst { zeichnen(art) } else { einfuegen(Planwerte(art, bei: mitte)) }
                                } label: { zeile(art.name, "", art.farbe) }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("art-\(art.id)")
                            }
                        }
                    }
                }
            }
            .searchable(text: $suchtext, placement: .immerSichtbar, prompt: "z. B. Baum, Weg, Teich")
        }
    }

    private func werte(_ beet: Beet, _ mitte: Planpunkt) -> Planwerte {
        var w = Planwerte(Objektart.fuer(beet), bei: mitte)
        let vorschlag = BeetmassEntwurf.vorschlag(groesse: beet.groesse)
        (w.umriss.breite, w.umriss.tiefe, w.name, w.beet) = (vorschlag.breite, vorschlag.tiefe, beet.name, beet.kennung)
        return w
    }

    private func zeile(_ titel: String, _ zusatz: String, _ farbe: Planfarbe) -> some View {
        HStack {
            RoundedRectangle(cornerRadius: 4).fill(farbe.farbe.opacity(0.4)).stroke(farbe.farbe).frame(width: 22, height: 22).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titel)
                if !zusatz.isEmpty { Text(zusatz).font(.subheadline).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Objekt bearbeiten

struct ObjektFormular: View {
    let ebenen: [Planebene]
    let sichern: (Planwerte) -> Void
    @State private var entwurf: ObjektEntwurf

    init(werte: Planwerte, ebenen: [Planebene], plan: CGSize, sichern: @escaping (Planwerte) -> Void) {
        (self.ebenen, self.sichern) = (ebenen, sichern)
        _entwurf = State(initialValue: ObjektEntwurf(werte))
    }

    var body: some View {
        let linie = entwurf.form == .linie, fest = entwurf.gesperrt
        FormularRahmen(titel: entwurf.vorher.bezeichnung, gueltig: entwurf.gueltig) {
            if let neu = entwurf.werte() { sichern(neu) }
        } inhalt: {
            Section {
                Toggle("Gesperrt", isOn: $entwurf.gesperrt).accessibilityIdentifier("schalter-gesperrt")
                if entwurf.vorher.beet == nil {
                    EingabeZeile(entwurf.art == "text" ? "Text" : "Name", text: $entwurf.name, hinweis: entwurf.vorher.objektart.name).accessibilityIdentifier("feld-name")
                    Picker("Art", selection: $entwurf.art) {
                        // Aus einer Fläche wird keine Linie und umgekehrt.
                        ForEach(Objektart.alle.filter { ($0.form == .linie) == linie || $0.id == entwurf.art }) { Text($0.name).tag($0.id) }
                    }
                    .accessibilityIdentifier("wahl-art")
                }
            } footer: {
                Text(fest ? "Gesperrte Objekte lassen sich nicht verschieben. Zum Ändern der Maße bitte entsperren."
                     : entwurf.vorher.beet != nil ? "Name und Pflanzen änderst du beim Beet." : "")
            }
            Section("Maße und Lage") {
                if [.rechteck, .ellipse].contains(entwurf.form) {
                    Picker("Form", selection: $entwurf.form) { ForEach([Planform.rechteck, .ellipse]) { Text($0.bezeichnung).tag($0) } }.accessibilityIdentifier("wahl-form")
                }
                feld(linie ? "Dicke in m" : "Breite in m", $entwurf.breite, "feld-breite")
                feld("Länge in m", $entwurf.tiefe, "feld-laenge")
                feld("Drehung in Grad", $entwurf.drehung, "feld-drehung")
                if !entwurf.masseGueltig { LifeNotice(.warnung, "Maße gehen von 0,02 bis 500 m, die Drehung von −360 bis 360 Grad.") }
                feld("Abstand von links in m", $entwurf.links, "feld-links")
                feld("Abstand von oben in m", $entwurf.oben, "feld-oben")
                if !entwurf.lageGueltig { LifeNotice(.warnung, "Bitte gib für die Lage Zahlen ein.") }
            }
            .disabled(fest)
            Section {
                EingabeZeile("Höhe in m", text: $entwurf.hoehe, hinweis: "freiwillig").zahlenTastatur(mitKomma: true)
                if !entwurf.hoeheGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl von 0 bis 100 ein oder lass das Feld leer.") }
                EingabeZeile("Material", text: $entwurf.material, hinweis: "freiwillig")
                Picker("Farbe", selection: $entwurf.farbe) {
                    Text("Wie die Art").tag(Planfarbe?.none)
                    ForEach(Planfarbe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                Picker("Ebene", selection: $entwurf.ebene) { ForEach(ebenen) { Text($0.bezeichnung).tag($0.id) } }.accessibilityIdentifier("wahl-ebene")
            }
            Section {
                Picker("Maße sind", selection: $entwurf.herkunft) { ForEach(Planherkunft.allCases) { Text($0.bezeichnung).tag($0) } }
                EingabeZeile("Genauigkeit ± cm", text: $entwurf.genauigkeit, hinweis: "freiwillig").zahlenTastatur(mitKomma: true)
                if !entwurf.genauigkeitGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl von 0 bis 1000 ein oder lass das Feld leer.") }
            } footer: {
                Text("Der Plan ist keine amtliche Vermessung und sagt nichts über rechtliche Grenzen.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
        .onChange(of: entwurf.art) { alt, neu in
            // Die Ebene wandert mit, solange sie nicht von Hand gewählt ist.
            if entwurf.ebene == Objektart.mit(alt).ebene.rawValue { entwurf.ebene = Objektart.mit(neu).ebene.rawValue }
        }
    }

    private func feld(_ titel: String, _ text: Binding<String>, _ kennung: String) -> some View {
        EingabeZeile(titel, text: text).accessibilityIdentifier(kennung).zahlenTastatur(mitKomma: true)
    }
}

// MARK: - Alle Objekte

struct ObjektListe: View {
    let objekte: [Planwerte]
    let ebenen: [Planebene]
    let waehlen: (Planwerte) -> Void
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        BlattRahmen(titel: "Alle Objekte") {
            List {
                ForEach(ebenen.reversed()) { ebene in
                    let hier = objekte.filter { $0.ebene == ebene.id }
                    if !hier.isEmpty {
                        Section(ebene.bezeichnung + (ebene.sichtbar ? "" : " (ausgeblendet)")) {
                            ForEach(hier) { o in
                                Button { schliessen(); waehlen(o) } label: {
                                    let r = o.umriss.rahmen
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(o.bezeichnung)
                                        Text("\(o.umriss.masse) · \(Zahleneingabe.text(r.minX)) m von links, \(Zahleneingabe.text(r.minY)) m von oben · \(o.herkunft.bezeichnung)")
                                            .font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("liste-\(o.bezeichnung)")
                            }
                        }
                    }
                }
            }
            .overlay { if objekte.isEmpty { LifeEmptyState("Noch keine Objekte", symbol: "map") } }
        }
    }
}

// MARK: - Ebenen

struct EbenenListe: View {
    let garten: Garten
    @Environment(\.modelContext) private var kontext
    @State private var neu = ""
    @State private var fehler = false

    var body: some View {
        let ebenen = garten.ebenen
        let zahl = Dictionary(grouping: garten.planwerte, by: \.ebene).mapValues(\.count)
        BlattRahmen(titel: "Ebenen") {
            List {
                Section {
                    ForEach(ebenen.reversed()) { e in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(e.bezeichnung)
                            Text(anzahl(zahl[e.id] ?? 0, "Objekt", "Objekte")).font(.subheadline).foregroundStyle(.secondary)
                            Toggle("Sichtbar", isOn: bindung(e, \.sichtbar)).accessibilityLabel("\(e.bezeichnung) sichtbar").accessibilityIdentifier("sichtbar-\(e.bezeichnung)").frame(minHeight: 40)
                            Toggle("Gesperrt", isOn: bindung(e, \.gesperrt)).accessibilityLabel("\(e.bezeichnung) gesperrt").accessibilityIdentifier("gesperrt-\(e.bezeichnung)").frame(minHeight: 40)
                        }
                        .modifier(EbeneLoeschen(ebene: e) { versuche { try $0.ebeneLoeschen(e, in: garten) } })
                    }
                    .onMove { von, nach in
                        var liste = Array(ebenen.reversed())
                        liste.move(fromOffsets: von, toOffset: nach)
                        sichern(liste.reversed())
                    }
                } footer: {
                    Text("Oben in der Liste heißt vorne im Plan. Ausblenden löscht nichts. Auf gesperrten Ebenen lässt sich nichts verändern.")
                }
                Section("Eigene Ebene") {
                    EingabeZeile("Name", text: $neu, hinweis: "z. B. Beleuchtung").accessibilityIdentifier("feld-ebene")
                    Button("Ebene hinzufügen") {
                        sichern(ebenen + [Planebene(id: UUID().uuidString, name: sauber(neu))])
                        neu = ""
                    }
                    .disabled(sauber(neu).isEmpty)
                    .accessibilityIdentifier("ebene-hinzufuegen")
                }
            }
            #if os(iOS)
            .toolbar { EditButton() }
            #endif
            .fehlerHinweis($fehler)
        }
    }

    private func bindung(_ e: Planebene, _ feld: WritableKeyPath<Planebene, Bool>) -> Binding<Bool> {
        Binding { garten.ebenen.first { $0.id == e.id }?[keyPath: feld] ?? e[keyPath: feld] } set: { wert in
            var liste = garten.ebenen
            guard let i = liste.firstIndex(where: { $0.id == e.id }) else { return }
            liste[i][keyPath: feld] = wert
            sichern(liste)
        }
    }

    private func sichern(_ ebenen: [Planebene]) { versuche { try $0.sichern(ebenen, in: garten) } }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// Nur eigene Ebenen lassen sich löschen.
private struct EbeneLoeschen: ViewModifier {
    let ebene: Planebene
    let aktion: () -> Void

    func body(content: Content) -> some View {
        if ebene.eigen { content.loeschbar("Ebene „\(ebene.name)“ löschen", aktion) } else { content }
    }
}

// MARK: - Flächen

struct FlaechenUebersicht: View {
    let garten: Garten
    let groesse: CGSize
    @Environment(\.modelContext) private var kontext
    @State private var fehler = false

    private func text(_ wert: Double) -> String { "\(Zahleneingabe.text(wert)) m²" }

    var body: some View {
        let objekte = garten.planwerte
        let bilanz = Flaechenbilanz(objekte, plan: groesse)
        let beete = objekte.compactMap { o in o.beet.flatMap { k in (garten.beete ?? []).first { $0.kennung == k } }.map { (beet: $0, flaeche: o.umriss.flaeche, herkunft: o.herkunft) } }
        BlattRahmen(titel: "Flächen") {
            List {
                Section {
                    LabeledContent(bilanz.mitGrenze ? "Grundstück" : "Ganzer Plan", value: text(bilanz.gesamt)).accessibilityIdentifier("flaeche-gesamt")
                    ForEach(bilanz.zeilen) { LabeledContent($0.art.rawValue, value: text($0.flaeche)) }
                    LabeledContent("Nicht eingeteilt", value: text(bilanz.frei)).accessibilityIdentifier("flaeche-frei")
                } footer: {
                    Text("Aus der Zeichnung berechnet, waagrecht gemessen. Bäume, Zäune und Leitungen zählen nicht mit."
                        + (bilanz.ueberlappt > 0.005 ? " \(text(bilanz.ueberlappt)) liegen übereinander und sind bei „Nicht eingeteilt“ nur einmal abgezogen." : ""))
                }
                if Flaechenbilanz.weichtAb(bilanz.gesamt, garten.groesse) || garten.groesse == nil {
                    Section("Garten") {
                        Text(garten.groesse.map { "Beim Garten stehen \(text($0)), gezeichnet sind \(text(bilanz.gesamt))." } ?? "Beim Garten steht noch keine Größe.")
                        Button("\(text(bilanz.gesamt)) beim Garten eintragen") { versuche { try $0.groesseUebernehmen(bilanz.gesamt, fuer: garten) } }
                            .accessibilityIdentifier("garten-groesse")
                    }
                }
                if !beete.isEmpty {
                    Section {
                        ForEach(beete, id: \.beet.kennung) { b in
                            VStack(alignment: .leading, spacing: 2) {
                                LabeledContent(b.beet.name, value: text(b.flaeche))
                                Text(b.herkunft.bezeichnung).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                            if b.beet.groesse == nil || Flaechenbilanz.weichtAb(b.flaeche, b.beet.groesse) {
                                Text(b.beet.groesse.map { "Beim Beet stehen \(text($0))." } ?? "Beim Beet steht noch keine Größe.").font(.subheadline)
                                Button("\(text(b.flaeche)) beim Beet eintragen") { versuche { try $0.groesseUebernehmen(b.flaeche, fuer: b.beet) } }
                                    .accessibilityIdentifier("beet-groesse-\(b.beet.name)")
                            }
                        }
                    } header: {
                        Text("Beete")
                    } footer: {
                        Text("Die App gleicht die Größen nicht von allein ab.")
                    }
                }
            }
            .fehlerHinweis($fehler)
        }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}
