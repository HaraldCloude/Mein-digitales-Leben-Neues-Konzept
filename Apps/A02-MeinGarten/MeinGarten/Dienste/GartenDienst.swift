// Mein Garten – Beete, Pflanzen und Arbeiten anlegen, ändern, abhaken und löschen, Etappen MG1 und MG2.

import Foundation
import LifeTime
import SwiftData

@MainActor
struct GartenDienst {
    let kontext: ModelContext
    var zeit = Zeitangaben()

    func beete() throws -> [Beet] { try kontext.fetch(FetchDescriptor<Beet>(sortBy: [SortDescriptor(\.name)])) }
    func pflanzen() throws -> [Pflanze] { try kontext.fetch(FetchDescriptor<Pflanze>(sortBy: [SortDescriptor(\.name)])) }

    func arbeiten() throws -> [Gartenarbeit] {
        try kontext.fetch(FetchDescriptor<Gartenarbeit>(sortBy: [SortDescriptor(\.faelligAm), SortDescriptor(\.titel)]))
    }
    func erledigungen() throws -> [Erledigung] {
        try kontext.fetch(FetchDescriptor<Erledigung>(sortBy: [SortDescriptor(\.erledigtAm, order: .reverse)]))
    }

    /// Legt ein Beet an oder ändert ein vorhandenes.
    @discardableResult
    func sichern(_ entwurf: BeetEntwurf, in vorhanden: Beet? = nil) throws -> Beet {
        try speichernd {
            let beet = vorhanden ?? Beet()
            if vorhanden == nil { kontext.insert(beet) }
            entwurf.uebertragen(auf: beet)
            return beet
        }
    }

    /// Legt eine Pflanze an oder ändert eine vorhandene.
    @discardableResult
    func sichern(_ entwurf: PflanzeEntwurf, in vorhanden: Pflanze? = nil) throws -> Pflanze {
        try speichernd {
            let pflanze = vorhanden ?? Pflanze()
            if vorhanden == nil { kontext.insert(pflanze) }
            entwurf.uebertragen(auf: pflanze, beete: try beete())
            return pflanze
        }
    }

    /// Legt eine Arbeit an oder ändert eine vorhandene.
    @discardableResult
    func sichern(_ entwurf: ArbeitEntwurf, in vorhanden: Gartenarbeit? = nil) throws -> Gartenarbeit {
        try speichernd {
            let arbeit = vorhanden ?? Gartenarbeit()
            if vorhanden == nil { kontext.insert(arbeit) }
            entwurf.uebertragen(auf: arbeit, beete: try beete(), pflanzen: try pflanzen(), zeit: zeit)
            return arbeit
        }
    }

    /// Hakt die Arbeit ab und setzt den nächsten Termin. Liefert die Kennung des Verlaufseintrags für „Rückgängig“.
    @discardableResult
    func abhaken(_ arbeit: Gartenarbeit, jetzt: Date = Date()) throws -> UUID {
        try speichernd {
            let eintrag = Erledigung()
            kontext.insert(eintrag)
            eintrag.titel = arbeit.titel
            eintrag.wofuer = arbeit.wofuer
            eintrag.erledigtAm = jetzt
            eintrag.warFaelligAm = arbeit.faelligAm
            eintrag.arbeit = arbeit
            if let naechster = zeit.naechsterTermin(arbeit.rhythmus, faellig: arbeit.faelligAm, erledigt: jetzt) {
                arbeit.faelligAm = naechster
            } else {
                arbeit.abgeschlossen = true
            }
            return eintrag.kennung
        }
    }

    /// Nimmt das letzte Abhaken einer Arbeit zurück: alter Termin, kein Verlaufseintrag.
    func rueckgaengig(_ eintrag: Erledigung) throws {
        guard let arbeit = eintrag.arbeit, arbeit.verlauf.first?.kennung == eintrag.kennung else { return }
        try speichernd {
            arbeit.faelligAm = eintrag.warFaelligAm
            arbeit.abgeschlossen = false
            kontext.delete(eintrag)
        }
    }

    /// Der Verlauf bleibt mit dem Titel erhalten.
    func loeschen(_ arbeit: Gartenarbeit) throws {
        try speichernd {
            for eintrag in arbeit.erledigungen ?? [] { eintrag.arbeit = nil }
            kontext.delete(arbeit)
        }
    }

    /// Die Pflanzen und Arbeiten des Beetes bleiben ohne Beet erhalten.
    func loeschen(_ beet: Beet) throws {
        try speichernd {
            for pflanze in beet.pflanzen ?? [] { pflanze.beet = nil }
            for arbeit in beet.arbeiten ?? [] { arbeit.beet = nil }
            kontext.delete(beet)
        }
    }

    func loeschen(_ pflanze: Pflanze) throws {
        try speichernd {
            for arbeit in pflanze.arbeiten ?? [] { arbeit.pflanze = nil }
            kontext.delete(pflanze)
        }
    }

    func allesLoeschen() throws {
        try speichernd { try leeren() }
    }

    /// Löscht ohne zu speichern, damit das Wiederherstellen einer Sicherung ganz oder gar nicht passiert.
    func leeren() throws {
        for eintrag in try erledigungen() { kontext.delete(eintrag) }
        for arbeit in try arbeiten() { kontext.delete(arbeit) }
        for pflanze in try pflanzen() { kontext.delete(pflanze) }
        for beet in try beete() { kontext.delete(beet) }
    }

    /// Speichert am Ende; schlägt etwas fehl, bleibt der vorherige Stand.
    func speichernd<T>(_ arbeit: () throws -> T) throws -> T {
        do {
            let ergebnis = try arbeit()
            try kontext.save()
            return ergebnis
        } catch {
            kontext.rollback()
            throw error
        }
    }
}
