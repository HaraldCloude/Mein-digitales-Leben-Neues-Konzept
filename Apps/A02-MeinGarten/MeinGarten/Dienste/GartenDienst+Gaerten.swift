// Mein Garten – Gärten, Bereiche, Beetvorlagen und Archiv, Etappe MG4.

import Foundation
import SwiftData

extension GartenDienst {
    /// Favoriten zuerst.
    func gaerten() throws -> [Garten] { try kontext.fetch(FetchDescriptor<Garten>()).nachFavorit() }
    func bereiche() throws -> [Gartenbereich] { try kontext.fetch(FetchDescriptor<Gartenbereich>(sortBy: [SortDescriptor(\.name)])) }
    func vorlagen() throws -> [Beetvorlage] { try kontext.fetch(FetchDescriptor<Beetvorlage>(sortBy: [SortDescriptor(\.name)])) }

    // MARK: Übernahme aus MG1 bis MG3

    /// Ordnet Beete ohne Garten dem ersten Garten zu und macht aus ihrer alten Art einen Typ.
    /// Ist nichts zu tun, wird nichts geändert.
    func ergaenzen() throws {
        guard try beete().contains(where: { $0.garten == nil }) else { return }
        try speichernd { try beeteUebernehmen() }
    }

    /// Ohne zu speichern, für das Wiederherstellen alter Sicherungen.
    func beeteUebernehmen() throws {
        let alte = try beete().filter { $0.garten == nil }
        guard !alte.isEmpty else { return }
        let garten = try standardGarten()
        for beet in alte {
            beet.garten = garten
            if beet.typen.isEmpty { beet.typen = BeetTyp.text(BeetTyp.ausAlterArt(beet.art)) }
        }
    }

    /// Der erste Garten, der nicht im Archiv liegt; gibt es keinen, entsteht „Mein Garten“.
    func standardGarten() throws -> Garten {
        if let vorhanden = try gaerten().first(where: { !$0.archiviert }) { return vorhanden }
        let neu = Garten()
        kontext.insert(neu)
        neu.name = "Mein Garten"
        return neu
    }

    // MARK: Gärten

    @discardableResult
    func sichern(_ entwurf: GartenEntwurf, in vorhanden: Garten? = nil) throws -> Garten {
        try speichernd {
            let garten = vorhanden ?? Garten()
            if vorhanden == nil { kontext.insert(garten) }
            entwurf.uebertragen(auf: garten)
            return garten
        }
    }

    /// Kopie mit allen Bereichen, Beeten und dem Gartenplan, ohne Pflanzen und Arbeiten.
    @discardableResult
    func duplizieren(_ garten: Garten) throws -> Garten {
        try speichernd {
            let kopie = Garten()
            kontext.insert(kopie)
            GartenEntwurf(garten).uebertragen(auf: kopie)
            kopie.name += " (Kopie)"
            kopie.favorit = false
            var neu: [UUID: Gartenbereich] = [:]
            for alt in garten.bereiche ?? [] {
                let bereich = Gartenbereich()
                kontext.insert(bereich)
                BereichEntwurf(alt).uebertragen(auf: bereich)
                bereich.garten = kopie
                neu[alt.kennung] = bereich
            }
            for alt in garten.bereiche ?? [] { neu[alt.kennung]?.eltern = alt.eltern.flatMap { neu[$0.kennung] } }
            var beete: [UUID: Beet] = [:]
            for alt in garten.aktiveBeete {
                let beet = Beet()
                beete[alt.kennung] = beet
                kontext.insert(beet)
                BeetEntwurf(alt).uebertragen(auf: beet)
                beet.garten = kopie
                beet.bereich = alt.bereich.flatMap { neu[$0.kennung] }
            }
            planKopieren(von: garten, nach: kopie, beete: beete)
            return kopie
        }
    }

    /// Alle Daten bleiben erhalten; Arbeiten im Garten ruhen so lange.
    func archivieren(_ garten: Garten, _ ins: Bool, jetzt: Date = Date()) throws {
        try speichernd { garten.archiviertAm = ins ? jetzt : nil }
    }

    /// Löscht den Garten mit seinen Bereichen und Beeten. Pflanzen und Arbeiten bleiben ohne Zuordnung erhalten.
    func loeschen(_ garten: Garten) throws {
        try speichernd {
            for arbeit in garten.arbeiten ?? [] { arbeit.garten = nil }
            regenLoesen(von: garten)
            planEntfernen(mit: garten)
            for beet in garten.beete ?? [] { entfernen(beet) }
            for bereich in garten.bereiche ?? [] {
                for arbeit in bereich.arbeiten ?? [] { arbeit.bereich = nil }
                kontext.delete(bereich)
            }
            kontext.delete(garten)
        }
    }

    /// Ohne zu speichern. Pflanzen und Arbeiten bleiben ohne Beet erhalten.
    func entfernen(_ beet: Beet) {
        for pflanze in beet.pflanzen ?? [] { pflanze.beet = nil }
        for arbeit in beet.arbeiten ?? [] { arbeit.beet = nil }
        erntenLoesen(von: beet)
        anbauLoesen(von: beet)
        bodenLoesen(von: beet)
        planLoesen(von: beet)
        kontext.delete(beet)
    }

    // MARK: Bereiche

    /// Ein Bereich kann nicht in sich selbst liegen; eine solche Angabe wird nicht übernommen.
    @discardableResult
    func sichern(_ entwurf: BereichEntwurf, in vorhanden: Gartenbereich? = nil, garten: Garten) throws -> Gartenbereich {
        try speichernd {
            let bereich = vorhanden ?? Gartenbereich()
            if vorhanden == nil { kontext.insert(bereich) }
            entwurf.uebertragen(auf: bereich)
            bereich.garten = garten
            let gesperrt = bereich.mitNachfahren
            bereich.eltern = (garten.bereiche ?? []).first { $0.kennung == entwurf.eltern && !gesperrt.contains($0.kennung) }
            return bereich
        }
    }

    /// Was im Bereich liegt, rückt eine Ebene nach oben.
    func loeschen(_ bereich: Gartenbereich) throws {
        try speichernd {
            let eltern = bereich.eltern
            for unter in bereich.unterbereiche ?? [] { unter.eltern = eltern }
            for beet in bereich.beete ?? [] { beet.bereich = eltern }
            for arbeit in bereich.arbeiten ?? [] {
                arbeit.bereich = nil
                arbeit.garten = bereich.garten
            }
            kontext.delete(bereich)
        }
    }

    // MARK: Beete

    func archivieren(_ beet: Beet, _ ins: Bool, jetzt: Date = Date()) throws {
        try speichernd { beet.archiviertAm = ins ? jetzt : nil }
    }

    @discardableResult
    func alsVorlage(_ beet: Beet) throws -> Beetvorlage {
        try speichernd {
            let vorlage = Beetvorlage()
            kontext.insert(vorlage)
            (vorlage.name, vorlage.typen, vorlage.groesse) = (beet.name, beet.typen, beet.groesse)
            (vorlage.hoehe, vorlage.lage, vorlage.ziel) = (beet.hoehe, beet.lage, beet.ziel)
            (vorlage.zugang, vorlage.notiz) = (beet.zugang, beet.notiz)
            return vorlage
        }
    }

    func loeschen(_ vorlage: Beetvorlage) throws {
        try speichernd { kontext.delete(vorlage) }
    }
}
