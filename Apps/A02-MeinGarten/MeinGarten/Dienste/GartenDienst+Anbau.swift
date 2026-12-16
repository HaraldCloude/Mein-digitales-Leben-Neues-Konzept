// Mein Garten – Anbauplan und Anzucht anlegen, ändern und auspflanzen, Etappe MG8.

import Foundation
import SwiftData

extension GartenDienst {
    enum Anbaufehler: Error { case ungueltig }

    func anbauten() throws -> [Anbau] { try kontext.fetch(FetchDescriptor<Anbau>(sortBy: [SortDescriptor(\.beginn), SortDescriptor(\.name)])) }
    func anzuchten() throws -> [Anzucht] { try kontext.fetch(FetchDescriptor<Anzucht>(sortBy: [SortDescriptor(\.gesaetAm, order: .reverse), SortDescriptor(\.name)])) }

    @discardableResult
    func sichern(_ entwurf: AnbauEntwurf, in vorhanden: Anbau? = nil) throws -> Anbau {
        guard entwurf.gueltig else { throw Anbaufehler.ungueltig }
        return try speichernd {
            let anbau = vorhanden ?? Anbau()
            if vorhanden == nil { kontext.insert(anbau) }
            entwurf.uebertragen(auf: anbau, beete: try beete())
            return anbau
        }
    }

    /// Die Pflanze im Garten bleibt.
    func loeschen(_ anbau: Anbau) throws {
        try speichernd {
            (anbau.pflanze, anbau.beet) = (nil, nil)
            kontext.delete(anbau)
        }
    }

    /// Aus dem Plan wird eine Pflanze im Beet; erst auf Knopfdruck.
    @discardableResult
    func pflanzen(_ anbau: Anbau) throws -> Pflanze {
        guard anbau.pflanze == nil else { throw Anbaufehler.ungueltig }
        return try speichernd {
            let pflanze = neuePflanze(anbau.name, anbau.sorte, anbau.steckbrief, anzahl: anbau.anzahl ?? 1, am: anbau.beginn, beet: anbau.beet)
            anbau.pflanze = pflanze
            anbau.stand = Anbaustand.angebaut.rawValue
            return pflanze
        }
    }

    private func neuePflanze(_ name: String, _ sorte: String, _ steckbrief: String, anzahl: Int, am datum: Date, beet: Beet?) -> Pflanze {
        let pflanze = Pflanze()
        kontext.insert(pflanze)
        (pflanze.name, pflanze.sorte, pflanze.steckbrief, pflanze.anzahl, pflanze.gepflanztAm) = (name, sorte, steckbrief, anzahl, datum)
        pflanze.beet = beet
        return pflanze
    }

    /// Ohne zu speichern: Der Plan behält den letzten Namen des Beetes.
    func anbauLoesen(von beet: Beet) {
        for anbau in beet.anbauten ?? [] {
            anbau.beetName = beet.name
            anbau.beet = nil
        }
    }

    // MARK: Anzucht

    /// Beim Anlegen geht die angegebene Menge Saatgut vom Bestand ab.
    @discardableResult
    func sichern(_ entwurf: AnzuchtEntwurf, in vorhanden: Anzucht? = nil) throws -> Anzucht {
        let saatgut = try entwurf.saatgut.flatMap { k in try lagerartikel().first { $0.kennung == k } }
        guard entwurf.gueltig(bestand: vorhanden == nil ? saatgut?.menge : nil) else { throw Anbaufehler.ungueltig }
        return try speichernd {
            let anzucht = vorhanden ?? Anzucht()
            if vorhanden == nil { kontext.insert(anzucht) }
            entwurf.uebertragen(auf: anzucht)
            anzucht.saatgut = saatgut
            if let saatgut { anzucht.saatgutName = saatgut.anzeigename }
            if vorhanden == nil, let saatgut, let menge = entwurf.verbrauchGelesen(bestand: saatgut.menge), menge > 0 {
                let bewegung = Lagerbewegung()
                kontext.insert(bewegung)
                (bewegung.art, bewegung.menge, bewegung.datum, bewegung.notiz) = (Lagerbuchung.verbrauch.rawValue, -menge, entwurf.gesaetAm, "Anzucht")
                bewegung.artikel = saatgut
                saatgut.menge = Menge.runden(saatgut.menge - menge)
            }
            return anzucht
        }
    }

    func eintragen(_ entwurf: AnzuchtstandEntwurf, bei anzucht: Anzucht) throws {
        guard let werte = entwurf.werte else { throw Anbaufehler.ungueltig }
        try speichernd {
            (anzucht.gekeimt, anzucht.gekeimtAm, anzucht.verloren) = (werte.gekeimt, entwurf.gekeimtAm, werte.verloren)
            anzucht.pikiertAm = entwurf.pikiert ? entwurf.pikiertAm : nil
        }
    }

    /// Legt die Pflanzen im Garten an; was übrig bleibt, steht weiter in der Anzucht.
    @discardableResult
    func auspflanzen(_ entwurf: AuspflanzenEntwurf, aus anzucht: Anzucht) throws -> Pflanze {
        guard let anzahl = entwurf.gelesen(uebrig: anzucht.uebrig) else { throw Anbaufehler.ungueltig }
        return try speichernd {
            anzucht.ausgepflanzt += anzahl
            return neuePflanze(anzucht.name, anzucht.sorte, anzucht.steckbrief, anzahl: anzahl, am: entwurf.datum,
                               beet: try beete().first { $0.kennung == entwurf.beet })
        }
    }

    func beenden(_ anzucht: Anzucht, _ ja: Bool) throws { try speichernd { anzucht.beendet = ja } }

    func loeschen(_ anzucht: Anzucht) throws {
        try speichernd {
            anzucht.saatgut = nil
            kontext.delete(anzucht)
        }
    }

    /// Ohne zu speichern.
    func anzuchtenLoesen(von artikel: Lagerartikel) {
        for anzucht in artikel.anzuchten ?? [] {
            anzucht.saatgutName = artikel.anzeigename
            anzucht.saatgut = nil
        }
    }
}
