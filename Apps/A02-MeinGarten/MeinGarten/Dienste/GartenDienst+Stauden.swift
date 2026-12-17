// Mein Garten – Blühbeobachtungen und Staudenkombinationen anlegen, ändern und löschen, Etappe MG11.

import Foundation
import SwiftData

extension GartenDienst {
    enum Staudenfehler: Error { case ungueltig }

    func beobachtungen() throws -> [Bluehbeobachtung] { try kontext.fetch(FetchDescriptor<Bluehbeobachtung>(sortBy: [SortDescriptor(\.beginn, order: .reverse)])) }
    func mischungen() throws -> [Staudenmischung] { try kontext.fetch(FetchDescriptor<Staudenmischung>(sortBy: [SortDescriptor(\.name)])) }

    @discardableResult
    func sichern(_ entwurf: BluehEntwurf, bei pflanze: Pflanze, in vorhanden: Bluehbeobachtung? = nil) throws -> Bluehbeobachtung {
        guard entwurf.gueltig else { throw Staudenfehler.ungueltig }
        return try speichernd {
            let b = vorhanden ?? Bluehbeobachtung()
            if vorhanden == nil {
                kontext.insert(b)
                b.pflanze = pflanze
            }
            entwurf.uebertragen(auf: b)
            return b
        }
    }

    func loeschen(_ b: Bluehbeobachtung) throws {
        try speichernd {
            b.pflanze = nil
            kontext.delete(b)
        }
    }

    @discardableResult
    func sichern(_ werte: Mischungswerte, in vorhanden: Staudenmischung? = nil) throws -> Staudenmischung {
        try speichernd {
            if let vorhanden {
                vorhanden.werte = werte
                return vorhanden
            }
            let neu = Staudenmischung(werte)
            kontext.insert(neu)
            return neu
        }
    }

    /// Eine Variante zum Ausprobieren; das Original bleibt.
    @discardableResult
    func kopieren(_ mischung: Staudenmischung) throws -> Staudenmischung {
        var w = mischung.werte
        let namen = Set(try mischungen().map(\.name)), kern = w.name
        (w.id, w.name) = (UUID(), (2...).lazy.map { "\(kern) \($0)" }.first { !namen.contains($0) } ?? kern)
        for i in w.teile.indices { w.teile[i].id = UUID() }
        return try sichern(w)
    }

    func loeschen(_ mischung: Staudenmischung) throws { try speichernd { kontext.delete(mischung) } }

    /// Nur auf ausdrücklichen Wunsch. Ohne bekannte Stückzahl kommt die Pflanze einmal auf die Liste.
    func aufDieWunschliste(_ teile: [Mischungsteil], aus werte: Mischungswerte, _ bibliothek: Bibliothek) throws {
        try speichernd {
            for t in teile {
                let wunsch = Pflanzenwunsch()
                kontext.insert(wunsch)
                let stueck = t.rechnung(flaeche: werte.flaeche, t.steckbrief(in: bibliothek)).stueck
                (wunsch.name, wunsch.anzahl, wunsch.steckbrief, wunsch.beet) = (t.name, min(stueck ?? 1, 99_999), t.steckbrief, werte.beet)
                wunsch.notiz = "Für „\(werte.name)“" + (stueck == nil ? ", Stückzahl noch offen" : "")
            }
        }
    }
}
