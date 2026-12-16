// Mein Garten – Sicherung der eigenen Daten (DATA_MODEL.md 7): Gärten, Bereiche, Beete, Vorlagen, Pflanzen, Arbeiten und Verlauf.
// Verschlüsselung, Passwort und Datei übernimmt LifeBackup.

import Foundation
import SwiftData

enum GartenSicherung {
    /// 1 = MG1 (Beete, Pflanzen), 2 = MG2 (dazu Arbeiten und Verlauf), 3 = MG4 (dazu Gärten, Bereiche, Vorlagen, Archiv),
    /// 4 = MG5 (dazu Bestandsverlauf, Fotos, Wunschliste, eigene Steckbriefe).
    static let datenVersion = 4

    struct GesicherterGarten: Codable, Equatable {
        var kennung: UUID
        var name: String
        var arten: String
        var groesse: Double?
        var adresse: String
        var licht: String?
        var ausrichtung: String?
        var mikroklima: String
        var zugang: String
        var wetterort: String?
        var notiz: String
        var favorit: Bool
        var archiviertAm: Date?
        var angelegtAm: Date
    }

    struct GesicherterBereich: Codable, Equatable {
        var kennung: UUID
        var name: String
        var art: String
        var groesse: Double?
        var licht: String?
        var notiz: String
        var angelegtAm: Date
        var garten: UUID?
        var eltern: UUID?
    }

    struct GesicherteVorlage: Codable, Equatable {
        var kennung: UUID
        var name: String
        var typen: String
        var groesse: Double?
        var lage: String?
        var ziel: String
        var zugang: String
        var hoehe: Double?
        var notiz: String
        var angelegtAm: Date
    }

    struct GesichertesBeet: Codable, Equatable {
        var kennung: UUID
        var name: String
        var art: String
        var groesse: Double?
        var lage: String?
        var notiz: String
        var angelegtAm: Date
        // Ab hier fehlt alles in Sicherungen der Versionen 1 und 2.
        var typen: String?
        var hoehe: Double?
        var ziel: String?
        var zugang: String?
        var favorit: Bool?
        var archiviertAm: Date?
        var garten: UUID?
        var bereich: UUID?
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
        /// Fehlt bis Version 3.
        var steckbrief: String?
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
        /// Fehlen in Sicherungen der Versionen 1 und 2.
        var garten: UUID?
        var bereich: UUID?
    }

    struct GesicherteErledigung: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var wofuer: String?
        var erledigtAm: Date
        var warFaelligAm: Date
        var arbeit: UUID?
    }

    struct GesicherteBewegung: Codable, Equatable {
        var kennung: UUID
        var art: String
        var menge: Int
        var datum: Date
        var notiz: String
        var angelegtAm: Date
        var pflanze: UUID?
    }

    struct GesichertesFoto: Codable, Equatable {
        var kennung: UUID
        var aufgenommenAm: Date
        var bild: Data
        var pflanze: UUID?
    }

    struct GesicherterWunsch: Codable, Equatable {
        var kennung: UUID
        var name: String
        var sorte: String
        var anzahl: Int
        var dringlichkeit: Int
        var steckbrief: String
        var beet: UUID?
        var notiz: String
        var angelegtAm: Date
    }

    struct GesicherterSteckbrief: Codable, Equatable {
        var steckbrief: Steckbrief
        var angelegtAm: Date
    }

    struct Inhalt: Codable, Equatable {
        var beete: [GesichertesBeet]
        var pflanzen: [GesichertePflanze]
        /// Fehlen in Sicherungen der Version 1.
        var arbeiten: [GesicherteArbeit]?
        var erledigungen: [GesicherteErledigung]?
        /// Fehlen in Sicherungen der Versionen 1 und 2.
        var gaerten: [GesicherterGarten]?
        var bereiche: [GesicherterBereich]?
        var vorlagen: [GesicherteVorlage]?
        /// Fehlen bis Version 3.
        var bewegungen: [GesicherteBewegung]?
        var fotos: [GesichertesFoto]?
        var wuensche: [GesicherterWunsch]?
        var steckbriefe: [GesicherterSteckbrief]?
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
                                notiz: $0.notiz, angelegtAm: $0.angelegtAm, typen: $0.typen, hoehe: $0.hoehe, ziel: $0.ziel,
                                zugang: $0.zugang, favorit: $0.favorit, archiviertAm: $0.archiviertAm,
                                garten: $0.garten?.kennung, bereich: $0.bereich?.kennung)
            },
            pflanzen: try dienst.pflanzen().map {
                GesichertePflanze(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, anzahl: $0.anzahl,
                                  gepflanztAm: $0.gepflanztAm, status: $0.status, frostempfindlich: $0.frostempfindlich,
                                  notiz: $0.notiz, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung, steckbrief: $0.steckbrief)
            },
            arbeiten: try dienst.arbeiten().map {
                GesicherteArbeit(kennung: $0.kennung, titel: $0.titel, art: $0.art, faelligAm: $0.faelligAm,
                                 wiederholung: $0.wiederholung, erinnern: $0.erinnern, abgeschlossen: $0.abgeschlossen,
                                 angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung, pflanze: $0.pflanze?.kennung,
                                 garten: $0.garten?.kennung, bereich: $0.bereich?.kennung)
            },
            erledigungen: try dienst.erledigungen().map {
                GesicherteErledigung(kennung: $0.kennung, titel: $0.titel, wofuer: $0.wofuer, erledigtAm: $0.erledigtAm,
                                     warFaelligAm: $0.warFaelligAm, arbeit: $0.arbeit?.kennung)
            },
            gaerten: try dienst.gaerten().map {
                GesicherterGarten(kennung: $0.kennung, name: $0.name, arten: $0.arten, groesse: $0.groesse, adresse: $0.adresse,
                                  licht: $0.licht, ausrichtung: $0.ausrichtung, mikroklima: $0.mikroklima, zugang: $0.zugang,
                                  wetterort: $0.wetterort, notiz: $0.notiz, favorit: $0.favorit,
                                  archiviertAm: $0.archiviertAm, angelegtAm: $0.angelegtAm)
            },
            bereiche: try dienst.bereiche().map {
                GesicherterBereich(kennung: $0.kennung, name: $0.name, art: $0.art, groesse: $0.groesse, licht: $0.licht,
                                   notiz: $0.notiz, angelegtAm: $0.angelegtAm, garten: $0.garten?.kennung, eltern: $0.eltern?.kennung)
            },
            vorlagen: try dienst.vorlagen().map {
                GesicherteVorlage(kennung: $0.kennung, name: $0.name, typen: $0.typen, groesse: $0.groesse, lage: $0.lage,
                                  ziel: $0.ziel, zugang: $0.zugang, hoehe: $0.hoehe, notiz: $0.notiz, angelegtAm: $0.angelegtAm)
            },
            bewegungen: try kontext.fetch(FetchDescriptor<Bestandsbewegung>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesicherteBewegung(kennung: $0.kennung, art: $0.art, menge: $0.menge, datum: $0.datum, notiz: $0.notiz,
                                   angelegtAm: $0.angelegtAm, pflanze: $0.pflanze?.kennung)
            },
            fotos: try kontext.fetch(FetchDescriptor<Pflanzenfoto>(sortBy: [SortDescriptor(\.aufgenommenAm)])).map {
                GesichertesFoto(kennung: $0.kennung, aufgenommenAm: $0.aufgenommenAm, bild: $0.bild, pflanze: $0.pflanze?.kennung)
            },
            wuensche: try dienst.wuensche().map {
                GesicherterWunsch(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, anzahl: $0.anzahl, dringlichkeit: $0.dringlichkeit,
                                  steckbrief: $0.steckbrief, beet: $0.beet, notiz: $0.notiz, angelegtAm: $0.angelegtAm)
            },
            steckbriefe: try dienst.eigeneSteckbriefe().compactMap { e in
                e.steckbrief.map { GesicherterSteckbrief(steckbrief: $0, angelegtAm: e.angelegtAm) }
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
            var gaerten: [UUID: Garten] = [:]
            for g in inhalt.gaerten ?? [] {
                let garten = Garten(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(garten)
                garten.name = g.name
                garten.arten = g.arten
                garten.groesse = g.groesse
                garten.adresse = g.adresse
                garten.licht = g.licht
                garten.ausrichtung = g.ausrichtung
                garten.mikroklima = g.mikroklima
                garten.zugang = g.zugang
                garten.wetterort = g.wetterort
                garten.notiz = g.notiz
                garten.favorit = g.favorit
                garten.archiviertAm = g.archiviertAm
                gaerten[g.kennung] = garten
            }
            var bereiche: [UUID: Gartenbereich] = [:]
            for g in inhalt.bereiche ?? [] {
                let bereich = Gartenbereich(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(bereich)
                bereich.name = g.name
                bereich.art = g.art
                bereich.groesse = g.groesse
                bereich.licht = g.licht
                bereich.notiz = g.notiz
                bereich.garten = g.garten.flatMap { gaerten[$0] }
                bereiche[g.kennung] = bereich
            }
            for g in inhalt.bereiche ?? [] { bereiche[g.kennung]?.eltern = g.eltern.flatMap { bereiche[$0] } }
            for g in inhalt.vorlagen ?? [] {
                let vorlage = Beetvorlage(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(vorlage)
                vorlage.name = g.name
                vorlage.typen = g.typen
                vorlage.groesse = g.groesse
                vorlage.lage = g.lage
                vorlage.ziel = g.ziel
                vorlage.zugang = g.zugang
                vorlage.hoehe = g.hoehe
                vorlage.notiz = g.notiz
            }
            var beete: [UUID: Beet] = [:]
            for g in inhalt.beete {
                let beet = Beet(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(beet)
                beet.name = g.name
                beet.art = g.art
                beet.groesse = g.groesse
                beet.lage = g.lage
                beet.notiz = g.notiz
                beet.typen = g.typen ?? ""
                beet.hoehe = g.hoehe
                beet.ziel = g.ziel ?? ""
                beet.zugang = g.zugang ?? ""
                beet.favorit = g.favorit ?? false
                beet.archiviertAm = g.archiviertAm
                beet.garten = g.garten.flatMap { gaerten[$0] }
                beet.bereich = g.bereich.flatMap { bereiche[$0] }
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
                pflanze.steckbrief = g.steckbrief ?? ""
                pflanzen[g.kennung] = pflanze
            }
            for g in inhalt.bewegungen ?? [] {
                let bewegung = Bestandsbewegung(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(bewegung)
                (bewegung.art, bewegung.menge, bewegung.datum, bewegung.notiz) = (g.art, g.menge, g.datum, g.notiz)
                bewegung.pflanze = g.pflanze.flatMap { pflanzen[$0] }
            }
            for g in inhalt.fotos ?? [] {
                let foto = Pflanzenfoto(kennung: g.kennung, aufgenommenAm: g.aufgenommenAm, bild: g.bild)
                kontext.insert(foto)
                foto.pflanze = g.pflanze.flatMap { pflanzen[$0] }
            }
            for g in inhalt.wuensche ?? [] {
                let wunsch = Pflanzenwunsch(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(wunsch)
                (wunsch.name, wunsch.sorte, wunsch.anzahl, wunsch.dringlichkeit) = (g.name, g.sorte, g.anzahl, g.dringlichkeit)
                (wunsch.steckbrief, wunsch.beet, wunsch.notiz) = (g.steckbrief, g.beet, g.notiz)
            }
            for g in inhalt.steckbriefe ?? [] { kontext.insert(EigenerSteckbrief(g.steckbrief, angelegtAm: g.angelegtAm)) }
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
                arbeit.garten = g.garten.flatMap { gaerten[$0] }
                arbeit.bereich = g.bereich.flatMap { bereiche[$0] }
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
            try dienst.beeteUebernehmen()
        }
    }
}
