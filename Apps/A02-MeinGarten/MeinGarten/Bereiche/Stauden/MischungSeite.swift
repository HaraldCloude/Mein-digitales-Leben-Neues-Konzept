// Mein Garten – eigene Staudenkombinationen entwerfen, Etappe MG11. Auf die Wunschliste kommt nur, was man auswählt.

import LifeDesign
import SwiftData
import SwiftUI

struct MischungListe: View {
    let neu: () -> Void
    @Query(sort: \Staudenmischung.name) private var mischungen: [Staudenmischung]

    var body: some View {
        if mischungen.isEmpty {
            LifeEmptyState("Noch keine Kombination", symbol: "paintpalette",
                           text: "Stelle Stauden zusammen, die zueinander und zum Platz passen. Die App zeigt Blüte, Höhen und Stückzahl. Dein Garten ändert sich dadurch nicht.") {
                Button("Neue Kombination", action: neu).buttonStyle(.bordered).accessibilityIdentifier("mischung-anlegen-leer")
            }
        } else {
            List(mischungen) { m in
                let w = m.werte
                NavigationLink(value: Ziel.mischung(m.kennung)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.name)
                        Text([anzahl(w.teile.count, "Pflanze", "Pflanzen"), w.flaeche.map { "\(Zahleneingabe.text($0)) m²" }, w.licht?.bezeichnung].compactMap(\.self).joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("mischung-\(m.name)")
            }
        }
    }
}

struct MischungFormular: View {
    @State var entwurf: MischungEntwurf
    var mischung: Staudenmischung?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Beet.name) private var beete: [Beet]

    var body: some View {
        FormularRahmen(titel: mischung == nil ? "Neue Kombination" : "Kombination bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf.werte, in: mischung)
        } inhalt: {
            Section {
                Picker("Idee", selection: Binding(get: { entwurf.idee }, set: { entwurf.waehlen(idee: $0) })) {
                    Text("Ohne Idee").tag("")
                    ForEach(Gestaltungsidee.alle) { Text($0.name).tag($0.id) }
                }
                .accessibilityIdentifier("wahl-idee")
                if let idee = Gestaltungsidee.alle.first(where: { $0.id == entwurf.idee }) { Text(idee.text).fixedSize(horizontal: false, vertical: true) }
            } footer: {
                Text("Eine Idee hilft beim Aussuchen. Sie ist keine fertige Pflanzenliste.")
            }
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Beet am Zaun").accessibilityIdentifier("feld-name")
                Picker("Beet", selection: Binding(get: { entwurf.beet }, set: { k in entwurf.waehlen(beet: beete.first { $0.kennung == k }) })) {
                    Text("Noch offen").tag(UUID?.none)
                    ForEach(beete.filter { !$0.ruht || $0.kennung == entwurf.beet }) { Text($0.nameMitGarten(true)).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("wahl-beet")
                EingabeZeile("Fläche in m²", text: $entwurf.flaeche, hinweis: "für die Stückzahl").accessibilityIdentifier("feld-flaeche").zahlenTastatur(mitKomma: true)
                if !entwurf.flaecheGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl über 0 ein oder lass das Feld leer.") }
            }
            Section("Standort") {
                Picker("Licht", selection: $entwurf.licht) {
                    Text("Keine Angabe").tag(Lichtbedarf?.none)
                    ForEach(Lichtbedarf.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                Picker("Boden", selection: $entwurf.wasser) {
                    Text("Keine Angabe").tag(Wasserbedarf?.none)
                    ForEach(Wasserbedarf.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                Picker("Blick aufs Beet", selection: $entwurf.rundum) {
                    Text("von vorn").tag(false)
                    Text("von allen Seiten").tag(true)
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
        .onAppear { if let beet = entwurf.beet, !beete.contains(where: { $0.kennung == beet }) { entwurf.beet = nil } }
    }
}

struct MischungSeite: View {
    @Query private var treffer: [Staudenmischung]

    init(kennung: UUID) { _treffer = Query(filter: #Predicate<Staudenmischung> { $0.kennung == kennung }) }

    var body: some View {
        if let mischung = treffer.first { MischungInhalt(mischung: mischung) } else { LifeEmptyState("Diese Kombination gibt es nicht mehr", symbol: "paintpalette") }
    }
}

private struct MischungInhalt: View {
    let mischung: Staudenmischung
    private enum Blatt: Identifiable {
        case bearbeiten, hinzufuegen, wuensche, teil(Mischungsteil)
        var id: String {
            switch self {
            case .bearbeiten: "bearbeiten"
            case .hinzufuegen: "hinzufuegen"
            case .wuensche: "wuensche"
            case .teil(let t): t.id.uuidString
            }
        }
    }

    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @Query private var beete: [Beet]
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var kopiert = false
    @State private var fehler = false

    var body: some View {
        let w = mischung.werte, bibliothek = Bibliothek(eigene: eigene)
        List {
            angaben(w)
            pflanzen(w, bibliothek)
            if !w.teile.isEmpty {
                let steckbriefe = w.teile.map { $0.steckbrief(in: bibliothek) }
                let hinweise = hinweise(w, steckbriefe)
                if !hinweise.isEmpty {
                    Section("Hinweise") { ForEach(hinweise, id: \.self) { LifeNotice(.info, $0) } }
                }
                Section("Blüte") { BluehUebersicht(kalender: Bluehkalender(zeilen(w, steckbriefe))) }
                hoehen(w, bibliothek)
                farben(w, steckbriefe)
            }
            if !w.notiz.isEmpty { Section("Notiz") { Text(w.notiz) } }
            Section {
                Button("Auf die Wunschliste …") { blatt = .wuensche }.disabled(w.teile.isEmpty).accessibilityIdentifier("mischung-wuenschen")
                Button("Kopie zum Ausprobieren anlegen") { versuche { try $0.kopieren(mischung); kopiert = true } }.accessibilityIdentifier("mischung-kopieren")
                Button("Kombination löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("mischung-loeschen")
            }
        }
        .navigationTitle(mischung.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bearbeiten: MischungFormular(entwurf: MischungEntwurf(w), mischung: mischung)
            case .hinzufuegen: StaudeHinzufuegen(mischung: mischung)
            case .wuensche: WunschAuswahl(werte: w)
            case .teil(let t): TeilFormular(mischung: mischung, teil: t)
            }
        }
        .alert("Kopie angelegt", isPresented: $kopiert) { Button("OK", role: .cancel) {} } message: { Text("Du findest sie unter „Gestaltung“. Das Original bleibt, wie es ist.") }
        .confirmationDialog("„\(mischung.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { versuche { try $0.loeschen(mischung); schliessen() } }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Deine Pflanzen und Wünsche bleiben erhalten.") }
        .fehlerHinweis($fehler)
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }

    private func angaben(_ w: Mischungswerte) -> some View {
        Section {
            if let idee = w.gestaltungsidee { Text(idee.text).fixedSize(horizontal: false, vertical: true) }
            if let beet = beete.first(where: { $0.kennung == w.beet }) {
                NavigationLink(value: Ziel.beet(beet.kennung)) { LabeledContent("Beet", value: beet.name) }
            }
            LabeledContent("Fläche", value: w.flaeche.map { "\(Zahleneingabe.text($0)) m²" } ?? "keine Angabe")
            LabeledContent("Standort", value: [w.licht?.bezeichnung, w.wasser?.bezeichnung].compactMap(\.self).joined(separator: ", ").nilWennLeer ?? "keine Angabe")
        } header: { Text(w.gestaltungsidee?.name ?? "Angaben") }
    }

    private func pflanzen(_ w: Mischungswerte, _ bibliothek: Bibliothek) -> some View {
        Section {
            ForEach(Gestaltungsrolle.allCases) { rolle in
                ForEach(w.teile.filter { $0.rolle == rolle }) { t in
                    let r = t.rechnung(flaeche: w.flaeche, t.steckbrief(in: bibliothek))
                    Button { blatt = .teil(t) } label: {
                        MengenZeile {
                            Text(t.name)
                            Text(rolle.bezeichnung).font(.subheadline).foregroundStyle(.secondary)
                            Text(r.text).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        } rechts: { Text(r.stueck.map { "\($0) Stück" } ?? "offen") }
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("teil-\(t.name)")
                }
            }
            Button { blatt = .hinzufuegen } label: { Label("Pflanze hinzufügen", systemImage: "plus") }.accessibilityIdentifier("staude-hinzufuegen")
        } header: {
            Text("Pflanzen")
        } footer: {
            if !w.teile.isEmpty {
                let z = w.stueckzahl(in: bibliothek)
                Text("Zusammen \(z.summe) Stück" + (z.fehlt > 0 ? ", bei \(z.fehlt) fehlen noch Angaben" : "") + ". Das ist eine Schätzung: Ränder, Wege und die Größe der gekauften Pflanzen sind nicht berücksichtigt.")
            }
        }
    }

    private func hinweise(_ w: Mischungswerte, _ steckbriefe: [Steckbrief?]) -> [String] {
        var h: [String] = []
        let s = steckbriefe.compactMap(\.self)
        func liste(_ namen: [String]) -> String { namen.formatted(.list(type: .and).locale(Locale(identifier: "de_DE"))) }
        if w.teile.contains(where: { $0.anteil != nil }), abs(w.anteile - 100) > 0.5 {
            h.append("Die Anteile ergeben zusammen \(Zahleneingabe.text(w.anteile)) % der Fläche, nicht 100 %.")
        }
        if let licht = w.licht {
            let anders = s.filter { $0.licht != nil && $0.licht != licht }
            if !anders.isEmpty { h.append("Anderes Licht als „\(licht.bezeichnung)“: " + liste(anders.map { "\($0.name) (\($0.licht?.bezeichnung ?? ""))" }) + ".") }
        }
        if let wasser = w.wasser {
            let anders = s.filter { $0.wasser != nil && $0.wasser != wasser }
            if !anders.isEmpty { h.append("Anderer Boden als „\(wasser.bezeichnung)“: " + liste(anders.map { "\($0.name) (\($0.wasser?.bezeichnung ?? ""))" }) + ".") }
        }
        let offen = zip(w.teile, steckbriefe).filter { (w.licht != nil && $0.1?.licht == nil) || (w.wasser != nil && $0.1?.wasser == nil) }.map(\.0.name)
        if !offen.isEmpty { h.append("Ob der Standort passt, ist nicht bekannt bei: \(liste(offen)).") }
        let giftig = s.filter { Giftliste.eintrag(fuer: $0.botanisch) != nil }
        if !giftig.isEmpty { h.append("Auf der amtlichen Liste giftiger Pflanzen: \(liste(giftig.map(\.name))).") }
        return h
    }

    private func zeilen(_ w: Mischungswerte, _ steckbriefe: [Steckbrief?]) -> [Bluehzeile] {
        var gesehen: Set<String> = []
        return zip(w.teile, steckbriefe).map { t, s in s.map(Bluehzeile.init) ?? Bluehzeile(id: t.name.lowercased(), name: t.name) }.filter { gesehen.insert($0.id).inserted }
    }

    private func hoehen(_ w: Mischungswerte, _ bibliothek: Bibliothek) -> some View {
        let h = w.hoehen(in: bibliothek)
        return Section {
            ForEach(Array(h.bekannt.enumerated()), id: \.offset) { _, e in LabeledContent(e.name, value: e.hoehe.text) }
            if !h.unbekannt.isEmpty { Text("Höhe unbekannt: \(h.unbekannt.joined(separator: ", "))").foregroundStyle(.secondary) }
        } header: {
            Text(w.rundum ? "Höhen, vom Rand zur Mitte" : "Höhen, von vorn nach hinten")
        } footer: {
            Text("Das ist nur ein Vorschlag. Einzelne hohe, lockere Stauden dürfen auch weiter vorn stehen.")
        }
    }

    private func farben(_ w: Mischungswerte, _ steckbriefe: [Steckbrief?]) -> some View {
        let s = steckbriefe.compactMap(\.self)
        return Section("Farben und Winter") {
            ForEach(Bluetenfarbe.allCases) { f in
                let namen = s.filter { $0.bluetenfarben?.contains(f) == true }.map(\.name)
                if !namen.isEmpty {
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: "circle.fill").foregroundStyle(f.farbe).overlay { Image(systemName: "circle").foregroundStyle(.secondary) }.accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(f.bezeichnung)
                            Text(namen.joined(separator: ", ")).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            let gruen = s.filter { [.immergruen, .wintergruen].contains($0.laub) }.map(\.name)
            LabeledContent("Grün im Winter", value: gruen.isEmpty ? "nichts bekannt" : gruen.joined(separator: ", "))
            ForEach(s.filter { $0.winterbild != nil }) { LabeledContent("\($0.name) im Winter", value: $0.winterbild ?? "") }
        }
    }
}

extension String {
    var nilWennLeer: String? { isEmpty ? nil : self }
}

// MARK: - Pflanzen der Kombination

private struct StaudeHinzufuegen: View {
    let mischung: Staudenmischung
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @State private var suchtext = ""
    @State private var gewaehlt: Mischungsteil?

    /// Idee und Standort der Kombination zusammen.
    private var suche: Staudensuche {
        let w = mischung.werte
        var s = w.gestaltungsidee?.suche ?? Staudensuche()
        if let licht = w.licht { s.licht = [licht] }
        if let wasser = w.wasser { s.wasser = [wasser] }
        return s
    }

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene), suche = suche, schon = Set(mischung.werte.teile.map(\.steckbrief))
        // Wer sucht, findet jede Pflanze, zum Beispiel auch Kräuter oder Sträucher.
        let sucht = !suchtext.trimmingCharacters(in: .whitespaces).isEmpty
        let auswahl = bibliothek.alle.filter { !schon.contains($0.id) && (sucht ? $0.passt(zu: suchtext) : $0.gruppe == .stauden) }
        NavigationStack {
            List {
                gruppe(suche.leer ? "Stauden" : "Passt zu Idee und Standort", auswahl.filter { suche.urteil($0) == .passt })
                gruppe("Vielleicht, Angaben fehlen", auswahl.filter { suche.urteil($0) == .teilsUnbekannt })
                gruppe("Passt nicht zu allem", auswahl.filter { suche.urteil($0) == .passtNicht })
            }
            .overlay { if auswahl.isEmpty { ContentUnavailableView.search(text: suchtext) } }
            .searchable(text: $suchtext, placement: .immerSichtbar, prompt: "Alle Pflanzen durchsuchen")
            .navigationTitle("Pflanze hinzufügen")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() }.accessibilityIdentifier("blatt-schliessen") } }
            .sheet(item: $gewaehlt) { TeilFormular(mischung: mischung, teil: $0) { schliessen() } }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }

    @ViewBuilder
    private func gruppe(_ titel: String, _ liste: [Steckbrief]) -> some View {
        if !liste.isEmpty {
            Section(titel) {
                ForEach(liste) { s in
                    Button { gewaehlt = Mischungsteil(name: s.name, steckbrief: s.id) } label: {
                        StaudenZeile(steckbrief: s).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wahl-\(s.name)")
                }
            }
        }
    }
}

private struct TeilFormular: View {
    let mischung: Staudenmischung
    private let teil: Mischungsteil
    private let nachSichern: () -> Void
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var eigene: [EigenerSteckbrief]
    @State private var entwurf: TeilEntwurf
    @State private var fehler = false

    init(mischung: Staudenmischung, teil: Mischungsteil, nachSichern: @escaping () -> Void = {}) {
        (self.mischung, self.teil, self.nachSichern) = (mischung, teil, nachSichern)
        _entwurf = State(initialValue: TeilEntwurf(teil))
    }

    private var vorhanden: Bool { mischung.werte.teile.contains { $0.id == teil.id } }

    var body: some View {
        let steckbrief = teil.steckbrief(in: Bibliothek(eigene: eigene))
        FormularRahmen(titel: teil.name, gueltig: entwurf.gueltig) {
            var w = mischung.werte
            if let i = w.teile.firstIndex(where: { $0.id == teil.id }) { w.teile[i] = entwurf.werte } else { w.teile.append(entwurf.werte) }
            try GartenDienst(kontext: kontext).sichern(w, in: mischung)
            nachSichern()
        } inhalt: {
            Section {
                Picker("Aufgabe", selection: $entwurf.rolle) { ForEach(Gestaltungsrolle.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-rolle")
            } footer: {
                Text("\(entwurf.rolle.bezeichnung): \(entwurf.rolle.erklaerung)")
            }
            Section {
                Toggle("Feste Stückzahl", isOn: $entwurf.fest).accessibilityIdentifier("schalter-fest")
                if entwurf.fest {
                    EingabeZeile("Stück", text: $entwurf.stueck).accessibilityIdentifier("feld-stueck").zahlenTastatur(mitKomma: false)
                    if !entwurf.stueck.isEmpty && !entwurf.stueckGueltig { LifeNotice(.warnung, "Bitte gib eine ganze Zahl ab 1 ein.") }
                } else {
                    EingabeZeile("Anteil in %", text: $entwurf.anteil, hinweis: "z. B. 30").accessibilityIdentifier("feld-anteil").zahlenTastatur(mitKomma: true)
                    if !entwurf.anteilGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl bis 100 ein.") }
                    EingabeZeile("Stück je m²", text: $entwurf.dichte, hinweis: steckbrief?.dichteAngenommen.map { Zahleneingabe.text($0.wert) } ?? "z. B. 6")
                        .accessibilityIdentifier("feld-dichte").zahlenTastatur(mitKomma: true)
                    if !entwurf.dichteGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl bis 100 ein.") }
                }
            } header: {
                Text("Stückzahl")
            } footer: {
                if entwurf.gueltig {
                    let r = entwurf.werte.rechnung(flaeche: mischung.werte.flaeche, steckbrief)
                    Text(entwurf.fest ? "Für einzelne Pflanzen, die zwischen den anderen stehen." : r.text)
                }
            }
            if vorhanden {
                Section {
                    Button("Aus der Kombination nehmen", role: .destructive) {
                        var w = mischung.werte
                        w.teile.removeAll { $0.id == teil.id }
                        do {
                            try GartenDienst(kontext: kontext).sichern(w, in: mischung)
                            schliessen()
                        } catch { fehler = true }
                    }
                    .accessibilityIdentifier("teil-entfernen")
                }
            }
        }
        .fehlerHinweis($fehler)
    }
}

/// Auswahl vor der Übernahme; nichts geht ohne Bestätigung auf die Liste.
private struct WunschAuswahl: View {
    let werte: Mischungswerte
    @Environment(\.modelContext) private var kontext
    @Query private var eigene: [EigenerSteckbrief]
    @Query private var wuensche: [Pflanzenwunsch]
    @State private var gewaehlt: Set<UUID>?

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let schon = Set(werte.teile.filter { t in wuensche.contains { !$0.steckbrief.isEmpty && $0.steckbrief == t.steckbrief } }.map(\.id))
        let auswahl = gewaehlt ?? Set(werte.teile.map(\.id)).subtracting(schon)
        FormularRahmen(titel: "Auf die Wunschliste", gueltig: !auswahl.isEmpty) {
            try GartenDienst(kontext: kontext).aufDieWunschliste(werte.teile.filter { auswahl.contains($0.id) }, aus: werte, bibliothek)
        } inhalt: {
            Section {
                ForEach(werte.teile) { t in
                    let stueck = t.rechnung(flaeche: werte.flaeche, t.steckbrief(in: bibliothek)).stueck
                    Toggle(isOn: Binding(get: { auswahl.contains(t.id) }, set: { gewaehlt = $0 ? auswahl.union([t.id]) : auswahl.subtracting([t.id]) })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.name)
                            Text([stueck.map { "\($0) Stück" } ?? "Stückzahl offen, zählt als 1", schon.contains(t.id) ? "steht schon auf der Liste" : nil].compactMap(\.self).joined(separator: " · "))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("wunsch-wahl-\(t.name)")
                }
            } footer: {
                Text("Bestand und Pflanzplan bleiben, wie sie sind. Die Wunschliste findest du unter „Pflanzen“.")
            }
        }
    }
}
