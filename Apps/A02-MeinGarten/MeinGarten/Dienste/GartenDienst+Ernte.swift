// Mein Garten – Ernte, Verwendung und Gartenbestand, Etappe MG7. Nichts wird von allein gebucht.

import Foundation
import SwiftData

extension GartenDienst {
    enum Mengenfehler: Error { case ungueltig }

    func ernten() throws -> [Ernte] {
        try kontext.fetch(FetchDescriptor<Ernte>(sortBy: [SortDescriptor(\.datum, order: .reverse), SortDescriptor(\.angelegtAm, order: .reverse)]))
    }
    func lagerartikel() throws -> [Lagerartikel] {
        try kontext.fetch(FetchDescriptor<Lagerartikel>(sortBy: [SortDescriptor(\.name), SortDescriptor(\.angelegtAm)]))
    }

    // MARK: Ernte

    @discardableResult
    func sichern(_ entwurf: ErnteEntwurf, in vorhanden: Ernte? = nil) throws -> Ernte {
        guard entwurf.gueltig else { throw Mengenfehler.ungueltig }
        return try speichernd {
            let ernte = vorhanden ?? Ernte()
            if vorhanden == nil { kontext.insert(ernte) }
            let einheit = ernte.einheit
            entwurf.uebertragen(auf: ernte)
            if !(ernte.verwendungen ?? []).isEmpty { ernte.einheit = einheit }      // sonst stimmte der Rest nicht mehr
            let pflanze = try entwurf.pflanze.flatMap { k in try pflanzen().first { $0.kennung == k } }
            ernte.pflanze = pflanze
            if let pflanze { (ernte.name, ernte.sorte) = (pflanze.name, pflanze.sorte) }
            let beet = try entwurf.beet.flatMap { k in try beete().first { $0.kennung == k } }
            // Den Namen eines gelöschten Beetes behalten, solange kein anderes gewählt ist.
            if let beet { ernte.beetName = beet.name } else if ernte.beet != nil { ernte.beetName = "" }
            ernte.beet = beet
            if vorhanden == nil, entwurf.letzteErnte, let pflanze, pflanze.pflanzenStatus == .aktiv { pflanze.status = PflanzenStatus.abgeerntet.rawValue }
            return ernte
        }
    }

    func loeschen(_ ernte: Ernte) throws { try speichernd { kontext.delete(ernte) } }

    func verwenden(_ entwurf: VerwendungEntwurf, von ernte: Ernte) throws {
        guard let menge = entwurf.gelesen(rest: ernte.rest) else { throw Mengenfehler.ungueltig }
        try speichernd {
            let neu = Verwendung()
            kontext.insert(neu)
            (neu.art, neu.menge, neu.datum, neu.notiz) = (entwurf.art.rawValue, menge, entwurf.datum, sauber(entwurf.notiz))
            neu.ernte = ernte
        }
    }

    func zuruecknehmen(_ verwendung: Verwendung) throws {
        try speichernd {
            verwendung.ernte = nil
            kontext.delete(verwendung)
        }
    }

    func fotosHinzufuegen(_ fotos: [Fotowerkzeug.Foto], zu ernte: Ernte) throws {
        try speichernd {
            for foto in fotos {
                let neu = Pflanzenfoto(aufgenommenAm: foto.aufgenommenAm ?? .now, bild: foto.daten)
                kontext.insert(neu)
                neu.ernte = ernte
            }
        }
    }

    /// Ohne zu speichern: Die Ernten behalten den letzten Namen.
    func erntenLoesen(von pflanze: Pflanze) {
        for ernte in pflanze.ernten ?? [] {
            (ernte.name, ernte.sorte) = (pflanze.name, pflanze.sorte)
            ernte.pflanze = nil
        }
    }

    func erntenLoesen(von beet: Beet) {
        for ernte in beet.ernten ?? [] {
            ernte.beetName = beet.name
            ernte.beet = nil
        }
    }

    // MARK: Gartenbestand

    /// Die Einheit lässt sich nur ändern, solange noch nichts gebucht ist.
    @discardableResult
    func sichern(_ entwurf: LagerEntwurf, in vorhanden: Lagerartikel? = nil) throws -> Lagerartikel {
        guard entwurf.gueltig else { throw Mengenfehler.ungueltig }
        return try speichernd {
            let artikel = vorhanden ?? Lagerartikel()
            if vorhanden == nil { kontext.insert(artikel) }
            let einheit = artikel.einheit
            entwurf.uebertragen(auf: artikel, neu: vorhanden == nil)
            if !(artikel.bewegungen ?? []).isEmpty { artikel.einheit = einheit }
            return artikel
        }
    }

    func loeschen(_ artikel: Lagerartikel) throws {
        try speichernd {
            anzuchtenLoesen(von: artikel)
            kontext.delete(artikel)
        }
    }

    func buchen(_ entwurf: BuchungEntwurf, bei artikel: Lagerartikel) throws {
        guard let menge = entwurf.aenderung(bestand: artikel.menge) else { throw Mengenfehler.ungueltig }
        try speichernd {
            let neu = Lagerbewegung()
            kontext.insert(neu)
            (neu.art, neu.menge, neu.datum, neu.notiz) = (entwurf.art.rawValue, menge, entwurf.datum, sauber(entwurf.notiz))
            neu.artikel = artikel
            artikel.menge = Menge.runden(artikel.menge + menge)
        }
    }

    /// Nur die neueste Buchung lässt sich zurücknehmen; so stimmt die Rechnung immer.
    func zuruecknehmen(_ bewegung: Lagerbewegung) throws {
        guard let artikel = bewegung.artikel, artikel.verlauf.first?.kennung == bewegung.kennung,
              Menge.runden(artikel.menge - bewegung.menge) >= 0 else { throw Mengenfehler.ungueltig }
        try speichernd {
            artikel.menge = Menge.runden(artikel.menge - bewegung.menge)
            bewegung.artikel = nil
            kontext.delete(bewegung)
        }
    }

    func eintragen(_ entwurf: KeimtestEntwurf, bei artikel: Lagerartikel) throws {
        guard let werte = entwurf.werte else { throw Mengenfehler.ungueltig }
        try speichernd {
            let neu = Keimtest()
            kontext.insert(neu)
            (neu.geprueft, neu.gekeimt, neu.datum, neu.notiz) = (werte.geprueft, werte.gekeimt, entwurf.datum, sauber(entwurf.notiz))
            neu.artikel = artikel
        }
    }

    func loeschen(_ test: Keimtest) throws {
        try speichernd {
            test.artikel = nil
            kontext.delete(test)
        }
    }

    /// Verliehen wird immer nur einmal zugleich; die Menge ändert sich dadurch nicht.
    func verleihen(_ entwurf: AusleiheEntwurf, artikel: Lagerartikel) throws {
        guard entwurf.gueltig, artikel.offeneAusleihe == nil else { throw Mengenfehler.ungueltig }
        try speichernd {
            let neu = Ausleihe()
            kontext.insert(neu)
            (neu.an, neu.seit, neu.notiz) = (sauber(entwurf.an), entwurf.seit, sauber(entwurf.notiz))
            neu.artikel = artikel
        }
    }

    func zurueckgeben(_ ausleihe: Ausleihe, am datum: Date = .now) throws {
        try speichernd { ausleihe.zurueckAm = max(datum, ausleihe.seit) }
    }

    func loeschen(_ ausleihe: Ausleihe) throws {
        try speichernd {
            ausleihe.artikel = nil
            kontext.delete(ausleihe)
        }
    }
}
