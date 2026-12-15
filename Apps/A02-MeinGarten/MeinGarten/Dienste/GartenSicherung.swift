// Mein Garten – Sicherung der eigenen Daten (DATA_MODEL.md 7): Beete und Pflanzen.
// Verschlüsselung, Passwort und Datei übernimmt LifeBackup.

import Foundation
import SwiftData

enum GartenSicherung {
    /// Version des Datenmodells (EigeneDatenV1).
    static let datenVersion = 1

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

    struct Inhalt: Codable, Equatable {
        var beete: [GesichertesBeet]
        var pflanzen: [GesichertePflanze]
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
            })
    }

    /// Ersetzt alle Daten durch die gesicherten. Ist die Sicherung nicht lesbar, bleibt alles wie es war.
    @MainActor static func wiederherstellen(_ daten: Data, datenVersion: Int, in kontext: ModelContext) throws {
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        // Version 1 ist die einzige; spätere Versionen stellen hier ältere Sicherungen um.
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
            }
        }
    }
}
