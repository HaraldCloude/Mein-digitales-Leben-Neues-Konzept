// Mein Garten – Gartenplan und Pflanzplan ändern, auch rückgängig, Etappe MG10.

import CoreGraphics
import Foundation
import SwiftData

/// Was eine Bearbeitung geändert hat: vorher und nachher, nur die betroffenen Einträge.
struct Aenderung<Wert: Equatable & Identifiable>: Equatable where Wert.ID == UUID {
    var vorher: [Wert]
    var nachher: [Wert]
    var leer: Bool { vorher == nachher }
    var umgekehrt: Aenderung { Aenderung(vorher: nachher, nachher: vorher) }
}

/// Rückgängig und Wiederholen, solange die Seite offen ist.
struct Planverlauf<Wert: Equatable & Identifiable>: Equatable where Wert.ID == UUID {
    private(set) var getan: [Aenderung<Wert>] = []
    private(set) var zurueckgenommen: [Aenderung<Wert>] = []

    mutating func merken(_ a: Aenderung<Wert>) {
        guard !a.leer else { return }
        getan = (getan + [a]).suffix(100)
        zurueckgenommen = []
    }

    /// Liefert, was jetzt anzuwenden ist.
    mutating func zurueck() -> Aenderung<Wert>? {
        getan.popLast().map { zurueckgenommen.append($0); return $0.umgekehrt }
    }

    mutating func wiederholen() -> Aenderung<Wert>? {
        zurueckgenommen.popLast().map { getan.append($0); return $0 }
    }
}

extension GartenDienst {
    enum Planfehler: Error { case ungueltig }

    func planobjekte() throws -> [Planobjekt] { try kontext.fetch(FetchDescriptor<Planobjekt>(sortBy: [SortDescriptor(\.angelegtAm)])) }
    func pflanzgruppen() throws -> [Pflanzgruppe] { try kontext.fetch(FetchDescriptor<Pflanzgruppe>(sortBy: [SortDescriptor(\.angelegtAm)])) }

    // MARK: Gartenplan

    func sichern(_ entwurf: PlanEntwurf, in garten: Garten) throws {
        guard let b = entwurf.breiteGelesen, let t = entwurf.tiefeGelesen, let nord = entwurf.nordGelesen else { throw Planfehler.ungueltig }
        try speichernd {
            let neu = garten.planGroesse == nil
            (garten.planBreite, garten.planTiefe, garten.planNord) = (b, t, nord)
            // Beete, deren Maße schon im Pflanzplan stehen, rücken in den sichtbaren Teil.
            for o in garten.planobjekte ?? [] {
                var w = o.werte
                let r = w.umriss.rahmen
                if neu { (w.umriss.x, w.umriss.y) = (min(r.width / 2, b), min(r.height / 2, t)) }
                (w.umriss.x, w.umriss.y) = (min(max(w.umriss.x, 0), b), min(max(w.umriss.y, 0), t))
                if w != o.werte { o.werte = w }
            }
        }
    }

    func sichern(_ ebenen: [Planebene], in garten: Garten) throws {
        try speichernd { garten.planEbenen = try JSONEncoder().encode(ebenen) }
    }

    /// Nur eigene Ebenen lassen sich löschen; ihre Objekte kommen auf die Ebene ihrer Art.
    func ebeneLoeschen(_ ebene: Planebene, in garten: Garten) throws {
        guard ebene.eigen else { return }
        try speichernd {
            for o in garten.planobjekte ?? [] where o.werte.ebene == ebene.id {
                var w = o.werte
                w.ebene = w.objektart.ebene.rawValue
                o.werte = w
            }
            garten.planEbenen = try JSONEncoder().encode(garten.ebenen.filter { $0.id != ebene.id })
        }
    }

    /// Setzt die Einträge auf „nachher“; was nur in „vorher“ steht, verschwindet.
    func anwenden(_ a: Aenderung<Planwerte>, in garten: Garten) throws {
        try speichernd {
            let bleibt = Set(a.nachher.map(\.id))
            for o in garten.planobjekte ?? [] where !bleibt.contains(o.kennung) && a.vorher.contains(where: { $0.id == o.kennung }) { entfernen(o) }
            for w in a.nachher {
                let o = (garten.planobjekte ?? []).first { $0.kennung == w.id } ?? Planobjekt(kennung: w.id)
                if o.modelContext == nil { kontext.insert(o); o.garten = garten }
                o.werte = w
                // Ein Beet steht höchstens einmal im Plan.
                let beet = (garten.beete ?? []).first { $0.kennung == w.beet }
                o.beet = beet.flatMap { b in (b.planobjekte ?? []).allSatisfy { $0.kennung == o.kennung } ? b : nil }
            }
        }
    }

    /// Ohne zu speichern.
    private func entfernen(_ o: Planobjekt) {
        (o.garten, o.beet) = (nil, nil)
        kontext.delete(o)
    }

    /// Löscht alle Objekte. Beete und ihre Pflanzpläne bleiben, deshalb behalten verknüpfte Beete ihre Maße.
    func planLoeschen(_ garten: Garten) throws {
        try speichernd {
            for o in garten.planobjekte ?? [] where o.beet == nil { entfernen(o) }
            (garten.planBreite, garten.planTiefe, garten.planNord, garten.planEbenen) = (nil, nil, 0, nil)
        }
    }

    /// Ohne zu speichern: alle Objekte gehen mit dem Garten.
    func planEntfernen(mit garten: Garten) { for o in garten.planobjekte ?? [] { entfernen(o) } }

    /// Ohne zu speichern: Die Fläche bleibt als Zeichnung mit dem Namen des Beetes, der Pflanzplan verschwindet.
    func planLoesen(von beet: Beet) {
        for o in beet.planobjekte ?? [] {
            var w = o.werte
            (w.name, w.beet) = (beet.name, nil)
            o.beet = nil
            // Ohne Plan wäre die Zeichnung nirgends zu sehen.
            if o.garten?.planGroesse == nil { entfernen(o) } else { o.werte = w }
        }
        for g in beet.pflanzgruppen ?? [] { g.beet = nil; kontext.delete(g) }
    }

    /// Ohne zu speichern: Zieht das Beet in einen anderen Garten, kommt seine Fläche mit.
    func planMitnehmen(_ beet: Beet) {
        for o in beet.planobjekte ?? [] where o.garten != beet.garten {
            o.garten = beet.garten
            var w = o.werte
            let r = w.umriss.rahmen, plan = beet.garten?.planGroesse
            (w.umriss.x, w.umriss.y) = (min(r.width / 2, plan?.width ?? .infinity), min(r.height / 2, plan?.height ?? .infinity))
            if Ebenenart(rawValue: w.ebene) == nil { w.ebene = Ebenenart.beete.rawValue }
            o.werte = w
        }
    }

    /// Ohne zu speichern.
    func planKopieren(von alt: Garten, nach neu: Garten, beete: [UUID: Beet]) {
        (neu.planBreite, neu.planTiefe, neu.planNord, neu.planEbenen) = (alt.planBreite, alt.planTiefe, alt.planNord, alt.planEbenen)
        for o in alt.planobjekte ?? [] {
            // Beete im Archiv werden nicht mitkopiert, ihre Fläche deshalb auch nicht.
            if o.beet != nil, o.beet.flatMap({ beete[$0.kennung] }) == nil { continue }
            let kopie = Planobjekt()
            kontext.insert(kopie)
            var w = o.werte
            w.id = kopie.kennung
            (kopie.garten, kopie.beet) = (neu, o.beet.flatMap { beete[$0.kennung] })
            w.beet = kopie.beet?.kennung
            kopie.werte = w
        }
    }

    // MARK: Größen übernehmen

    /// Nur auf ausdrücklichen Wunsch.
    func groesseUebernehmen(_ flaeche: Double, fuer beet: Beet) throws { try speichernd { beet.groesse = Menge.runden(flaeche) } }
    func groesseUebernehmen(_ flaeche: Double, fuer garten: Garten) throws { try speichernd { garten.groesse = Menge.runden(flaeche) } }

    /// Maße für ein Beet, das noch nicht im Plan steht. Gibt es einen Plan, erscheint es dort oben links.
    @discardableResult
    func masseEintragen(_ umriss: Umriss, herkunft: Planherkunft, fuer beet: Beet) throws -> Planobjekt {
        guard let garten = beet.garten, (beet.planobjekte ?? []).isEmpty, umriss.breite > 0, umriss.tiefe > 0 else { throw Planfehler.ungueltig }
        return try speichernd {
            let o = Planobjekt()
            kontext.insert(o)
            var w = Planwerte(Objektart.fuer(beet), bei: Planpunkt(umriss.breite / 2, umriss.tiefe / 2))
            (w.id, w.herkunft, w.beet) = (o.kennung, herkunft, beet.kennung)
            (w.umriss.form, w.umriss.breite, w.umriss.tiefe) = (umriss.form, umriss.breite, umriss.tiefe)
            (o.garten, o.beet) = (garten, beet)
            o.werte = w
            return o
        }
    }

    // MARK: Pflanzplan

    func anwenden(_ a: Aenderung<Pflanzwerte>, in beet: Beet) throws {
        try speichernd {
            let bleibt = Set(a.nachher.map(\.id))
            for g in beet.pflanzgruppen ?? [] where !bleibt.contains(g.kennung) && a.vorher.contains(where: { $0.id == g.kennung }) {
                g.beet = nil
                kontext.delete(g)
            }
            for w in a.nachher {
                let g = (beet.pflanzgruppen ?? []).first { $0.kennung == w.id } ?? Pflanzgruppe(kennung: w.id)
                if g.modelContext == nil { kontext.insert(g); g.beet = beet }
                g.werte = w
            }
        }
    }
}

extension Garten {
    /// Breite und Tiefe in Metern; `nil` = noch kein Plan.
    var planGroesse: CGSize? { planBreite.flatMap { b in planTiefe.map { CGSize(width: b, height: $0) } } }
    var ebenen: [Planebene] { Planebene.lesen(planEbenen) }

    /// Alle Objekte von unten nach oben, ohne Beete im Archiv.
    var planwerte: [Planwerte] {
        let rang = Dictionary(uniqueKeysWithValues: ebenen.enumerated().map { ($1.id, $0) })
        return (planobjekte ?? []).filter { $0.beet?.archiviertAm == nil }.sorted { $0.angelegtAm < $1.angelegtAm }.map { o in
            var w = o.werte
            // Ein Beet heißt im Plan immer so wie beim Beet.
            if let beet = o.beet { w.name = beet.name }
            return w
        }
        .enumerated().sorted { a, b in
            (rang[a.element.ebene] ?? 0, a.element.rang, a.offset) < (rang[b.element.ebene] ?? 0, b.element.rang, b.offset)
        }
        .map(\.element)
    }
}

extension Beet {
    var planobjekt: Planobjekt? { planobjekte?.first }
    var pflanzwerte: [Pflanzwerte] { (pflanzgruppen ?? []).sorted { $0.angelegtAm < $1.angelegtAm }.map(\.werte) }
}

// MARK: - Flächenübersicht

/// Was im Plan wie viel Fläche bedeckt. Überlappungen zählen in der Summe nur einmal.
struct Flaechenbilanz: Equatable {
    struct Zeile: Equatable, Identifiable {
        let art: Flaechenart
        let flaeche: Double
        var id: String { art.id }
    }

    /// Innerhalb der Grundstücksgrenze, sonst der ganze Plan.
    let gesamt: Double
    let mitGrenze: Bool
    let zeilen: [Zeile]
    /// Ohne Doppelzählung.
    let belegt: Double
    /// Was mehrere Arten zugleich bedecken.
    let ueberlappt: Double
    var frei: Double { max(gesamt - belegt, 0) }

    init(_ objekte: [Planwerte], plan: CGSize) {
        let grenzen = objekte.filter { $0.art == "grundstueck" }.map(\.umriss.pfad)
        let grund = Geometrie.vereinigung(grenzen) ?? CGPath(rect: CGRect(origin: .zero, size: plan), transform: nil)
        (mitGrenze, gesamt) = (!grenzen.isEmpty, Geometrie.flaeche(grund))
        var flaechen: [(Flaechenart, CGPath)] = []
        for art in Flaechenart.allCases {
            let pfade = objekte.filter { $0.objektart.flaeche == art }.map(\.umriss.pfad)
            if let v = Geometrie.vereinigung(pfade) { flaechen.append((art, v.intersection(grund))) }
        }
        zeilen = flaechen.map { Zeile(art: $0.0, flaeche: Geometrie.flaeche($0.1)) }
        belegt = Geometrie.vereinigung(flaechen.map(\.1)).map { Geometrie.flaeche($0) } ?? 0
        ueberlappt = max(zeilen.reduce(0) { $0 + $1.flaeche } - belegt, 0)
    }

    /// Weicht die gezeichnete Größe merklich von der eingetragenen ab? Kleine Rundungen zählen nicht.
    static func weichtAb(_ gezeichnet: Double, _ eingetragen: Double?) -> Bool {
        eingetragen.map { abs(gezeichnet - $0) > max(0.05, $0 * 0.02) } ?? false
    }
}
