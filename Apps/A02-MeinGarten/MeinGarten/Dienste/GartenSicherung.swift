// Mein Garten – Sicherung der eigenen Daten (DATA_MODEL.md 7): Beete, Pflanzen, Arbeiten und Verlauf.
// Verschlüsselung, Passwort und Datei übernimmt LifeBackup.

import Foundation
import SwiftData

enum GartenSicherung {
    /// 1 = MG1 (Beete, Pflanzen), 2 = MG2 (dazu Arbeiten und Verlauf).
    static let datenVersion = 2

    struct GesichertesBeet: Codable, Equatable {
        var kennung: UUID
        var name: String
        var art: String
        var groesse: Double?
        var lage: String?
        var notiz: String
        var angelegtAm: Date
    }

    struct GesichertePflanze: Codable, Equatable {
        var kennung: UUID
        var name: String
        var sorte: String
        var anzahl: Int
        var gepflanztAm: Date?
        var status: String
        var frostempfindlich: Bool
        var notiz: String
        var angelegtAm: Date
        /// Kennung des Beetes; `nil` = ohne Beet.
        var beet: UUID?
    }

    struct GesicherteArbeit: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var art: String
        var faelligAm: Date
        var wiederholung: String
        var erinnern: Bool
        var abgeschlossen: Bool
        var angelegtAm: Date
        var beet: UUID?
        var pflanze: UUID?
    }

    struct GesicherteErledigung: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var wofuer: String?
        var erledigtAm: Date
        var warFaelligAm: Date
        var arbeit: UUID?
    }

    struct Inhalt: Codable, Equatable {
        var beete: [GesichertesBeet]
        var pflanzen: [GesichertePflanze]
        /// Fehlen in Sicherungen der Version 1.
        var arbeiten: [GesicherteArbeit]?
        var erledigungen: [GesicherteErledigung]?
    }

    @MainActor static func exportieren(_ kontext: ModelContext) throws -> Data {
        let kodierer = JSONEncoder()
        kodierer.dateEncodingStrategy = .iso8601
        return try kodierer.encode(inhalt(kontext))
    }

    @MainActor static func inhalt(_ kontext: ModelContext) throws -> Inhalt {
        let dienst = GartenDienst(kontext: kontext)
        return Inhalt(
            beete: try dienst.beete().map {
                GesichertesBeet(kennung: $0.kennung, name: $0.name, art: $0.art, groesse: $0.groesse, lage: $0.lage,
                                notiz: $0.notiz, angelegtAm: $0.angelegtAm)
            },
            pflanzen: try dienst.pflanzen().map {
                GesichertePflanze(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, anzahl: $0.anzahl,
                                  gepflanztAm: $0.gepflanztAm, status: $0.status, frostempfindlich: $0.frostempfindlich,
                                  notiz: $0.notiz, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung)
            },
            arbeiten: try dienst.arbeiten().map {
                GesicherteArbeit(kennung: $0.kennung, titel: $0.titel, art: $0.art, faelligAm: $0.faelligAm,
                                 wiederholung: $0.wiederholung, erinnern: $0.erinnern, abgeschlossen: $0.abgeschlossen,
                                 angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung, pflanze: $0.pflanze?.kennung)
            },
            erledigungen: try dienst.erledigungen().map {
                GesicherteErledigung(kennung: $0.kennung, titel: $0.titel, wofuer: $0.wofuer, erledigtAm: $0.erledigtAm,
                                     warFaelligAm: $0.warFaelligAm, arbeit: $0.arbeit?.kennung)
            })
    }

    /// Ersetzt alle Daten durch die gesicherten. Ist die Sicherung nicht lesbar, bleibt alles wie es war.
    @MainActor static func wiederherstellen(_ daten: Data, datenVersion: Int, in kontext: ModelContext) throws {
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        let inhalt = try leser.decode(Inhalt.self, from: daten)
        let dienst = GartenDienst(kontext: kontext)
        try dienst.speichernd {
            try dienst.leeren()
            var beete: [UUID: Beet] = [:]
            for g in inhalt.beete {
                let beet = Beet(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(beet)
                beet.name = g.name
                beet.art = g.art
                beet.groesse = g.groesse
                beet.lage = g.lage
                beet.notiz = g.notiz
                beete[g.kennung] = beet
            }
            var pflanzen: [UUID: Pflanze] = [:]
            for g in inhalt.pflanzen {
                let pflanze = Pflanze(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(pflanze)
                pflanze.name = g.name
                pflanze.sorte = g.sorte
                pflanze.anzahl = g.anzahl
                pflanze.gepflanztAm = g.gepflanztAm
                pflanze.status = g.status
                pflanze.frostempfindlich = g.frostempfindlich
                pflanze.notiz = g.notiz
                pflanze.beet = g.beet.flatMap { beete[$0] }
                pflanzen[g.kennung] = pflanze
            }
            var arbeiten: [UUID: Gartenarbeit] = [:]
            for g in inhalt.arbeiten ?? [] {
                let arbeit = Gartenarbeit(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(arbeit)
                arbeit.titel = g.titel
                arbeit.art = g.art
                arbeit.faelligAm = g.faelligAm
                arbeit.wiederholung = g.wiederholung
                arbeit.erinnern = g.erinnern
                arbeit.abgeschlossen = g.abgeschlossen
                arbeit.beet = g.beet.flatMap { beete[$0] }
                arbeit.pflanze = g.pflanze.flatMap { pflanzen[$0] }
                arbeiten[g.kennung] = arbeit
            }
            for g in inhalt.erledigungen ?? [] {
                let eintrag = Erledigung(kennung: g.kennung)
                kontext.insert(eintrag)
                eintrag.titel = g.titel
                eintrag.wofuer = g.wofuer
                eintrag.erledigtAm = g.erledigtAm
                eintrag.warFaelligAm = g.warFaelligAm
                eintrag.arbeit = g.arbeit.flatMap { arbeiten[$0] }
            }
        }
    }
}
