// Mein Garten – Wasser, Bodenwerte, Düngung und Kompost eintragen, Etappe MG9.

import Foundation
import SwiftData

extension GartenDienst {
    enum Bodenfehler: Error { case ungueltig }

    func wasser() throws -> [Wassereintrag] { try kontext.fetch(FetchDescriptor<Wassereintrag>(sortBy: [SortDescriptor(\.datum, order: .reverse), SortDescriptor(\.angelegtAm, order: .reverse)])) }
    func messungen() throws -> [Bodenmessung] { try kontext.fetch(FetchDescriptor<Bodenmessung>(sortBy: [SortDescriptor(\.datum, order: .reverse), SortDescriptor(\.angelegtAm, order: .reverse)])) }
    func gaben() throws -> [Bodengabe] { try kontext.fetch(FetchDescriptor<Bodengabe>(sortBy: [SortDescriptor(\.datum, order: .reverse), SortDescriptor(\.angelegtAm, order: .reverse)])) }
    func komposte() throws -> [Kompost] { try kontext.fetch(FetchDescriptor<Kompost>(sortBy: [SortDescriptor(\.begonnenAm, order: .reverse), SortDescriptor(\.name)])) }

    @discardableResult
    func sichern(_ entwurf: WasserEntwurf, in vorhanden: Wassereintrag? = nil) throws -> Wassereintrag {
        guard let menge = entwurf.mengeGelesen else { throw Bodenfehler.ungueltig }
        let beet = entwurf.art == .gegossen ? try beete().first { $0.kennung == entwurf.ort } : nil
        let garten = entwurf.art == .regen ? try gaerten().first { $0.kennung == entwurf.ort } : nil
        guard let ort = beet?.name ?? garten?.name else { throw Bodenfehler.ungueltig }
        return try speichernd {
            let e = vorhanden ?? Wassereintrag()
            if vorhanden == nil { kontext.insert(e) }
            (e.art, e.menge, e.datum, e.notiz, e.ortName) = (entwurf.art.rawValue, menge, entwurf.datum, sauber(entwurf.notiz), ort)
            e.quelle = entwurf.art == .gegossen ? entwurf.quelle?.rawValue : nil
            (e.beet, e.garten) = (beet, garten)
            return e
        }
    }

    func sichern(_ entwurf: BodenEntwurf, bei beet: Beet) throws { try speichernd { entwurf.uebertragen(auf: beet) } }

    @discardableResult
    func eintragen(_ entwurf: MessungEntwurf, bei beet: Beet) throws -> Bodenmessung {
        guard entwurf.gueltig else { throw Bodenfehler.ungueltig }
        return try speichernd {
            let m = Bodenmessung()
            kontext.insert(m)
            entwurf.uebertragen(auf: m)
            (m.beet, m.beetName) = (beet, beet.name)
            return m
        }
    }

    /// Ist ein Artikel gewählt, geht die Menge vom Gartenbestand ab.
    @discardableResult
    func eintragen(_ entwurf: GabeEntwurf, bei beet: Beet) throws -> Bodengabe {
        let artikel = try entwurf.artikel.flatMap { k in try lagerartikel().first { $0.kennung == k } }
        guard (artikel == nil) == (entwurf.artikel == nil), entwurf.gueltig(bestand: artikel?.menge) else { throw Bodenfehler.ungueltig }
        return try speichernd {
            let g = Bodengabe()
            kontext.insert(g)
            (g.art, g.name, g.menge, g.datum, g.notiz) = (entwurf.art.rawValue, sauber(entwurf.name), entwurf.mengeGelesen, entwurf.datum, sauber(entwurf.notiz))
            (g.einheit, g.ausBestand) = ((artikel?.mengeneinheit ?? entwurf.einheit).rawValue, artikel != nil)
            (g.beet, g.beetName) = (beet, beet.name)
            if let artikel, let menge = entwurf.mengeGelesen {
                let bewegung = Lagerbewegung()
                kontext.insert(bewegung)
                (bewegung.art, bewegung.menge, bewegung.datum, bewegung.notiz) = (Lagerbuchung.verbrauch.rawValue, -menge, entwurf.datum, beet.name)
                bewegung.artikel = artikel
                artikel.menge = Menge.runden(artikel.menge - menge)
            }
            return g
        }
    }

    func loeschen(_ e: Wassereintrag) throws { try speichernd { (e.beet, e.garten) = (nil, nil); kontext.delete(e) } }
    func loeschen(_ m: Bodenmessung) throws { try speichernd { m.beet = nil; kontext.delete(m) } }
    /// Der Gartenbestand bleibt, wie er ist.
    func loeschen(_ g: Bodengabe) throws { try speichernd { g.beet = nil; kontext.delete(g) } }

    /// Ohne zu speichern: Die Einträge behalten den letzten Namen des Beetes.
    func bodenLoesen(von beet: Beet) {
        for e in beet.wasser ?? [] { (e.ortName, e.beet) = (beet.name, nil) }
        for m in beet.messungen ?? [] { (m.beetName, m.beet) = (beet.name, nil) }
        for g in beet.gaben ?? [] { (g.beetName, g.beet) = (beet.name, nil) }
    }

    func regenLoesen(von garten: Garten) {
        for e in garten.regen ?? [] { (e.ortName, e.garten) = (garten.name, nil) }
    }

    // MARK: Kompost

    @discardableResult
    func sichern(_ entwurf: KompostEntwurf, in vorhanden: Kompost? = nil) throws -> Kompost {
        guard entwurf.gueltig else { throw Bodenfehler.ungueltig }
        return try speichernd {
            let k = vorhanden ?? Kompost()
            if vorhanden == nil { kontext.insert(k) }
            entwurf.uebertragen(auf: k)
            return k
        }
    }

    @discardableResult
    func eintragen(_ entwurf: KompostereignisEntwurf, bei kompost: Kompost) throws -> Kompostereignis {
        guard entwurf.gueltig else { throw Bodenfehler.ungueltig }
        return try speichernd {
            let e = Kompostereignis()
            kontext.insert(e)
            (e.art, e.wert, e.datum, e.notiz) = (entwurf.art.rawValue, entwurf.wertGelesen, entwurf.datum, sauber(entwurf.notiz))
            e.kompost = kompost
            return e
        }
    }

    func loeschen(_ e: Kompostereignis) throws { try speichernd { e.kompost = nil; kontext.delete(e) } }
    func loeschen(_ k: Kompost) throws { try speichernd { kontext.delete(k) } }
}

/// Was den Beeten zugeführt wurde. Verdunstung und Versickerung kennt die App nicht, deshalb rechnet sie keine Bilanz aus.
struct Wasserzufuhr: Equatable {
    struct Zeile: Equatable, Identifiable {
        let id: UUID
        let name: String
        let liter: Double
        /// l/m² aus dem Gießen; `nil` = Beetgröße unbekannt.
        let gegossen: Double?
        /// l/m² aus dem Regenmesser des Gartens; `nil` = nichts gemessen.
        let regen: Double?
        /// Nur wenn beides bekannt ist.
        var summe: Double? { gegossen.flatMap { g in regen.map { Menge.runden(g + $0) } } }
    }

    let zeilen: [Zeile]
    /// Gegossene Liter je Quelle; `nil` = ohne Angabe.
    let jeQuelle: [Wasserquelle?: Double]
    var liter: Double { Menge.runden(jeQuelle.values.reduce(0, +)) }

    @MainActor init(_ eintraege: [Wassereintrag], beete: [Beet], ab: Date) {
        let neue = eintraege.filter { $0.datum >= ab }
        let gegossen = neue.filter { $0.wasserart == .gegossen }, regen = neue.filter { $0.wasserart == .regen }
        zeilen = beete.compactMap { beet in
            let hier = gegossen.filter { $0.beet?.kennung == beet.kennung }
            let messungen = regen.filter { $0.garten != nil && $0.garten?.kennung == beet.garten?.kennung }
            guard !hier.isEmpty || !messungen.isEmpty else { return nil }
            let liter = Menge.runden(hier.reduce(0) { $0 + $1.menge })
            return Zeile(id: beet.kennung, name: beet.name, liter: liter,
                         gegossen: Wasserrechnung.jeQuadratmeter(liter: liter, flaeche: beet.groesse),
                         regen: messungen.isEmpty ? nil : Menge.runden(messungen.reduce(0) { $0 + $1.menge }))
        }
        jeQuelle = gegossen.reduce(into: [:]) { $0[$1.wasserquelle, default: 0] += $1.menge }
    }
}
