// Mein Garten – Entwürfe für Wasser, Boden und Kompost: Erst „Sichern“ schreibt in die Daten, Etappe MG9.

import Foundation

struct WasserEntwurf: Equatable {
    var art = Wasserart.gegossen
    /// Beet beim Gießen, Garten beim Regen.
    var ort: UUID?
    var menge = ""
    var datum = Date()
    var quelle: Wasserquelle?
    var notiz = ""

    init(_ art: Wasserart = .gegossen, ort: UUID? = nil) { (self.art, self.ort) = (art, ort) }

    init(_ eintrag: Wassereintrag) {
        (art, ort, menge) = (eintrag.wasserart, eintrag.beet?.kennung ?? eintrag.garten?.kennung, Zahleneingabe.text(eintrag.menge))
        (datum, quelle, notiz) = (eintrag.datum, eintrag.wasserquelle, eintrag.notiz)
    }

    /// Kein Regen ist auch eine Messung, kein Gießen ist kein Eintrag.
    var mengeGelesen: Double? { Menge.lesen(menge, null: art == .regen) }
    var gueltig: Bool { ort != nil && mengeGelesen != nil }
}

struct BodenEntwurf: Equatable {
    var bodenart: Bodenart?
    var humus: Bodenstufe?
    var verdichtung: Bodenstufe?
    var wasserabzug: Wasserabzug?
    var notiz = ""

    init(_ beet: Beet) {
        (bodenart, humus) = (beet.bodenart.flatMap(Bodenart.init(rawValue:)), beet.humus.flatMap(Bodenstufe.init(rawValue:)))
        (verdichtung, wasserabzug) = (beet.verdichtung.flatMap(Bodenstufe.init(rawValue:)), beet.wasserabzug.flatMap(Wasserabzug.init(rawValue:)))
        notiz = beet.bodennotiz
    }

    var leer: Bool { bodenart == nil && humus == nil && verdichtung == nil && wasserabzug == nil && notiz.isEmpty }

    func uebertragen(auf beet: Beet) {
        (beet.bodenart, beet.humus) = (bodenart?.rawValue, humus?.rawValue)
        (beet.verdichtung, beet.wasserabzug, beet.bodennotiz) = (verdichtung?.rawValue, wasserabzug?.rawValue, sauber(notiz))
    }
}

struct MessungEntwurf: Equatable {
    var groesse = Messgroesse.ph { didSet { if !groesse.einheiten.contains(einheit) { einheit = groesse.einheiten.first ?? "" } } }
    var eigenerName = ""
    var wert = ""
    var einheit = "pH"
    var datum = Date()
    var verfahren = ""
    var tiefe = ""
    var notiz = ""

    /// `nil`, wenn keine Zahl da steht oder der Wert nicht möglich ist.
    var wertGelesen: Double? {
        // Minusgrade gehen nicht über Menge.lesen.
        Zahleneingabe.lesen(wert).map(Menge.runden).flatMap { groesse.moeglich(einheit).contains($0) ? $0 : nil }
    }
    var tiefeGueltig: Bool { sauber(tiefe).isEmpty || Menge.lesen(tiefe, null: true).map { $0 <= 500 } == true }
    var gueltig: Bool { wertGelesen != nil && tiefeGueltig && (groesse != .sonstige || !sauber(eigenerName).isEmpty) }

    func uebertragen(auf m: Bodenmessung) {
        (m.groesse, m.eigenerName, m.wert, m.einheit) = (groesse.rawValue, groesse == .sonstige ? sauber(eigenerName) : "", wertGelesen ?? 0, sauber(einheit))
        (m.datum, m.verfahren, m.tiefe, m.notiz) = (datum, sauber(verfahren), Menge.lesen(tiefe, null: true), sauber(notiz))
    }
}

struct GabeEntwurf: Equatable {
    var art = Gabenart.duenger
    var name = ""
    var menge = ""
    var einheit = Mengeneinheit.kilogramm
    var datum = Date()
    var notiz = ""
    /// Artikel, von dem die Menge abgeht; `nil` = nichts abbuchen.
    var artikel: UUID?

    /// Der Artikel bestimmt Name und Einheit.
    mutating func waehlen(_ neu: Lagerartikel?) {
        artikel = neu?.kennung
        if let neu { (name, einheit) = (neu.name, neu.mengeneinheit) }
    }

    var mengeGelesen: Double? { Menge.lesen(menge) }

    /// Aus dem Bestand geht nur eine Menge, die auch da ist.
    func gueltig(bestand: Double?) -> Bool {
        if artikel != nil { return mengeGelesen.map { $0 <= bestand ?? 0 } ?? false }
        return sauber(menge).isEmpty || mengeGelesen != nil
    }
}

struct KompostEntwurf: Equatable {
    var name = ""
    var ort = ""
    var begonnenAm = Date()
    var phase = Kompostphase.befuellen
    var notiz = ""

    init() {}
    init(_ k: Kompost) { (name, ort, begonnenAm, phase, notiz) = (k.name, k.ort, k.begonnenAm, k.kompostphase, k.notiz) }

    var gueltig: Bool { !sauber(name).isEmpty }

    func uebertragen(auf k: Kompost) {
        (k.name, k.ort, k.begonnenAm, k.phase, k.notiz) = (sauber(name), sauber(ort), begonnenAm, phase.rawValue, sauber(notiz))
    }
}

struct KompostereignisEntwurf: Equatable {
    var art = Kompostart.gruen
    var wert = ""
    var datum = Date()
    var notiz = ""

    var gueltig: Bool { art.einheit == nil || sauber(wert).isEmpty || wertGelesen != nil }
    var wertGelesen: Double? {
        guard art.einheit != nil, let zahl = Zahleneingabe.lesen(wert).map(Menge.runden) else { return nil }
        return art == .temperatur ? ((-40...100).contains(zahl) ? zahl : nil) : ((0.01...Menge.hoechstens).contains(zahl) ? zahl : nil)
    }
}
