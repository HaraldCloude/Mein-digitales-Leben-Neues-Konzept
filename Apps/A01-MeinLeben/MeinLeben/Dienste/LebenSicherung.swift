// Mein Leben – Sicherung der eigenen Einträge (DATA_MODEL.md 7), seit Etappe ML2: Aufgaben, Verlauf, Vorlagen; seit ML3 eigene Termine.
// Verschlüsselung, Passwort und Datei übernimmt LifeBackup. Neue Felder späterer Versionen müssen optional sein.

import Foundation
import SwiftData

enum LebenSicherung {
    /// 1 = ML2, 2 = ML3 (Termine).
    static let datenVersion = 2

    struct GesicherteAufgabe: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var notiz: String
        var kategorie: String
        var prioritaet: Int
        var status: String
        var dauer: Int
        var faelligAm: Date?
        var wiederholung: String
        var abErledigung: Bool
        var serienbeginn: Date?
        var checkliste: [Checkpunkt]
        var angelegtAm: Date
        var erledigtAm: Date?
    }

    struct GesicherterAbschluss: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var erledigtAm: Date
        var uebersprungen: Bool
        var warFaelligAm: Date?
        var warStatus: String
        var warCheckliste: [Checkpunkt]
        var aufgabe: UUID?
    }

    struct GesicherteVorlage: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var notiz: String
        var kategorie: String
        var prioritaet: Int
        var dauer: Int
        var wiederholung: String
        var abErledigung: Bool
        var schritte: [String]
        var angelegtAm: Date
    }

    struct GesicherterTermin: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var ort: String
        var notiz: String
        var kategorie: String
        var ganztaegig: Bool
        var beginn: Date
        var ende: Date
        var wiederholung: String
        var serienende: Date?
        var ausnahmen: [Date]
        var angelegtAm: Date
    }

    struct Inhalt: Codable, Equatable {
        var aufgaben: [GesicherteAufgabe]
        var abschluesse: [GesicherterAbschluss]
        var vorlagen: [GesicherteVorlage]
        /// Fehlen in Sicherungen der Version 1.
        var termine: [GesicherterTermin]?
    }

    @MainActor static func exportieren(_ kontext: ModelContext) throws -> Data {
        let kodierer = JSONEncoder()
        kodierer.dateEncodingStrategy = .iso8601
        return try kodierer.encode(inhalt(kontext))
    }

    @MainActor static func inhalt(_ kontext: ModelContext) throws -> Inhalt {
        let dienst = AufgabenDienst(kontext: kontext)
        return Inhalt(
            aufgaben: try dienst.aufgaben().map {
                GesicherteAufgabe(kennung: $0.kennung, titel: $0.titel, notiz: $0.notiz, kategorie: $0.kategorie,
                                  prioritaet: $0.prioritaet, status: $0.status, dauer: $0.dauer, faelligAm: $0.faelligAm,
                                  wiederholung: $0.wiederholung, abErledigung: $0.abErledigung, serienbeginn: $0.serienbeginn,
                                  checkliste: $0.checkliste, angelegtAm: $0.angelegtAm, erledigtAm: $0.erledigtAm)
            },
            abschluesse: try dienst.abschluesse().map {
                GesicherterAbschluss(kennung: $0.kennung, titel: $0.titel, erledigtAm: $0.erledigtAm,
                                     uebersprungen: $0.uebersprungen, warFaelligAm: $0.warFaelligAm, warStatus: $0.warStatus,
                                     warCheckliste: $0.warCheckliste, aufgabe: $0.aufgabe?.kennung)
            },
            vorlagen: try dienst.vorlagen().map {
                GesicherteVorlage(kennung: $0.kennung, titel: $0.titel, notiz: $0.notiz, kategorie: $0.kategorie,
                                  prioritaet: $0.prioritaet, dauer: $0.dauer, wiederholung: $0.wiederholung,
                                  abErledigung: $0.abErledigung, schritte: $0.schritte, angelegtAm: $0.angelegtAm)
            },
            termine: try TerminDienst(kontext: kontext).termine().map {
                GesicherterTermin(kennung: $0.kennung, titel: $0.titel, ort: $0.ort, notiz: $0.notiz, kategorie: $0.kategorie,
                                  ganztaegig: $0.ganztaegig, beginn: $0.beginn, ende: $0.ende, wiederholung: $0.wiederholung,
                                  serienende: $0.serienende, ausnahmen: $0.ausnahmen, angelegtAm: $0.angelegtAm)
            })
    }

    /// Ersetzt alle Einträge. Ist die Datei nicht lesbar oder schlägt etwas fehl, bleibt der vorherige Stand.
    @MainActor static func wiederherstellen(_ daten: Data, datenVersion: Int, in kontext: ModelContext) throws {
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        let inhalt = try leser.decode(Inhalt.self, from: daten)
        let dienst = AufgabenDienst(kontext: kontext)
        try dienst.speichernd {
            try dienst.leeren()
            try TerminDienst(kontext: kontext).leeren()
            var aufgaben: [UUID: Aufgabe] = [:]
            for g in inhalt.aufgaben {
                let aufgabe = Aufgabe(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(aufgabe)
                aufgabe.titel = g.titel
                aufgabe.notiz = g.notiz
                aufgabe.kategorie = g.kategorie
                aufgabe.prioritaet = g.prioritaet
                aufgabe.status = g.status
                aufgabe.dauer = g.dauer
                aufgabe.faelligAm = g.faelligAm
                aufgabe.wiederholung = g.wiederholung
                aufgabe.abErledigung = g.abErledigung
                aufgabe.serienbeginn = g.serienbeginn
                aufgabe.checkliste = g.checkliste
                aufgabe.erledigtAm = g.erledigtAm
                aufgaben[g.kennung] = aufgabe
            }
            for g in inhalt.abschluesse {
                let eintrag = Abschluss(kennung: g.kennung)
                kontext.insert(eintrag)
                eintrag.titel = g.titel
                eintrag.erledigtAm = g.erledigtAm
                eintrag.uebersprungen = g.uebersprungen
                eintrag.warFaelligAm = g.warFaelligAm
                eintrag.warStatus = g.warStatus
                eintrag.warCheckliste = g.warCheckliste
                eintrag.aufgabe = g.aufgabe.flatMap { aufgaben[$0] }
            }
            for g in inhalt.vorlagen {
                let vorlage = Aufgabenvorlage(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(vorlage)
                vorlage.titel = g.titel
                vorlage.notiz = g.notiz
                vorlage.kategorie = g.kategorie
                vorlage.prioritaet = g.prioritaet
                vorlage.dauer = g.dauer
                vorlage.wiederholung = g.wiederholung
                vorlage.abErledigung = g.abErledigung
                vorlage.schritte = g.schritte
            }
            for g in inhalt.termine ?? [] {
                let termin = Kalendertermin(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(termin)
                termin.titel = g.titel
                termin.ort = g.ort
                termin.notiz = g.notiz
                termin.kategorie = g.kategorie
                termin.ganztaegig = g.ganztaegig
                termin.beginn = g.beginn
                termin.ende = g.ende
                termin.wiederholung = g.wiederholung
                termin.serienende = g.serienende
                termin.ausnahmen = g.ausnahmen
            }
        }
    }
}
