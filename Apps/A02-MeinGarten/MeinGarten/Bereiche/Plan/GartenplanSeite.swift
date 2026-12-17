// Mein Garten – Gartenplan eines Gartens: ansehen, zeichnen, verschieben, messen (Modulkonzept M02.02), Etappe MG10.

import LifeDesign
import SwiftData
import SwiftUI

struct GartenplanSeite: View {
    @Query private var treffer: [Garten]
    @State private var einrichten = false

    init(kennung: UUID) {
        _treffer = Query(filter: #Predicate<Garten> { $0.kennung == kennung })
    }

    var body: some View {
        if let garten = treffer.first {
            if let groesse = garten.planGroesse {
                PlanInhalt(garten: garten, groesse: groesse)
            } else {
                LifeEmptyState("Noch kein Gartenplan", symbol: "map",
                               text: "Lege fest, wie breit und wie lang dein Garten ist. Danach setzt du Haus, Wege, Beete und Bäume ein. Schätzen reicht für den Anfang.") {
                    Button("Plan anlegen") { einrichten = true }.buttonStyle(.bordered).accessibilityIdentifier("plan-anlegen")
                }
                .navigationTitle("Gartenplan")
                .sheet(isPresented: $einrichten) { PlanFormular(garten: garten) }
            }
        } else {
            LifeEmptyState("Diesen Garten gibt es nicht mehr", symbol: "map")
        }
    }
}

private struct PlanInhalt: View {
    private enum Blatt: String, Identifiable {
        case bibliothek, objekt, liste, ebenen, flaechen, einrichten
        var id: String { rawValue }
    }

    private enum Werkzeug: Equatable {
        case auswaehlen, messen
        case zeichnen(Objektart)
    }

    let garten: Garten
    let groesse: CGSize
    @Environment(\.modelContext) private var kontext
    @AppStorage("plan.einrasten") private var einrasten = true
    @AppStorage("plan.raster") private var rasterCm = 25
    @AppStorage("plan.namen") private var namen = true
    @AppStorage("plan.masse") private var masse = false
    @State private var ausschnitt = Ausschnitt()
    @State private var verlauf = Planverlauf<Planwerte>()
    @State private var auswahl: UUID?
    @State private var werkzeug = Werkzeug.auswaehlen
    @State private var punkte: [Planpunkt] = []
    /// Beim Ziehen mit dem Finger; gespeichert wird erst beim Loslassen.
    @State private var gezogen: Planwerte?
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    private var raster: Double? { einrasten ? Double(rasterCm) / 100 : nil }

    var body: some View {
        let ebenen = garten.ebenen
        let sichtbar = Set(ebenen.filter(\.sichtbar).map(\.id)), gesperrt = Set(ebenen.filter(\.gesperrt).map(\.id))
        let alle = garten.planwerte
        let objekte = alle.filter { sichtbar.contains($0.ebene) }.map { $0.id == gezogen?.id ? gezogen! : $0 }
        let gewaehlt = objekte.first { $0.id == auswahl }
        VStack(spacing: 0) {
            Zeichenflaeche(welt: groesse, einheit: "m", ausschnitt: $ausschnitt) { k, a in
                PlanBild(groesse: groesse, nord: garten.planNord, objekte: objekte, auswahl: werkzeug == .auswaehlen ? auswahl : nil,
                         raster: Double(rasterCm) / 100, beschriftung: namen, masse: masse, punkte: punkte, geschlossen: zeichnetFlaeche).zeichnen(&k, a)
            } greifbar: { p, spielraum in
                guard werkzeug == .auswaehlen, let o = gewaehlt, !o.gesperrt, !gesperrt.contains(o.ebene) else { return false }
                return o.umriss.trifft(p, spielraum: spielraum)
            } tippen: { p, spielraum in
                getippt(p, spielraum, objekte)
            } ziehen: { strecke, fertig in
                ziehen(strecke, fertig, alle)
            } elemente: { a in
                ForEach(objekte) { o in
                    PlanElement(titel: "\(o.bezeichnung), \(o.umriss.masse), \(lage(o))", rahmen: o.umriss.rahmen.applying(a.transformation), gewaehlt: o.id == auswahl) {
                        if werkzeug == .auswaehlen { auswahl = o.id }
                    }
                }
            }
            .background(.background)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("plan-zeichnung")
            .overlay(alignment: .bottomTrailing) { ZoomKnoepfe(ausschnitt: $ausschnitt).padding(8) }
            Divider()
            leiste(gewaehlt, gesperrteEbene: gewaehlt.map { gesperrt.contains($0.ebene) } ?? false, leer: alle.isEmpty)
                .padding(.horizontal).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.bar)
        }
        .navigationTitle("Gartenplan")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { werkzeuge }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .bibliothek: ObjektBibliothek(garten: garten, einfuegen: einfuegen) { art in (werkzeug, punkte, auswahl) = (.zeichnen(art), [], nil) }
            case .objekt: if let gewaehlt { ObjektFormular(werte: gewaehlt, ebenen: ebenen, plan: groesse) { aendern(gewaehlt, zu: $0) } }
            case .liste: ObjektListe(objekte: alle, ebenen: ebenen) { waehlen($0, sichtbar) }
            case .ebenen: EbenenListe(garten: garten)
            case .flaechen: FlaechenUebersicht(garten: garten, groesse: groesse)
            case .einrichten: PlanFormular(garten: garten)
            }
        }
        .confirmationDialog("Den ganzen Plan löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Plan löschen", role: .destructive) {
                versuche { try $0.planLoeschen(garten) }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Alle gezeichneten Objekte verschwinden. Deine Beete, Pflanzen und Pflanzpläne bleiben. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private var zeichnetFlaeche: Bool { if case .zeichnen(let art) = werkzeug { art.form != .linie } else { false } }

    @ToolbarContentBuilder
    private var werkzeuge: some ToolbarContent {
        ToolbarItemGroup {
            Button { schritt { $0.zurueck() } } label: { Label("Rückgängig", systemImage: "arrow.uturn.backward") }
                .disabled(verlauf.getan.isEmpty).accessibilityIdentifier("plan-zurueck").keyboardShortcut("z")
            Button { schritt { $0.wiederholen() } } label: { Label("Wiederholen", systemImage: "arrow.uturn.forward") }
                .disabled(verlauf.zurueckgenommen.isEmpty).accessibilityIdentifier("plan-wiederholen").keyboardShortcut("z", modifiers: [.command, .shift])
            Menu {
                Section {
                    Button { blatt = .liste } label: { Label("Alle Objekte", systemImage: "list.bullet") }.accessibilityIdentifier("plan-liste")
                    Button { blatt = .ebenen } label: { Label("Ebenen", systemImage: "square.3.layers.3d") }.accessibilityIdentifier("plan-ebenen")
                    Button { blatt = .flaechen } label: { Label("Flächen", systemImage: "chart.pie") }.accessibilityIdentifier("plan-flaechen")
                    Button { (werkzeug, punkte, auswahl) = (.messen, [], nil) } label: { Label("Abstand messen", systemImage: "ruler") }.accessibilityIdentifier("plan-messen")
                }
                Section {
                    Toggle("Namen zeigen", isOn: $namen)
                    Toggle("Maße zeigen", isOn: $masse)
                    Toggle("Am Raster einrasten", isOn: $einrasten)
                    Picker("Raster", selection: $rasterCm) { ForEach([10, 25, 50, 100], id: \.self) { Text($0 == 100 ? "1 m" : "\($0) cm").tag($0) } }.pickerStyle(.menu)
                }
                Section {
                    Button { blatt = .einrichten } label: { Label("Größe und Norden", systemImage: "gearshape") }.accessibilityIdentifier("plan-einrichten")
                    Button(role: .destructive) { fragtLoeschen = true } label: { Label("Plan löschen", systemImage: "trash") }.accessibilityIdentifier("plan-loeschen")
                }
            } label: { Label("Mehr", systemImage: "ellipsis.circle") }
                .accessibilityIdentifier("plan-menue")
        }
        ToolbarItem(placement: .primaryAction) {
            Button { blatt = .bibliothek } label: { Label("Objekt einfügen", systemImage: "plus") }.accessibilityIdentifier("objekt-einfuegen")
        }
    }

    // MARK: Leiste unter dem Plan

    @ViewBuilder
    private func leiste(_ gewaehlt: Planwerte?, gesperrteEbene: Bool, leer: Bool) -> some View {
        switch werkzeug {
        case .messen:
            let text = punkte.count == 2 ? "Abstand: \(Zahleneingabe.text(punkte[0].abstand(zu: punkte[1]))) m" : punkte.isEmpty ? "Tippe den ersten Punkt an." : "Tippe den zweiten Punkt an."
            zeile(text) { Button("Fertig") { (werkzeug, punkte) = (.auswaehlen, []) }.accessibilityIdentifier("messen-fertig") }
        case .zeichnen(let art):
            zeichnenLeiste(art)
        case .auswaehlen:
            if let gewaehlt {
                objektLeiste(gewaehlt, fest: gewaehlt.gesperrt || gesperrteEbene, gesperrteEbene: gesperrteEbene)
            } else {
                Text(leer ? "Füge mit „+“ das erste Objekt ein." : "Tippe ein Objekt an, um es zu bearbeiten.").font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func zeile(_ text: String, @ViewBuilder knoepfe: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(text).accessibilityIdentifier("plan-hinweis")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { knoepfe() }
                VStack(alignment: .leading, spacing: 10) { knoepfe() }
            }
        }
    }

    private func zeichnenLeiste(_ art: Objektart) -> some View {
        let linie = art.form == .linie, noetig = linie ? 2 : 3
        let kreuzt = !linie && Geometrie.kreuztSich(punkte)
        let stand = punkte.isEmpty ? "Tippe im Plan nacheinander die \(linie ? "Punkte der Linie" : "Ecken") an."
            : kreuzt ? "Die Seiten kreuzen sich. Nimm den letzten Punkt zurück."
            : anzahl(punkte.count, "Punkt", "Punkte") + (linie && punkte.count > 1 ? ", \(Zahleneingabe.text(Geometrie.laenge(punkte))) m lang" : "")
            + (!linie && punkte.count > 2 ? ", \(Zahleneingabe.text(abs(Geometrie.flaeche(punkte)))) m²" : "")
        return zeile("\(art.name): \(stand)") {
            Button("Fertig") {
                var w = Planwerte(art, bei: Planpunkt(0, 0))
                w.umriss = .gezeichnet(punkte, als: linie ? .linie : .polygon, dicke: art.breite)
                (werkzeug, punkte) = (.auswaehlen, [])
                einfuegen(w)
            }
            .disabled(punkte.count < noetig || kreuzt || (!linie && abs(Geometrie.flaeche(punkte)) < 0.001))
            .accessibilityIdentifier("zeichnen-fertig")
            Button("Letzten Punkt entfernen") { punkte.removeLast() }.disabled(punkte.isEmpty).accessibilityIdentifier("punkt-zurueck")
            Button("Abbrechen", role: .cancel) { (werkzeug, punkte) = (.auswaehlen, []) }.accessibilityIdentifier("zeichnen-abbrechen")
        }
    }

    private func objektLeiste(_ o: Planwerte, fest: Bool, gesperrteEbene: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(o.bezeichnung).font(.headline)
                Text(angaben(o, gesperrteEbene))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("objekt-angaben")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { objektKnoepfe(o, gesperrteEbene); Spacer(minLength: 8); pfeile(o, fest) }
                VStack(alignment: .leading, spacing: 6) { objektKnoepfe(o, gesperrteEbene); pfeile(o, fest) }
            }
        }
    }

    private func angaben(_ o: Planwerte, _ gesperrteEbene: Bool) -> String {
        var teile = [o.umriss.masse]
        if o.objektart.flaeche != nil { teile.append("\(Zahleneingabe.text(o.umriss.flaeche)) m²") }
        if o.gesperrt { teile.append("gesperrt") } else if gesperrteEbene { teile.append("Ebene gesperrt") }
        return teile.joined(separator: " · ")
    }

    @ViewBuilder
    private func objektKnoepfe(_ o: Planwerte, _ gesperrteEbene: Bool) -> some View {
        Button("Bearbeiten") { blatt = .objekt }.disabled(gesperrteEbene).accessibilityIdentifier("objekt-bearbeiten")
        Menu {
            if let beet = o.beet {
                NavigationLink(value: Ziel.beet(beet)) { Label("Beet öffnen", systemImage: "square.split.2x2") }.accessibilityIdentifier("beet-oeffnen")
                NavigationLink(value: Ziel.pflanzplan(beet)) { Label("Pflanzplan", systemImage: "circle.grid.3x3") }.accessibilityIdentifier("pflanzplan-oeffnen")
            }
            if !gesperrteEbene {
                if !o.gesperrt {
                    Button { aendern(o) { $0.umriss.drehung = ($0.umriss.drehung + 15).truncatingRemainder(dividingBy: 360) } } label: { Label("Um 15° drehen", systemImage: "rotate.right") }
                    Button { aendern(o) { $0.umriss.drehung = ($0.umriss.drehung + 90).truncatingRemainder(dividingBy: 360) } } label: { Label("Um 90° drehen", systemImage: "arrow.turn.up.right") }
                        .accessibilityIdentifier("objekt-drehen")
                }
                Button { duplizieren(o) } label: { Label("Duplizieren", systemImage: "plus.square.on.square") }.accessibilityIdentifier("objekt-duplizieren")
                Button { stapeln(o, nachOben: true) } label: { Label("Nach vorne", systemImage: "square.3.layers.3d.top.filled") }
                Button { stapeln(o, nachOben: false) } label: { Label("Nach hinten", systemImage: "square.3.layers.3d.bottom.filled") }
                Button { aendern(o) { $0.gesperrt.toggle() } } label: { Label(o.gesperrt ? "Entsperren" : "Sperren", systemImage: o.gesperrt ? "lock.open" : "lock") }
                    .accessibilityIdentifier("objekt-sperren")
                if !o.gesperrt {
                    Button(role: .destructive) { merken(Aenderung(vorher: [o], nachher: [])); auswahl = nil } label: {
                        Label(o.beet == nil ? "Löschen" : "Aus dem Plan nehmen", systemImage: "trash")
                    }
                    .accessibilityIdentifier("objekt-loeschen")
                }
            }
        } label: { Text("Mehr").frame(minHeight: 44) }
            .menuOrder(.fixed)
            .fixedSize()
            .accessibilityIdentifier("objekt-menue")
    }

    private func pfeile(_ o: Planwerte, _ fest: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach([("links", "arrow.left", -1.0, 0.0), ("oben", "arrow.up", 0, -1), ("unten", "arrow.down", 0, 1), ("rechts", "arrow.right", 1, 0)], id: \.0) { p in
                SymbolKnopf(titel: "Nach \(p.0) schieben", symbol: p.1, kennung: "schieben-\(p.0)") {
                    let s = Double(rasterCm) / 100
                    aendern(o) { $0.umriss = $0.umriss.verschoben(um: p.2 * s, p.3 * s, raster: raster, in: groesse) }
                }
            }
        }
        .disabled(fest)
    }

    // MARK: Bedienen

    private func getippt(_ p: Planpunkt, _ spielraum: Double, _ objekte: [Planwerte]) {
        switch werkzeug {
        case .auswaehlen:
            // Das kleinste getroffene Objekt gewinnt, sonst käme man an nichts heran, was unter einer Baumkrone liegt.
            auswahl = objekte.filter { $0.umriss.trifft(p, spielraum: spielraum) }.min { a, b in a.umriss.flaeche < b.umriss.flaeche }?.id
        case .messen:
            punkte = punkte.count == 2 ? [p] : punkte + [p]
        case .zeichnen:
            let neu = Geometrie.eingerastet(Planpunkt(min(max(p.x, 0), groesse.width), min(max(p.y, 0), groesse.height)), raster: raster)
            if punkte.last != neu { punkte.append(neu) }
        }
    }

    private func ziehen(_ strecke: CGSize, _ fertig: Bool, _ alle: [Planwerte]) {
        guard let o = alle.first(where: { $0.id == auswahl }) else { gezogen = nil; return }
        var neu = o
        neu.umriss = o.umriss.verschoben(um: strecke.width, strecke.height, raster: raster, in: groesse)
        if fertig { gezogen = nil; aendern(o, zu: neu) } else { gezogen = neu }
    }

    /// Neue Objekte kommen in die Mitte des sichtbaren Ausschnitts, gezeichnete bleiben, wo sie sind.
    private func einfuegen(_ neu: Planwerte) {
        merken(Aenderung(vorher: [], nachher: [neu]))
        auswahl = neu.id
        // Auf einer verborgenen Ebene wäre das neue Objekt nicht zu sehen.
        var ebenen = garten.ebenen
        if let i = ebenen.firstIndex(where: { $0.id == neu.ebene }), !ebenen[i].sichtbar {
            ebenen[i].sichtbar = true
            versuche { try $0.sichern(ebenen, in: garten) }
        }
    }

    private func duplizieren(_ o: Planwerte) {
        var neu = o
        // Ein Beet gibt es nur einmal; die Kopie ist eine freie Zeichnung.
        (neu.id, neu.beet, neu.gesperrt) = (UUID(), nil, false)
        if o.beet != nil { neu.name = "" }
        neu.umriss = neu.umriss.verschoben(um: 0.5, 0.5, raster: raster, in: groesse)
        einfuegen(neu)
    }

    private func stapeln(_ o: Planwerte, nachOben: Bool) {
        let raenge = garten.planwerte.filter { $0.ebene == o.ebene && $0.id != o.id }.map(\.rang)
        aendern(o) { $0.rang = nachOben ? (raenge.max() ?? 0) + 1 : (raenge.min() ?? 0) - 1 }
    }

    private func waehlen(_ o: Planwerte, _ sichtbar: Set<String>) {
        (werkzeug, punkte) = (.auswaehlen, [])
        if !sichtbar.contains(o.ebene) {
            versuche { try $0.sichern(garten.ebenen.map { e in var e = e; if e.id == o.ebene { e.sichtbar = true }; return e }, in: garten) }
        }
        auswahl = o.id
    }

    private func aendern(_ o: Planwerte, _ wie: (inout Planwerte) -> Void) {
        var neu = o
        wie(&neu)
        aendern(o, zu: neu)
    }

    private func aendern(_ alt: Planwerte, zu neu: Planwerte) { merken(Aenderung(vorher: [alt], nachher: [neu])) }

    private func merken(_ a: Aenderung<Planwerte>) {
        guard !a.leer else { return }
        versuche { try $0.anwenden(a, in: garten); verlauf.merken(a) }
    }

    private func schritt(_ welcher: (inout Planverlauf<Planwerte>) -> Aenderung<Planwerte>?) {
        var neu = verlauf
        guard let a = welcher(&neu) else { return }
        versuche { try $0.anwenden(a, in: garten); verlauf = neu }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

/// „3,5 m von links, 2 m von oben“
private func lage(_ o: Planwerte) -> String {
    let r = o.umriss.rahmen
    return "\(Zahleneingabe.text(r.minX)) m von links, \(Zahleneingabe.text(r.minY)) m von oben"
}

// MARK: - Plan einrichten

struct PlanFormular: View {
    let garten: Garten
    @State private var entwurf: PlanEntwurf
    @Environment(\.modelContext) private var kontext

    init(garten: Garten) {
        self.garten = garten
        _entwurf = State(initialValue: PlanEntwurf(garten))
    }

    var body: some View {
        FormularRahmen(titel: garten.planGroesse == nil ? "Plan anlegen" : "Größe und Norden", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: garten)
        } inhalt: {
            Section {
                EingabeZeile("Breite in m", text: $entwurf.breite, hinweis: "von links nach rechts").accessibilityIdentifier("feld-breite").zahlenTastatur(mitKomma: true)
                EingabeZeile("Länge in m", text: $entwurf.tiefe, hinweis: "von oben nach unten").accessibilityIdentifier("feld-laenge").zahlenTastatur(mitKomma: true)
                if [(entwurf.breite, entwurf.breiteGelesen), (entwurf.tiefe, entwurf.tiefeGelesen)].contains(where: { !$0.0.isEmpty && $0.1 == nil }) {
                    LifeNotice(.warnung, "Bitte gib Zahlen von 1 bis 500 ein.")
                }
            } header: {
                Text("Größe des Plans")
            } footer: {
                Text((garten.groesse.map { "Beim Garten stehen \(Zahleneingabe.text($0)) m². " } ?? "") + "Ist das Grundstück nicht rechteckig, nimm die größte Breite und Länge und zeichne danach die Grundstücksgrenze ein.")
            }
            Section {
                EingabeZeile("Norden in Grad", text: $entwurf.nord, hinweis: "0").accessibilityIdentifier("feld-norden").zahlenTastatur(mitKomma: true)
                if entwurf.nordGelesen == nil { LifeNotice(.warnung, "Bitte gib eine Zahl von 0 bis 360 ein.") }
            } footer: {
                Text("Wohin der Nordpfeil im Plan zeigt: 0 ist oben, 90 rechts, 180 unten, 270 links.")
            }
        }
    }
}
