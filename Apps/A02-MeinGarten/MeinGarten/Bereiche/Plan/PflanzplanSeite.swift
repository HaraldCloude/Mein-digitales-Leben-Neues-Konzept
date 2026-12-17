// Mein Garten – Pflanzplan eines Beetes: Plätze setzen, Reihen berechnen, Abstände prüfen (Modulkonzept M02.03), Etappe MG10.

import LifeDesign
import SwiftData
import SwiftUI

struct PflanzplanSeite: View {
    @Query private var treffer: [Beet]

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Beet> { $0.kennung == kennung })
    }

    var body: some View {
        if let beet = treffer.first {
            if let umriss = beet.planobjekt?.werte.umriss { PflanzplanInhalt(beet: beet, umriss: umriss) } else { BeetMasse(beet: beet) }
        } else {
            LifeEmptyState("Dieses Beet gibt es nicht mehr", symbol: "square.split.2x2")
        }
    }
}

/// Ohne Maße kein Pflanzplan. Die Maße gehören zum Gartenplan und stehen nur dort.
private struct BeetMasse: View {
    let beet: Beet
    @State private var entwurf = BeetmassEntwurf()
    @State private var fehler = false
    @Environment(\.modelContext) private var kontext

    var body: some View {
        Form {
            Section {
                Picker("Form", selection: $entwurf.form) { ForEach([Planform.rechteck, .ellipse]) { Text($0.bezeichnung).tag($0) } }
                EingabeZeile("Breite in m", text: $entwurf.breite, hinweis: "z. B. 1,2").accessibilityIdentifier("feld-breite").zahlenTastatur(mitKomma: true)
                EingabeZeile("Länge in m", text: $entwurf.tiefe, hinweis: "z. B. 2").accessibilityIdentifier("feld-laenge").zahlenTastatur(mitKomma: true)
                Picker("Maße sind", selection: $entwurf.herkunft) { ForEach(Planherkunft.allCases) { Text($0.bezeichnung).tag($0) } }
            } header: {
                Text("Maße des Beetes")
            } footer: {
                Text("Für den Pflanzplan braucht die App die Maße." + (beet.groesse.map { " Eingetragen sind \(Zahleneingabe.text($0)) m²." } ?? "")
                    + " Sie gelten auch im Gartenplan; dort kannst du das Beet auch frei zeichnen.")
            }
            Button("Weiter") {
                guard let umriss = entwurf.umriss else { return }
                do { try GartenDienst(kontext: kontext).masseEintragen(umriss, herkunft: entwurf.herkunft, fuer: beet) } catch { fehler = true }
            }
            .disabled(entwurf.umriss == nil)
            .accessibilityIdentifier("masse-sichern")
        }
        .formStyle(.grouped)
        .navigationTitle("Pflanzplan")
        .fehlerHinweis($fehler)
    }
}

/// Ein einzelner Platz in einer Gruppe.
private struct Platz: Equatable {
    var gruppe: UUID
    var nummer: Int
}

private struct PflanzplanInhalt: View {
    let beet: Beet
    let umriss: Umriss
    @Environment(\.modelContext) private var kontext
    @Query private var eigene: [EigenerSteckbrief]
    @State private var jahr = Calendar.current.component(.year, from: Date())
    @State private var ausschnitt = Ausschnitt()
    @State private var verlauf = Planverlauf<Pflanzwerte>()
    @State private var auswahl: Platz?
    @State private var gezogen: Pflanzwerte?
    /// Nächstes Tippen setzt eine weitere Pflanze dieser Gruppe.
    @State private var setzt: UUID?
    @State private var neu = false
    @State private var bearbeitet: Pflanzwerte?
    @State private var fehler = false

    static let farben: [Color] = [.green, .orange, .purple, .blue, .red, .brown, .teal, .pink]

    /// Beetmitte = Nullpunkt der Plätze; die Zeichenfläche beginnt oben links.
    private var welt: CGSize { CGSize(width: umriss.breite * 100, height: umriss.tiefe * 100) }
    private var versatz: CGAffineTransform { CGAffineTransform(translationX: welt.width / 2, y: welt.height / 2) }

    var body: some View {
        let alle = beet.pflanzwerte
        let gruppen = alle.filter { $0.gilt(jahr) }.map { $0.id == gezogen?.id ? gezogen! : $0 }
        let bibliothek = Bibliothek(eigene: eigene)
        VStack(spacing: 0) {
            Zeichenflaeche(welt: welt, einheit: "cm", ausschnitt: $ausschnitt) { k, a in
                zeichnen(gruppen, &k, a)
            } greifbar: { p, spielraum in
                setzt == nil && auswahl != nil && treffer(p, spielraum, gruppen) == auswahl
            } tippen: { p, spielraum in
                getippt(p, spielraum, gruppen)
            } ziehen: { strecke, fertig in
                ziehen(strecke, fertig, alle)
            } elemente: { a in
                ForEach(gruppen) { g in
                    if !g.plaetze.isEmpty {
                        PlanElement(titel: "\(g.bezeichnung), \(anzahl(g.plaetze.count, "Platz", "Plätze"))", rahmen: bereich(g).applying(a.transformation),
                                    gewaehlt: g.id == auswahl?.gruppe) { auswahl = Platz(gruppe: g.id, nummer: 0) }
                    }
                }
            }
            .frame(minHeight: 180)
            .background(.background)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("pflanz-zeichnung")
            .overlay(alignment: .bottomTrailing) { ZoomKnoepfe(ausschnitt: $ausschnitt).padding(8) }
            Divider()
            List {
                if setzt != nil || auswahl != nil { auswahlAbschnitt(gruppen) }
                pflanzenAbschnitt(gruppen)
                hinweise(gruppen, bibliothek)
            }
        }
        .navigationTitle("Pflanzplan")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { werkzeuge(alle) }
        .sheet(isPresented: $neu) {
            PflanzgruppeFormular(beet: beet, umriss: umriss, jahr: jahr, gruppen: gruppen, vorher: nil) { w in
                merken(Aenderung(vorher: [], nachher: [w]))
                auswahl = w.plaetze.count == 1 ? Platz(gruppe: w.id, nummer: 0) : nil
            }
        }
        .sheet(item: $bearbeitet) { alt in
            PflanzgruppeFormular(beet: beet, umriss: umriss, jahr: jahr, gruppen: gruppen, vorher: alt) { merken(Aenderung(vorher: [alt], nachher: [$0])) }
        }
        .fehlerHinweis($fehler)
    }

    @ToolbarContentBuilder
    private func werkzeuge(_ alle: [Pflanzwerte]) -> some ToolbarContent {
        let heute = Calendar.current.component(.year, from: Date())
        ToolbarItemGroup {
            Button { schritt { $0.zurueck() } } label: { Label("Rückgängig", systemImage: "arrow.uturn.backward") }
                .disabled(verlauf.getan.isEmpty).accessibilityIdentifier("plan-zurueck").keyboardShortcut("z")
            Button { schritt { $0.wiederholen() } } label: { Label("Wiederholen", systemImage: "arrow.uturn.forward") }
                .disabled(verlauf.zurueckgenommen.isEmpty).accessibilityIdentifier("plan-wiederholen").keyboardShortcut("z", modifiers: [.command, .shift])
            Menu {
                Picker("Jahr", selection: $jahr) {
                    ForEach(Set(alle.map(\.jahr) + (heute - 1...heute + 3)).filter { $0 > 0 }.sorted(), id: \.self) { Text(String($0)).tag($0) }
                }
            } label: { Text(String(jahr)) }
                .accessibilityLabel("Jahr \(String(jahr))")
                .accessibilityIdentifier("wahl-jahr")
        }
        ToolbarItem(placement: .primaryAction) {
            Button { neu = true } label: { Label("Pflanzen setzen", systemImage: "plus") }.accessibilityIdentifier("pflanzen-setzen")
        }
    }

    // MARK: Liste

    @ViewBuilder
    private func auswahlAbschnitt(_ gruppen: [Pflanzwerte]) -> some View {
        if let g = gruppen.first(where: { $0.id == setzt }) {
            Section {
                Text("Tippe im Beet an, wohin „\(g.bezeichnung)“ soll.").accessibilityIdentifier("setzen-hinweis")
                Button("Fertig") { setzt = nil }.accessibilityIdentifier("setzen-fertig")
            }
        } else if let a = auswahl, let g = gruppen.first(where: { $0.id == a.gruppe }), g.plaetze.indices.contains(a.nummer) {
            let p = g.plaetze[a.nummer]
            Section("Ausgewählter Platz") {
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.bezeichnung)
                    Text("\(Zahleneingabe.text((p.x + welt.width / 2).rounded())) cm von links, \(Zahleneingabe.text((p.y + welt.height / 2).rounded())) cm von oben")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("platz-angaben")
                HStack(spacing: 0) {
                    ForEach([("links", "arrow.left", -5.0, 0.0), ("oben", "arrow.up", 0, -5), ("unten", "arrow.down", 0, 5), ("rechts", "arrow.right", 5, 0)], id: \.0) { r in
                        SymbolKnopf(titel: "Platz 5 cm nach \(r.0)", symbol: r.1, kennung: "schieben-\(r.0)") {
                            var w = g
                            w.plaetze[a.nummer] = begrenzt(Planpunkt(p.x + r.2, p.y + r.3))
                            merken(Aenderung(vorher: [g], nachher: [w]))
                        }
                    }
                }
                Button("Diesen Platz entfernen", role: .destructive) {
                    var w = g
                    w.plaetze.remove(at: a.nummer)
                    auswahl = nil
                    merken(Aenderung(vorher: [g], nachher: w.plaetze.isEmpty ? [] : [w]))
                }
                .accessibilityIdentifier("platz-entfernen")
            }
        }
    }

    private func pflanzenAbschnitt(_ gruppen: [Pflanzwerte]) -> some View {
        Section {
            ForEach(Array(gruppen.enumerated()), id: \.element.id) { i, g in
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: "circle.fill").foregroundStyle(Self.farben[i % Self.farben.count]).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(g.bezeichnung)
                        Text([anzahl(g.plaetze.count, "Platz", "Plätze"), g.abstand.map { "\(Zahleneingabe.text($0)) cm Abstand" } ?? "Abstand unbekannt",
                              g.mehrjaehrig ? "mehrjährig seit \(g.jahr)" : nil].compactMap(\.self).joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("gruppe-\(g.name)")
                    Spacer()
                    Menu {
                        Button { bearbeitet = g } label: { Label("Bearbeiten", systemImage: "pencil") }.accessibilityIdentifier("gruppe-bearbeiten")
                        Button { (setzt, auswahl) = (g.id, nil) } label: { Label("Weitere Plätze antippen", systemImage: "hand.tap") }.accessibilityIdentifier("gruppe-weitere")
                        Button(role: .destructive) { auswahl = nil; merken(Aenderung(vorher: [g], nachher: [])) } label: { Label("Aus dem Plan nehmen", systemImage: "trash") }
                            .accessibilityIdentifier("gruppe-loeschen")
                    } label: {
                        Image(systemName: "ellipsis.circle").font(.title3).frame(minWidth: 44, minHeight: 44).contentShape(.rect).accessibilityLabel("Aktionen für \(g.bezeichnung)")
                    }
                    .accessibilityIdentifier("aktionen-\(g.name)")
                }
            }
            Button { neu = true } label: { Label("Pflanzen setzen", systemImage: "plus") }.accessibilityIdentifier("pflanzen-setzen-liste")
        } header: {
            Text("Geplant für \(String(jahr))")
        } footer: {
            Text("Der Plan ändert deinen Pflanzenbestand und den Anbauplan nicht.")
        }
    }

    @ViewBuilder
    private func hinweise(_ gruppen: [Pflanzwerte], _ bibliothek: Bibliothek) -> some View {
        let pruefung = Pflanzpruefung(gruppen, in: umriss)
        let nachbarn = nachbarschaften(gruppen, bibliothek)
        if !pruefung.leer || !nachbarn.isEmpty {
            Section {
                ForEach(pruefung.zuEng) { LifeNotice(.warnung, $0.text).accessibilityIdentifier("hinweis-eng") }
                if !pruefung.ausserhalb.isEmpty { LifeNotice(.warnung, "Plätze außerhalb des Beetes: \(pruefung.ausserhalb.joined(separator: ", ")).") }
                if !pruefung.ohneAbstand.isEmpty { LifeNotice(.info, "Ohne Abstand nicht geprüft: \(pruefung.ohneAbstand.joined(separator: ", ")).") }
                ForEach(nachbarn) { NachbarZeile(n: $0) }
            } header: {
                Text("Hinweise")
            } footer: {
                if !nachbarn.isEmpty { Text(mischkulturHinweis) }
            }
        }
    }

    private func nachbarschaften(_ gruppen: [Pflanzwerte], _ bibliothek: Bibliothek) -> [Anbauberatung.Nachbarschaft] {
        let briefe = gruppen.filter { !$0.plaetze.isEmpty }.compactMap { $0.steckbrief(in: bibliothek) }
            .reduce(into: [Steckbrief]()) { liste, s in if !liste.contains(where: { $0.id == s.id }) { liste.append(s) } }
        return briefe.indices.flatMap { i in briefe[(i + 1)...].compactMap { Anbauberatung.nachbarn(briefe[i], $0) } }
            .sorted { ($0.urteil, $0.namen) < ($1.urteil, $1.namen) }
    }

    // MARK: Zeichnen

    private func zeichnen(_ gruppen: [Pflanzwerte], _ k: inout GraphicsContext, _ a: Abbildung) {
        let verschiebung = versatz
        let beetPfad = Path(umriss.eigenerPfad).applying(CGAffineTransform(scaleX: 100, y: 100)).applying(verschiebung).applying(a.transformation)
        k.fill(beetPfad, with: .color(.brown.opacity(0.16)))
        k.stroke(beetPfad, with: .color(.brown), lineWidth: 2)
        for (i, g) in gruppen.enumerated() {
            let farbe = Self.farben[i % Self.farben.count]
            let radius = max((g.abstand ?? 10) / 2 * a.massstab, 4)
            // Der längste Name, der in den Kreis passt; sonst nur ein Punkt.
            let kurz = [g.name, String(g.name.prefix(8)), String(g.name.prefix(2))]
                .map { k.resolve(Text($0).font(.caption2).foregroundStyle(.primary)) }
                .first { $0.measure(in: CGSize(width: 400, height: 60)).width <= 1.8 * radius }
            for (n, p) in g.plaetze.enumerated() {
                let m = a.punkt(Planpunkt(p.cg.applying(verschiebung)))
                let kreis = Path(ellipseIn: CGRect(x: m.x - radius, y: m.y - radius, width: 2 * radius, height: 2 * radius))
                k.fill(kreis, with: .color(farbe.opacity(0.28)))
                k.stroke(kreis, with: .color(farbe), style: StrokeStyle(lineWidth: 1, dash: g.abstand == nil ? [3, 2] : []))
                if let kurz { k.draw(kurz, at: m) } else { k.fill(Path(ellipseIn: CGRect(x: m.x - 2, y: m.y - 2, width: 4, height: 4)), with: .color(farbe)) }
                if auswahl == Platz(gruppe: g.id, nummer: n) { k.stroke(kreis, with: .color(.accentColor), lineWidth: 3) }
            }
        }
    }

    // MARK: Bedienen

    private func amBeet(_ p: Planpunkt) -> Planpunkt { Planpunkt(p.cg.applying(versatz.inverted())) }

    /// Rechteck um alle Plätze einer Gruppe.
    private func bereich(_ g: Pflanzwerte) -> CGRect {
        let r = (g.abstand ?? 10) / 2
        return g.plaetze.reduce(CGRect.null) { $0.union(CGRect(x: $1.x - r, y: $1.y - r, width: 2 * r, height: 2 * r)) }.applying(versatz)
    }

    private func begrenzt(_ p: Planpunkt) -> Planpunkt {
        Planpunkt(min(max(p.x.rounded(), -welt.width / 2), welt.width / 2), min(max(p.y.rounded(), -welt.height / 2), welt.height / 2))
    }

    /// Der nächste Platz, dessen Kreis getroffen ist.
    private func treffer(_ p: Planpunkt, _ spielraum: Double, _ gruppen: [Pflanzwerte]) -> Platz? {
        let hier = amBeet(p)
        return gruppen.flatMap { g in
            g.plaetze.enumerated().map { (platz: Platz(gruppe: g.id, nummer: $0), abstand: $1.abstand(zu: hier), radius: max((g.abstand ?? 10) / 2, spielraum)) }
        }
        .filter { $0.abstand <= $0.radius }.min { $0.abstand < $1.abstand }?.platz
    }

    private func getippt(_ p: Planpunkt, _ spielraum: Double, _ gruppen: [Pflanzwerte]) {
        if let g = gruppen.first(where: { $0.id == setzt }) {
            let platz = begrenzt(amBeet(p))
            guard Pflanzmuster.innen(platz, umriss), g.plaetze.count < Pflanzmuster.hoechstens else { return }
            var w = g
            w.plaetze.append(platz)
            merken(Aenderung(vorher: [g], nachher: [w]))
        } else {
            auswahl = treffer(p, spielraum, gruppen)
        }
    }

    private func ziehen(_ strecke: CGSize, _ fertig: Bool, _ alle: [Pflanzwerte]) {
        guard let a = auswahl, let g = alle.first(where: { $0.id == a.gruppe }), g.plaetze.indices.contains(a.nummer) else { gezogen = nil; return }
        var w = g
        w.plaetze[a.nummer] = begrenzt(Planpunkt(g.plaetze[a.nummer].x + strecke.width, g.plaetze[a.nummer].y + strecke.height))
        if fertig { gezogen = nil; merken(Aenderung(vorher: [g], nachher: [w])) } else { gezogen = w }
    }

    private func merken(_ a: Aenderung<Pflanzwerte>) {
        guard !a.leer else { return }
        versuche { try $0.anwenden(a, in: beet); verlauf.merken(a) }
    }

    private func schritt(_ welcher: (inout Planverlauf<Pflanzwerte>) -> Aenderung<Pflanzwerte>?) {
        var neu = verlauf
        guard let a = welcher(&neu) else { return }
        auswahl = nil
        versuche { try $0.anwenden(a, in: beet); verlauf = neu }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

// MARK: - Pflanzen setzen

private struct PflanzgruppeFormular: View {
    let beet: Beet
    let umriss: Umriss
    let jahr: Int
    let gruppen: [Pflanzwerte]
    let sichern: (Pflanzwerte) -> Void
    @State private var entwurf: PflanzgruppeEntwurf
    @Query private var eigene: [EigenerSteckbrief]

    init(beet: Beet, umriss: Umriss, jahr: Int, gruppen: [Pflanzwerte], vorher: Pflanzwerte?, sichern: @escaping (Pflanzwerte) -> Void) {
        (self.beet, self.umriss, self.jahr, self.gruppen, self.sichern) = (beet, umriss, jahr, gruppen, sichern)
        _entwurf = State(initialValue: vorher.map(PflanzgruppeEntwurf.init) ?? PflanzgruppeEntwurf())
    }

    /// Namen aus dem Bestand und dem Anbauplan des Beetes.
    private var vorschlaege: [(name: String, sorte: String, steckbrief: String)] {
        let p = beet.aktivePflanzen.map { ($0.name, $0.sorte, $0.steckbrief) }
        let a = (beet.anbauten ?? []).filter { $0.anbaustand == .geplant && $0.jahr == jahr }.map { ($0.name, $0.sorte, $0.steckbrief) }
        return (a + p).reduce(into: []) { liste, v in if !liste.contains(where: { $0.name == v.0 && $0.sorte == v.1 }) { liste.append(v) } }
    }

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let brief = bibliothek[entwurf.steckbrief] ?? bibliothek.finde(entwurf.name)
        let neu = entwurf.vorher == nil
        let plaetze = neu && entwurf.abstandGueltig ? entwurf.plaetze(in: umriss, neben: gruppen) : []
        FormularRahmen(titel: neu ? "Pflanzen setzen" : "Pflanzen bearbeiten", gueltig: entwurf.gueltig && (!neu || !plaetze.isEmpty)) {
            sichern(entwurf.werte(jahr: jahr, plaetze: plaetze))
        } inhalt: {
            Section {
                if neu, !vorschlaege.isEmpty {
                    Menu {
                        ForEach(Array(vorschlaege.enumerated()), id: \.offset) { _, v in
                            Button(v.sorte.isEmpty ? v.name : "\(v.name) (\(v.sorte))") { (entwurf.name, entwurf.sorte, entwurf.steckbrief) = (v.name, v.sorte, v.steckbrief) }
                        }
                    } label: {
                        HStack { Text("Aus diesem Beet wählen"); Spacer(); Image(systemName: "chevron.up.chevron.down").font(.footnote).accessibilityHidden(true) }.contentShape(.rect)
                    }
                    .accessibilityIdentifier("wahl-vorschlag")
                }
                EingabeZeile("Pflanze", text: $entwurf.name, hinweis: "z. B. Salat").accessibilityIdentifier("feld-name")
                EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig").accessibilityIdentifier("feld-sorte")
                SteckbriefWahl(auswahl: $entwurf.steckbrief, name: entwurf.name)
                Toggle("Mehrjährig", isOn: $entwurf.mehrjaehrig).accessibilityIdentifier("schalter-mehrjaehrig")
            } footer: {
                Text(entwurf.mehrjaehrig ? "Erscheint auch in den Plänen der folgenden Jahre." : "Gilt nur für das Jahr \(String(entwurf.vorher?.jahr ?? jahr)).")
            }
            Section {
                EingabeZeile("Pflanzabstand in cm", text: $entwurf.abstand, hinweis: "z. B. 30").accessibilityIdentifier("feld-abstand").zahlenTastatur(mitKomma: true)
                if !sauber(entwurf.abstand).isEmpty, entwurf.abstandGelesen == nil { LifeNotice(.warnung, "Bitte gib eine Zahl von 1 bis 2000 ein.") }
                if let cm = brief?.abstandInCm, entwurf.abstandGelesen != cm {
                    Button("\(Zahleneingabe.text(cm)) cm aus dem Steckbrief übernehmen") { entwurf.abstand = Zahleneingabe.text(cm) }.accessibilityIdentifier("abstand-steckbrief")
                }
            } footer: {
                Text("Den Abstand findest du auf der Samentüte oder dem Etikett. Die mitgelieferte Bibliothek enthält keine Abstände.")
            }
            if neu { anordnung(plaetze) }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }

    private func anordnung(_ plaetze: [Planpunkt]) -> some View {
        Section {
            Picker("Anordnung", selection: $entwurf.anordnung) { ForEach(PflanzgruppeEntwurf.Anordnung.allCases) { Text($0.bezeichnung).tag($0) } }
                .accessibilityIdentifier("wahl-anordnung")
            if entwurf.anordnung == .reihen {
                EingabeZeile("Reihenabstand in cm", text: $entwurf.reihenabstand, hinweis: "wie Pflanzabstand").accessibilityIdentifier("feld-reihe").zahlenTastatur(mitKomma: true)
                EingabeZeile("Abstand zum Rand in cm", text: $entwurf.rand).accessibilityIdentifier("feld-rand").zahlenTastatur(mitKomma: true)
                Picker("Reihen laufen", selection: $entwurf.laengs) {
                    Text("von links nach rechts").tag(false)
                    Text("von oben nach unten").tag(true)
                }
                Toggle("Reihen versetzt", isOn: $entwurf.versetzt).accessibilityIdentifier("schalter-versetzt")
                EingabeZeile("Anzahl", text: $entwurf.anzahl, hinweis: "so viele, wie passen").accessibilityIdentifier("feld-anzahl").zahlenTastatur(mitKomma: false)
                if !entwurf.anzahlGueltig { LifeNotice(.warnung, "Bitte gib eine ganze Zahl von 1 bis \(Pflanzmuster.hoechstens) ein oder lass das Feld leer.") }
                if entwurf.muster != nil {
                    LabeledContent("Freie Plätze", value: "\(plaetze.count)").accessibilityIdentifier("freie-plaetze")
                    if plaetze.isEmpty { LifeNotice(.warnung, "Mit diesen Abständen passt keine Pflanze mehr ins Beet.") }
                    if let n = entwurf.anzahlGelesen, !plaetze.isEmpty, plaetze.count < n { LifeNotice(.info, "Es passen nur \(plaetze.count) von \(n).") }
                }
            }
        } footer: {
            Text(entwurf.anordnung == .einzeln ? "Die erste Pflanze kommt in die Mitte. Weitere setzt du danach durch Antippen."
                 : "Plätze, an denen schon etwas geplant ist, bleiben frei. Die Zahl ist rechnerisch und kein Versprechen für den Ertrag.")
        }
    }
}

/// Zeile auf der Beetseite.
struct BeetPlanAbschnitt: View {
    let beet: Beet

    var body: some View {
        let jahr = Calendar.current.component(.year, from: Date())
        let plaetze = beet.pflanzwerte.filter { $0.gilt(jahr) }.reduce(0) { $0 + $1.plaetze.count }
        Section("Plan") {
            NavigationLink(value: Ziel.pflanzplan(beet.kennung)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pflanzplan")
                    Text([beet.planobjekt?.werte.umriss.masse, "\(String(jahr)): \(anzahl(plaetze, "Platz", "Plätze")) geplant"].compactMap(\.self).joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("pflanzplan-oeffnen")
        }
    }
}
