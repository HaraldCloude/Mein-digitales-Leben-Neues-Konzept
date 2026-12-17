// Mein Garten – Entwürfe für Plan, Objekte und Pflanzgruppen: Erst „Sichern“ schreibt in die Daten, Etappe MG10.

import Foundation

/// Zahl innerhalb eines Bereichs, sonst `nil`.
private func lesen(_ text: String, _ bereich: ClosedRange<Double>) -> Double? {
    Zahleneingabe.lesen(text).map(Menge.runden).flatMap { bereich.contains($0) ? $0 : nil }
}

/// Grenzen für Eingaben im Plan, in Metern und Zentimetern.
enum Planmass {
    static let plan = 1.0...500.0
    static let objekt = 0.02...500.0
    static let abstand = 1.0...2000.0
}

struct PlanEntwurf: Equatable {
    var breite = ""
    var tiefe = ""
    /// Richtung des Nordpfeils in Grad: 0 = oben, 90 = rechts.
    var nord = "0"

    init() {}
    init(_ garten: Garten) {
        (breite, tiefe) = (garten.planBreite.map(Zahleneingabe.text) ?? "", garten.planTiefe.map(Zahleneingabe.text) ?? "")
        nord = Zahleneingabe.text(garten.planNord)
    }

    var breiteGelesen: Double? { lesen(breite, Planmass.plan) }
    var tiefeGelesen: Double? { lesen(tiefe, Planmass.plan) }
    var nordGelesen: Double? { sauber(nord).isEmpty ? 0 : lesen(nord, 0...360) }
    var gueltig: Bool { breiteGelesen != nil && tiefeGelesen != nil && nordGelesen != nil }
}

struct ObjektEntwurf: Equatable {
    let vorher: Planwerte
    var art: String
    var name: String
    var form: Planform
    var breite: String
    /// Bei Linien die Länge der Linie.
    var tiefe: String
    var drehung: String
    var links: String
    var oben: String
    var hoehe: String
    var material: String
    var farbe: Planfarbe?
    var ebene: String
    var herkunft: Planherkunft
    var genauigkeit: String
    var notiz: String
    var gesperrt: Bool

    init(_ w: Planwerte) {
        vorher = w
        (art, name, form, material, farbe) = (w.art, w.name, w.umriss.form, w.material, w.farbe)
        (ebene, herkunft, notiz, gesperrt) = (w.ebene, w.herkunft, w.notiz, w.gesperrt)
        breite = Zahleneingabe.text(w.umriss.breite)
        tiefe = Zahleneingabe.text(w.umriss.form == .linie ? w.umriss.umfang : w.umriss.tiefe)
        drehung = Zahleneingabe.text(w.umriss.drehung)
        (links, oben) = (Zahleneingabe.text(w.umriss.rahmen.minX), Zahleneingabe.text(w.umriss.rahmen.minY))
        hoehe = w.hoehe.map(Zahleneingabe.text) ?? ""
        genauigkeit = w.genauigkeit.map(Zahleneingabe.text) ?? ""
    }

    var breiteGelesen: Double? { lesen(breite, Planmass.objekt) }
    var tiefeGelesen: Double? { lesen(tiefe, Planmass.objekt) }
    var drehungGelesen: Double? { sauber(drehung).isEmpty ? 0 : lesen(drehung, -360...360) }
    var masseGueltig: Bool { breiteGelesen != nil && tiefeGelesen != nil && drehungGelesen != nil }
    var lageGueltig: Bool { lesen(links, -500...500) != nil && lesen(oben, -500...500) != nil }
    var hoeheGueltig: Bool { sauber(hoehe).isEmpty || lesen(hoehe, 0...100) != nil }
    var genauigkeitGueltig: Bool { sauber(genauigkeit).isEmpty || lesen(genauigkeit, 0...1000) != nil }
    var gueltig: Bool { masseGueltig && lageGueltig && hoeheGueltig && genauigkeitGueltig }

    /// Unveränderte Felder lassen das Objekt genau, wie es war, trotz gerundeter Anzeige.
    func werte() -> Planwerte? {
        guard gueltig, let b = breiteGelesen, let t = tiefeGelesen, let d = drehungGelesen else { return nil }
        let alt = ObjektEntwurf(vorher)
        var w = vorher
        (w.art, w.name, w.material, w.farbe, w.ebene) = (art, sauber(name), sauber(material), farbe, ebene)
        (w.herkunft, w.notiz, w.gesperrt) = (herkunft, sauber(notiz), gesperrt)
        (w.hoehe, w.genauigkeit) = (lesen(hoehe, 0...100), lesen(genauigkeit, 0...1000))
        w.umriss.form = form
        if breite != alt.breite || tiefe != alt.tiefe {
            let u = vorher.umriss
            if form == .linie {
                if breite != alt.breite { w.umriss.breite = b }
                if tiefe != alt.tiefe { w.umriss.anpassen(laenge: t) }
            } else {
                w.umriss.anpassen(breite: breite == alt.breite ? u.breite : b, tiefe: tiefe == alt.tiefe ? u.tiefe : t)
            }
        }
        if drehung != alt.drehung { w.umriss.drehung = d.truncatingRemainder(dividingBy: 360) }
        // Die Lage gilt für das gedrehte Objekt mit den neuen Maßen. Ohne neue Angabe bleibt die Mitte stehen.
        let r = w.umriss.rahmen
        if links != alt.links, let l = lesen(links, -500...500) { w.umriss.x += l - r.minX }
        if oben != alt.oben, let o = lesen(oben, -500...500) { w.umriss.y += o - r.minY }
        return w
    }
}

/// Maße eines Beetes, das noch nicht im Plan steht.
struct BeetmassEntwurf: Equatable {
    var form = Planform.rechteck
    var breite = ""
    var tiefe = ""
    var herkunft = Planherkunft.gemessen

    var umriss: Umriss? {
        guard let b = lesen(breite, Planmass.objekt), let t = lesen(tiefe, Planmass.objekt) else { return nil }
        return Umriss(form: form, x: 0, y: 0, breite: b, tiefe: t)
    }

    /// Vorschlag aus der eingetragenen Größe: höchstens 1,2 m breit, damit man in die Mitte reicht.
    static func vorschlag(groesse: Double?) -> Umriss {
        guard let groesse, groesse > 0 else { return Umriss(breite: 1.2, tiefe: 2) }
        let b = min(1.2, groesse.squareRoot())
        return Umriss(breite: Menge.runden(b), tiefe: Menge.runden(groesse / b))
    }
}

struct PflanzgruppeEntwurf: Equatable {
    enum Anordnung: String, CaseIterable, Identifiable {
        case einzeln, reihen
        var id: String { rawValue }
        var bezeichnung: String { self == .einzeln ? "Einzeln setzen" : "In Reihen" }
    }

    var vorher: Pflanzwerte?
    var name = ""
    var sorte = ""
    var steckbrief = ""
    var mehrjaehrig = false
    var notiz = ""
    /// In cm; leer = unbekannt.
    var abstand = ""
    var anordnung = Anordnung.reihen
    var reihenabstand = ""
    var rand = "15"
    var laengs = false
    var versetzt = false
    /// Leer = so viele, wie passen.
    var anzahl = ""

    init() {}
    init(_ w: Pflanzwerte) {
        vorher = w
        (name, sorte, steckbrief, mehrjaehrig, notiz) = (w.name, w.sorte, w.steckbrief, w.mehrjaehrig, w.notiz)
        abstand = w.abstand.map(Zahleneingabe.text) ?? ""
        anordnung = .einzeln
    }

    var abstandGelesen: Double? { lesen(abstand, Planmass.abstand) }
    var abstandGueltig: Bool { sauber(abstand).isEmpty ? anordnung == .einzeln : abstandGelesen != nil }
    var anzahlGelesen: Int? { Int(sauber(anzahl)).flatMap { (1...Pflanzmuster.hoechstens).contains($0) ? $0 : nil } }
    var anzahlGueltig: Bool { sauber(anzahl).isEmpty || anzahlGelesen != nil }

    /// Ohne eigenen Reihenabstand gilt der Pflanzabstand.
    var muster: Pflanzmuster? {
        guard let a = abstandGelesen, let r = sauber(rand).isEmpty ? 0 : lesen(rand, 0...1000),
              let reihe = sauber(reihenabstand).isEmpty ? a : lesen(reihenabstand, Planmass.abstand) else { return nil }
        return Pflanzmuster(pflanzabstand: a, reihenabstand: reihe, rand: r, laengs: laengs, versetzt: versetzt)
    }

    var gueltig: Bool {
        !sauber(name).isEmpty && abstandGueltig && (vorher != nil || anordnung == .einzeln || (muster != nil && anzahlGueltig))
    }

    /// Neue Plätze; einzeln kommt die erste Pflanze in die Mitte.
    func plaetze(in beet: Umriss, neben andere: [Pflanzwerte]) -> [Planpunkt] {
        if anordnung == .einzeln { return [Planpunkt(0, 0)] }
        return muster?.freiePlaetze(in: beet, neben: andere, hoechstens: anzahlGelesen) ?? []
    }

    func werte(jahr: Int, plaetze: [Planpunkt]) -> Pflanzwerte {
        var w = vorher ?? Pflanzwerte(jahr: jahr, plaetze: plaetze)
        (w.name, w.sorte, w.steckbrief, w.mehrjaehrig, w.notiz) = (sauber(name), sauber(sorte), steckbrief, mehrjaehrig, sauber(notiz))
        w.abstand = abstandGelesen
        return w
    }
}
