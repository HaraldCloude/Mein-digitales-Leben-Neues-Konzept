// Mein Garten – Beete, Pflanzen und Arbeiten anlegen, ändern, abhaken und löschen, Etappen MG1 und MG2.
// Gärten, Bereiche, Vorlagen und Archiv: GartenDienst+Gaerten.swift.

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

    /// Legt ein Beet an oder ändert ein vorhandenes. Ohne Angabe kommt es in den ersten Garten; gibt es keinen,
    /// entsteht „Mein Garten“.
    @discardableResult
    func sichern(_ entwurf: BeetEntwurf, in vorhanden: Beet? = nil) throws -> Beet {
        try speichernd {
            let beet = vorhanden ?? Beet()
            if vorhanden == nil { kontext.insert(beet) }
            entwurf.uebertragen(auf: beet)
            let gewaehlt = try entwurf.garten.flatMap { k in try gaerten().first { $0.kennung == k } }
            beet.garten = try gewaehlt ?? beet.garten ?? standardGarten()
            planMitnehmen(beet)
            beet.bereich = try bereiche().first { $0.kennung == entwurf.bereich && $0.garten == beet.garten }
            return beet
        }
    }

    /// Legt eine Pflanze an oder ändert eine vorhandene. Eine geänderte Anzahl steht danach im Bestandsverlauf.
    /// - Parameter wunsch: Verschwindet von der Wunschliste, weil er hiermit erfüllt ist.
    @discardableResult
    func sichern(_ entwurf: PflanzeEntwurf, in vorhanden: Pflanze? = nil, erfuellt wunsch: Pflanzenwunsch? = nil) throws -> Pflanze {
        try speichernd {
            let pflanze = vorhanden ?? Pflanze()
            let vorher = pflanze.anzahl
            if vorhanden == nil { kontext.insert(pflanze) }
            entwurf.uebertragen(auf: pflanze, beete: try beete())
            if vorhanden != nil, pflanze.anzahl != vorher { eintragen(.korrektur, menge: pflanze.anzahl - vorher, bei: pflanze) }
            if let wunsch { kontext.delete(wunsch) }
            return pflanze
        }
    }

    /// Legt eine Arbeit an oder ändert eine vorhandene.
    @discardableResult
    func sichern(_ entwurf: ArbeitEntwurf, in vorhanden: Gartenarbeit? = nil) throws -> Gartenarbeit {
        try speichernd {
            let arbeit = vorhanden ?? Gartenarbeit()
            if vorhanden == nil { kontext.insert(arbeit) }
            try entwurf.uebertragen(auf: arbeit, dienst: self)
            return arbeit
        }
    }

    /// Hakt die Arbeit ab und setzt den nächsten Termin. Liefert die Kennung des Verlaufseintrags für „Rückgängig“.
    @discardableResult
    func abhaken(_ arbeit: Gartenarbeit, jetzt: Date = Date()) throws -> UUID {
        try speichernd { verbuchen(arbeit, am: jetzt, teilweise: false).kennung }
    }

    /// Nimmt das letzte Abhaken einer Arbeit zurück: alter Termin, kein Verlaufseintrag.
    func rueckgaengig(_ eintrag: Erledigung) throws {
        guard let arbeit = eintrag.arbeit, arbeit.verlauf.first?.kennung == eintrag.kennung else { return }
        try speichernd {
            arbeit.faelligAm = eintrag.warFaelligAm
            arbeit.abgeschlossen = false
            // Die eingetragene Dauer steht danach wieder als gemessene Zeit bereit.
            arbeit.zeitGesammelt += Double((eintrag.minuten ?? 0) * 60)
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
        try speichernd { entfernen(beet) }
    }

    func loeschen(_ pflanze: Pflanze) throws {
        try speichernd {
            for arbeit in pflanze.arbeiten ?? [] { arbeit.pflanze = nil }
            erntenLoesen(von: pflanze)
            for anbau in pflanze.anbau ?? [] { anbau.pflanze = nil }
            kontext.delete(pflanze)
        }
    }

    func allesLoeschen() throws {
        try speichernd { try leeren() }
    }

    /// Löscht ohne zu speichern, damit das Wiederherstellen einer Sicherung ganz oder gar nicht passiert.
    func leeren() throws {
        for fall in try faelle() { kontext.delete(fall) }
        for eintrag in try eintraege() { kontext.delete(eintrag) }
        for bild in try kontext.fetch(FetchDescriptor<Gartenbild>()) { kontext.delete(bild) }
        for blueten in try beobachtungen() { kontext.delete(blueten) }
        for mischung in try mischungen() { kontext.delete(mischung) }
        for objekt in try planobjekte() { kontext.delete(objekt) }
        for gruppe in try pflanzgruppen() { kontext.delete(gruppe) }
        for vorlage in try eigeneVorlagen() { kontext.delete(vorlage) }
        for eintrag in try wasser() { kontext.delete(eintrag) }
        for messung in try messungen() { kontext.delete(messung) }
        for gabe in try gaben() { kontext.delete(gabe) }
        for ereignis in try kontext.fetch(FetchDescriptor<Kompostereignis>()) { kontext.delete(ereignis) }
        for kompost in try komposte() { kontext.delete(kompost) }
        for anbau in try anbauten() { kontext.delete(anbau) }
        for anzucht in try anzuchten() { kontext.delete(anzucht) }
        for ernte in try ernten() { kontext.delete(ernte) }
        for artikel in try lagerartikel() { kontext.delete(artikel) }
        for bewegung in try kontext.fetch(FetchDescriptor<Bestandsbewegung>()) { kontext.delete(bewegung) }
        for foto in try kontext.fetch(FetchDescriptor<Pflanzenfoto>()) { kontext.delete(foto) }
        for wunsch in try wuensche() { kontext.delete(wunsch) }
        for steckbrief in try eigeneSteckbriefe() { kontext.delete(steckbrief) }
        for eintrag in try erledigungen() { kontext.delete(eintrag) }
        for arbeit in try arbeiten() { kontext.delete(arbeit) }
        for pflanze in try pflanzen() { kontext.delete(pflanze) }
        for beet in try beete() { kontext.delete(beet) }
        for bereich in try bereiche() { kontext.delete(bereich) }
        for garten in try gaerten() { kontext.delete(garten) }
        for vorlage in try vorlagen() { kontext.delete(vorlage) }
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
