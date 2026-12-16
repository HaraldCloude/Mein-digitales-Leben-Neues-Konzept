// Mein Garten – Entwürfe für Ernte und Gartenbestand: Erst „Sichern“ schreibt in die Daten, Etappe MG7.

import Foundation

struct ErnteEntwurf: Equatable {
    /// `nil` = ohne verknüpfte Pflanze, dann gilt der eingegebene Name.
    var pflanze: UUID?
    var name = ""
    var sorte = ""
    var beet: UUID?
    var datum = Date()
    var menge = ""
    var einheit = Mengeneinheit.kilogramm
    var qualitaet: Erntequalitaet?
    var verlust = ""
    var verlustgrund = ""
    var notiz = ""
    /// Nur beim Eintragen: Die Pflanze gilt danach als abgeerntet.
    var letzteErnte = false
    /// Schon verwendete Menge; weniger darf nicht geerntet sein.
    private(set) var verwendet = 0.0

    init() {}

    init(_ pflanze: Pflanze) { waehlen(pflanze) }

    init(_ ernte: Ernte) {
        (pflanze, name, sorte, beet) = (ernte.pflanze?.kennung, ernte.anzeigename, ernte.anzeigesorte, ernte.beet?.kennung)
        (datum, menge, einheit, qualitaet) = (ernte.datum, Zahleneingabe.text(ernte.menge), ernte.mengeneinheit, ernte.erntequalitaet)
        (verlust, verlustgrund, notiz) = (ernte.verlust > 0 ? Zahleneingabe.text(ernte.verlust) : "", ernte.verlustgrund, ernte.notiz)
        verwendet = ernte.verwendet
    }

    /// Pflanze wählen: Name und Sorte kommen von ihr, das Beet wird vorgeschlagen.
    mutating func waehlen(_ neu: Pflanze?) {
        pflanze = neu?.kennung
        if let neu {
            (name, sorte, beet) = (neu.name, neu.sorte, neu.beet?.kennung)
            if neu.pflanzenStatus != .aktiv { letzteErnte = false }
        } else {
            letzteErnte = false
        }
    }

    var mengeGelesen: Double? { Menge.lesen(menge) }
    var mengeGueltig: Bool { mengeGelesen.map { $0 >= verwendet } ?? false }
    var verlustGelesen: Double? { sauber(verlust).isEmpty ? 0 : Menge.lesen(verlust, null: true) }
    var gueltig: Bool { (pflanze != nil || !sauber(name).isEmpty) && mengeGueltig && verlustGelesen != nil }

    /// Ohne Pflanze und Beet; die setzt der Dienst.
    func uebertragen(auf ernte: Ernte) {
        (ernte.name, ernte.sorte, ernte.datum) = (sauber(name), sauber(sorte), datum)
        (ernte.menge, ernte.einheit, ernte.qualitaet) = (mengeGelesen ?? 0, einheit.rawValue, qualitaet?.rawValue)
        ernte.verlust = verlustGelesen ?? 0
        ernte.verlustgrund = ernte.verlust > 0 ? sauber(verlustgrund) : ""
        ernte.notiz = sauber(notiz)
    }
}

struct VerwendungEntwurf: Equatable {
    var art = Verwendungsart.gegessen
    var menge = ""
    var datum = Date()
    var notiz = ""

    /// `nil`, wenn ungültig oder mehr, als übrig ist.
    func gelesen(rest: Double) -> Double? { Menge.lesen(menge).flatMap { $0 <= rest ? $0 : nil } }
}

struct LagerEntwurf: Equatable {
    var name = ""
    var gruppe = Lagergruppe.saatgut
    var charge = ""
    /// Nur beim Anlegen; danach ändern Buchungen die Menge.
    var menge = "1"
    var einheit = Lagergruppe.saatgut.einheit
    var mindestbestand = ""
    var lagerort = ""
    var begrenztHaltbar = false
    var haltbarBis = Date()
    var notiz = ""

    init() {}

    init(_ artikel: Lagerartikel) {
        (name, gruppe, charge, menge) = (artikel.name, artikel.lagergruppe, artikel.charge, Zahleneingabe.text(artikel.menge))
        (einheit, lagerort, notiz) = (artikel.mengeneinheit, artikel.lagerort, artikel.notiz)
        mindestbestand = artikel.mindestbestand.map(Zahleneingabe.text) ?? ""
        begrenztHaltbar = artikel.haltbarBis != nil
        haltbarBis = artikel.haltbarBis ?? Date()
    }

    var mengeGueltig: Bool { Menge.lesen(menge, null: true) != nil }
    var mindestbestandGueltig: Bool { sauber(mindestbestand).isEmpty || Menge.lesen(mindestbestand) != nil }
    var gueltig: Bool { !sauber(name).isEmpty && mengeGueltig && mindestbestandGueltig }

    func uebertragen(auf artikel: Lagerartikel, neu: Bool) {
        (artikel.name, artikel.gruppe, artikel.charge, artikel.einheit) = (sauber(name), gruppe.rawValue, sauber(charge), einheit.rawValue)
        if neu { artikel.menge = Menge.lesen(menge, null: true) ?? 0 }
        artikel.mindestbestand = Menge.lesen(mindestbestand)
        artikel.lagerort = sauber(lagerort)
        artikel.haltbarBis = begrenztHaltbar ? haltbarBis : nil
        artikel.notiz = sauber(notiz)
    }
}

struct BuchungEntwurf: Equatable {
    var art: Lagerbuchung
    /// Bei der Inventur die gezählte Menge, sonst die Änderung ohne Vorzeichen.
    var menge = ""
    var datum = Date()
    var notiz = ""

    init(_ art: Lagerbuchung) { self.art = art }

    /// Mit Vorzeichen; `nil`, wenn ungültig oder wenn mehr abgeht, als da ist.
    func aenderung(bestand: Double) -> Double? {
        guard let zahl = Menge.lesen(menge, null: art == .inventur) else { return nil }
        let neu = switch art {
        case .zugang: bestand + zahl
        case .verbrauch, .abgang: bestand - zahl
        case .inventur: zahl
        }
        let gerundet = Menge.runden(neu)
        return (0...Menge.hoechstens).contains(gerundet) ? Menge.runden(gerundet - bestand) : nil
    }
}

struct KeimtestEntwurf: Equatable {
    var geprueft = "10"
    var gekeimt = ""
    var datum = Date()
    var notiz = ""

    var werte: (geprueft: Int, gekeimt: Int)? {
        guard let alle = Int(sauber(geprueft)), let gut = Int(sauber(gekeimt)), (1...10_000).contains(alle), (0...alle).contains(gut) else { return nil }
        return (alle, gut)
    }
}

struct AusleiheEntwurf: Equatable {
    var an = ""
    var seit = Date()
    var notiz = ""
    var gueltig: Bool { !sauber(an).isEmpty }
}
