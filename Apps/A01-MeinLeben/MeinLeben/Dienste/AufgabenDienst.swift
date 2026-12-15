// Mein Leben – Aufgaben anlegen, ändern, abhaken, verschieben und löschen; eigene Vorlagen (Etappe ML2).

import Foundation
import LifeTime
import SwiftData

@MainActor
struct AufgabenDienst {
    let kontext: ModelContext
    var zeit = Zeitangaben()

    func aufgaben() throws -> [Aufgabe] { try kontext.fetch(FetchDescriptor<Aufgabe>(sortBy: [SortDescriptor(\.angelegtAm)])) }
    func abschluesse() throws -> [Abschluss] {
        try kontext.fetch(FetchDescriptor<Abschluss>(sortBy: [SortDescriptor(\.erledigtAm, order: .reverse)]))
    }
    func vorlagen() throws -> [Aufgabenvorlage] { try kontext.fetch(FetchDescriptor<Aufgabenvorlage>(sortBy: [SortDescriptor(\.titel)])) }

    @discardableResult
    func sichern(_ entwurf: AufgabeEntwurf, in vorhanden: Aufgabe? = nil) throws -> Aufgabe {
        try speichernd {
            let aufgabe = vorhanden ?? Aufgabe()
            if vorhanden == nil { kontext.insert(aufgabe) }
            entwurf.uebertragen(auf: aufgabe, zeit: zeit)
            return aufgabe
        }
    }

    /// Schließt die Aufgabe ab oder setzt bei einer Serie den nächsten Termin. Es gibt immer nur einen offenen Termin
    /// je Serie; versäumte werden nicht einzeln nachgeholt. Liefert die Kennung des Verlaufseintrags für „Rückgängig“.
    @discardableResult
    func abhaken(_ aufgabe: Aufgabe, uebersprungen: Bool = false, jetzt: Date = Date()) throws -> UUID {
        try speichernd {
            let eintrag = Abschluss()
            kontext.insert(eintrag)
            eintrag.titel = aufgabe.titel
            eintrag.erledigtAm = jetzt
            eintrag.uebersprungen = uebersprungen
            eintrag.warFaelligAm = aufgabe.faelligAm
            eintrag.warStatus = aufgabe.status
            eintrag.warCheckliste = aufgabe.checkliste
            eintrag.aufgabe = aufgabe
            if let naechster = naechsterTermin(aufgabe, uebersprungen: uebersprungen, jetzt: jetzt) {
                aufgabe.faelligAm = naechster
                aufgabe.checkliste = aufgabe.checkliste.map { Checkpunkt(id: $0.id, titel: $0.titel) }
            } else {
                aufgabe.erledigtAm = jetzt
            }
            aufgabe.status = Aufgabenstatus.offen.rawValue
            return eintrag.kennung
        }
    }

    private func naechsterTermin(_ aufgabe: Aufgabe, uebersprungen: Bool, jetzt: Date) -> Date? {
        guard let faellig = aufgabe.faelligAm else { return nil }
        // Wer einen künftigen Termin überspringt, meint den danach.
        let erledigt = uebersprungen ? max(faellig, jetzt) : jetzt
        return aufgabe.abErledigung
            ? zeit.naechsterTermin(aufgabe.rhythmus, faellig: faellig, erledigt: erledigt)
            : zeit.naechsterKalendertermin(aufgabe.rhythmus, anker: aufgabe.serienbeginn ?? faellig, faellig: faellig, erledigt: erledigt)
    }

    /// Nimmt den letzten Abschluss einer Aufgabe zurück.
    func rueckgaengig(_ eintrag: Abschluss) throws {
        guard let aufgabe = eintrag.aufgabe, aufgabe.verlauf.first?.kennung == eintrag.kennung else { return }
        try speichernd {
            aufgabe.faelligAm = eintrag.warFaelligAm
            aufgabe.status = eintrag.warStatus
            aufgabe.checkliste = eintrag.warCheckliste
            aufgabe.erledigtAm = nil
            kontext.delete(eintrag)
        }
    }

    /// Verschiebt nur diesen Termin; der Takt einer Serie bleibt.
    func aufMorgen(_ aufgabe: Aufgabe, jetzt: Date = Date()) throws {
        guard let morgen = zeit.kalender.date(byAdding: .day, value: 1, to: jetzt) else { return }
        try speichernd { aufgabe.faelligAm = zeit.tagesmitte(morgen) }
    }

    func setze(_ status: Aufgabenstatus, bei aufgabe: Aufgabe) throws {
        try speichernd { aufgabe.status = status.rawValue }
    }

    func schalte(_ punkt: Checkpunkt, bei aufgabe: Aufgabe) throws {
        try speichernd {
            aufgabe.checkliste = aufgabe.checkliste.map {
                $0.id == punkt.id ? Checkpunkt(id: $0.id, titel: $0.titel, erledigt: !$0.erledigt) : $0
            }
        }
    }

    /// Wie viele weitere Termine einer Serie seit dem offenen dazugekommen sind.
    func versaeumt(_ aufgabe: Aufgabe, jetzt: Date) -> Int {
        guard !aufgabe.abErledigung, let faellig = aufgabe.faelligAm else { return 0 }
        return zeit.versaeumteTermine(aufgabe.rhythmus, anker: aufgabe.serienbeginn ?? faellig, faellig: faellig, jetzt: jetzt)
    }

    func alsVorlage(_ aufgabe: Aufgabe) throws {
        try speichernd {
            let vorlage = Aufgabenvorlage()
            kontext.insert(vorlage)
            vorlage.titel = aufgabe.titel
            vorlage.notiz = aufgabe.notiz
            vorlage.kategorie = aufgabe.kategorie
            vorlage.prioritaet = aufgabe.prioritaet
            vorlage.dauer = aufgabe.dauer
            vorlage.wiederholung = aufgabe.wiederholung
            vorlage.abErledigung = aufgabe.abErledigung
            vorlage.schritte = aufgabe.checkliste.map(\.titel)
        }
    }

    /// Der Verlauf bleibt mit dem Titel erhalten.
    func loeschen(_ aufgabe: Aufgabe) throws {
        try speichernd {
            for eintrag in aufgabe.abschluesse ?? [] { eintrag.aufgabe = nil }
            kontext.delete(aufgabe)
        }
    }

    func loeschen(_ vorlage: Aufgabenvorlage) throws { try speichernd { kontext.delete(vorlage) } }

    /// Löscht ohne zu speichern, damit das Wiederherstellen einer Sicherung ganz oder gar nicht passiert.
    func leeren() throws {
        for eintrag in try abschluesse() { kontext.delete(eintrag) }
        for aufgabe in try aufgaben() { kontext.delete(aufgabe) }
        for vorlage in try vorlagen() { kontext.delete(vorlage) }
    }

    func speichernd<T>(_ arbeit: () throws -> T) throws -> T { try kontext.speichernd(arbeit) }
}

extension ModelContext {
    /// Speichert am Ende; schlägt etwas fehl, bleibt der vorherige Stand.
    func speichernd<T>(_ arbeit: () throws -> T) throws -> T {
        do {
            let ergebnis = try arbeit()
            try save()
            return ergebnis
        } catch {
            rollback()
            throw error
        }
    }
}
