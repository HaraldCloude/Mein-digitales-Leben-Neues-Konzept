// Mein Garten – Sicherung der eigenen Daten (DATA_MODEL.md 7): Gärten, Bereiche, Beete, Vorlagen, Pflanzen, Arbeiten und Verlauf.
// Verschlüsselung, Passwort und Datei übernimmt LifeBackup.

import Foundation
import SwiftData

enum GartenSicherung {
    /// 1 = MG1 (Beete, Pflanzen), 2 = MG2 (dazu Arbeiten und Verlauf), 3 = MG4 (dazu Gärten, Bereiche, Vorlagen, Archiv),
    /// 4 = MG5 (dazu Bestandsverlauf, Fotos, Wunschliste, eigene Steckbriefe),
    /// 5 = MG7 (dazu Ernten mit Verwendung und Fotos, Gartenbestand mit Buchungen, Keimtests und Ausleihen),
    /// 6 = MG8 (dazu Anbauplan und Anzucht),
    /// 7 = MG9 (dazu Arbeitsvorlagen, Dauer und Anleitung, Wasser, Boden und Kompost),
    /// 8 = MG10 (dazu Gartenplan und Pflanzplan),
    /// 9 = MG11 (dazu Blühbeobachtungen und Staudenkombinationen),
    /// 10 = MG12 (dazu Gesundheitsfälle, Gartentagebuch mit früheren Fassungen und Papierkorb, Fotos dazu).
    static let datenVersion = 10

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
        /// Fehlen bis Version 7.
        var planBreite: Double?
        var planTiefe: Double?
        var planNord: Double?
        var planEbenen: [Planebene]?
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
        /// Fehlen bis Version 6.
        var bodenart: String?
        var humus: String?
        var verdichtung: String?
        var wasserabzug: String?
        var bodennotiz: String?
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
        /// Fehlen bis Version 6.
        var vorlage: String?
        var anleitung: String?
        var geplanteMinuten: Int?
        var zeitSeit: Date?
        var zeitGesammelt: Double?
    }

    struct GesicherteErledigung: Codable, Equatable {
        var kennung: UUID
        var titel: String
        var wofuer: String?
        var erledigtAm: Date
        var warFaelligAm: Date
        var arbeit: UUID?
        /// Fehlen bis Version 6.
        var art: String?
        var minuten: Int?
        var geplanteMinuten: Int?
        var personen: Int?
        var teilweise: Bool?
        var notiz: String?
        var geaendertAm: Date?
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
        /// Fehlt bis Version 4.
        var ernte: UUID?
    }

    struct GesicherteErnte: Codable, Equatable {
        var kennung: UUID
        var name: String
        var sorte: String
        var beetName: String
        var datum: Date
        var menge: Double
        var einheit: String
        var qualitaet: String?
        var verlust: Double
        var verlustgrund: String
        var notiz: String
        var angelegtAm: Date
        var pflanze: UUID?
        var beet: UUID?
    }

    struct GesicherteVerwendung: Codable, Equatable {
        var kennung: UUID
        var art: String
        var menge: Double
        var datum: Date
        var notiz: String
        var angelegtAm: Date
        var ernte: UUID?
    }

    struct GesicherterArtikel: Codable, Equatable {
        var kennung: UUID
        var name: String
        var gruppe: String
        var charge: String
        var menge: Double
        var einheit: String
        var mindestbestand: Double?
        var lagerort: String
        var haltbarBis: Date?
        var notiz: String
        var angelegtAm: Date
    }

    struct GesicherteLagerbewegung: Codable, Equatable {
        var kennung: UUID
        var art: String
        var menge: Double
        var datum: Date
        var notiz: String
        var angelegtAm: Date
        var artikel: UUID?
    }

    struct GesicherterKeimtest: Codable, Equatable {
        var kennung: UUID
        var datum: Date
        var geprueft: Int
        var gekeimt: Int
        var notiz: String
        var angelegtAm: Date
        var artikel: UUID?
    }

    struct GesicherteAusleihe: Codable, Equatable {
        var kennung: UUID
        var an: String
        var seit: Date
        var zurueckAm: Date?
        var notiz: String
        var angelegtAm: Date
        var artikel: UUID?
    }

    struct GesicherterAnbau: Codable, Equatable {
        var kennung: UUID
        var name: String
        var sorte: String
        var steckbrief: String
        var beginn: Date
        var ende: Date?
        var stand: String
        var anzahl: Int?
        var notiz: String
        var beetName: String
        var angelegtAm: Date
        var beet: UUID?
        var pflanze: UUID?
    }

    struct GesicherteAnzucht: Codable, Equatable {
        var kennung: UUID
        var name: String
        var sorte: String
        var steckbrief: String
        var gesaetAm: Date
        var gesaet: Int
        var gekeimt: Int?
        var gekeimtAm: Date?
        var pikiertAm: Date?
        var verloren: Int
        var ausgepflanzt: Int
        var ort: String
        var notiz: String
        var beendet: Bool
        var saatgutName: String
        var angelegtAm: Date
        var saatgut: UUID?
    }

    struct GesicherteArbeitsvorlage: Codable, Equatable {
        var kennung: UUID
        var name: String
        var art: String
        var schritte: String
        var werkzeug: String
        var material: String
        var sicherheit: String
        var schnittrecht: Bool
        var frostfrei: Bool
        var minuten: Int?
        var angelegtAm: Date
    }

    struct GesicherterWassereintrag: Codable, Equatable {
        var kennung: UUID
        var art: String
        var menge: Double
        var datum: Date
        var quelle: String?
        var notiz: String
        var ortName: String
        var angelegtAm: Date
        var beet: UUID?
        var garten: UUID?
    }

    struct GesicherteMessung: Codable, Equatable {
        var kennung: UUID
        var groesse: String
        var eigenerName: String
        var wert: Double
        var einheit: String
        var datum: Date
        var verfahren: String
        var tiefe: Double?
        var notiz: String
        var beetName: String
        var angelegtAm: Date
        var beet: UUID?
    }

    struct GesicherteGabe: Codable, Equatable {
        var kennung: UUID
        var art: String
        var name: String
        var menge: Double?
        var einheit: String
        var datum: Date
        var ausBestand: Bool
        var notiz: String
        var beetName: String
        var angelegtAm: Date
        var beet: UUID?
    }

    struct GesicherterKompost: Codable, Equatable {
        var kennung: UUID
        var name: String
        var ort: String
        var begonnenAm: Date
        var phase: String
        var notiz: String
        var angelegtAm: Date
    }

    struct GesichertesKompostereignis: Codable, Equatable {
        var kennung: UUID
        var art: String
        var wert: Double?
        var datum: Date
        var notiz: String
        var angelegtAm: Date
        var kompost: UUID?
    }

    struct GesichertesPlanobjekt: Codable, Equatable {
        var werte: Planwerte
        var angelegtAm: Date
        var garten: UUID?
    }

    struct GesichertePflanzgruppe: Codable, Equatable {
        var werte: Pflanzwerte
        var angelegtAm: Date
        var beet: UUID?
    }

    struct GesicherteBluete: Codable, Equatable {
        var kennung: UUID
        var beginn: Date
        var ende: Date?
        var notiz: String
        var angelegtAm: Date
        var pflanze: UUID?
    }

    struct GesicherteMischung: Codable, Equatable {
        var werte: Mischungswerte
        var angelegtAm: Date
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
        /// Fehlen bis Version 4.
        var ernten: [GesicherteErnte]?
        var verwendungen: [GesicherteVerwendung]?
        var artikel: [GesicherterArtikel]?
        var lagerbewegungen: [GesicherteLagerbewegung]?
        var keimtests: [GesicherterKeimtest]?
        var ausleihen: [GesicherteAusleihe]?
        /// Fehlen bis Version 5.
        var anbauten: [GesicherterAnbau]?
        var anzuchten: [GesicherteAnzucht]?
        /// Fehlen bis Version 6.
        var arbeitsvorlagen: [GesicherteArbeitsvorlage]?
        var wasser: [GesicherterWassereintrag]?
        var messungen: [GesicherteMessung]?
        var gaben: [GesicherteGabe]?
        var komposte: [GesicherterKompost]?
        var kompostereignisse: [GesichertesKompostereignis]?
        /// Fehlen bis Version 7.
        var planobjekte: [GesichertesPlanobjekt]?
        var pflanzgruppen: [GesichertePflanzgruppe]?
        /// Fehlen bis Version 8.
        var blueten: [GesicherteBluete]?
        var mischungen: [GesicherteMischung]?
        /// Fehlen bis Version 9.
        var faelle: [GesicherterFall]?
        var tagebuch: [GesicherterEintrag]?
        var bilder: [GesichertesBild]?
    }

    struct GesicherterFall: Codable, Equatable {
        var werte: Fallwerte
        var angelegtAm: Date
    }

    struct GesicherterEintrag: Codable, Equatable {
        var werte: Eintragswerte
        var fassungen: [Fassung]
        var geloeschtAm: Date?
        var geaendertAm: Date?
        var angelegtAm: Date
    }

    struct GesichertesBild: Codable, Equatable {
        var kennung: UUID
        var aufgenommenAm: Date
        var bild: Data
        var zu: UUID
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
                                garten: $0.garten?.kennung, bereich: $0.bereich?.kennung,
                                bodenart: $0.bodenart, humus: $0.humus, verdichtung: $0.verdichtung, wasserabzug: $0.wasserabzug, bodennotiz: $0.bodennotiz)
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
                                 garten: $0.garten?.kennung, bereich: $0.bereich?.kennung, vorlage: $0.vorlage,
                                 anleitung: $0.anleitung, geplanteMinuten: $0.geplanteMinuten, zeitSeit: $0.zeitSeit, zeitGesammelt: $0.zeitGesammelt)
            },
            erledigungen: try dienst.erledigungen().map {
                GesicherteErledigung(kennung: $0.kennung, titel: $0.titel, wofuer: $0.wofuer, erledigtAm: $0.erledigtAm,
                                     warFaelligAm: $0.warFaelligAm, arbeit: $0.arbeit?.kennung, art: $0.art, minuten: $0.minuten,
                                     geplanteMinuten: $0.geplanteMinuten, personen: $0.personen, teilweise: $0.teilweise, notiz: $0.notiz,
                                     geaendertAm: $0.geaendertAm)
            },
            gaerten: try dienst.gaerten().map {
                GesicherterGarten(kennung: $0.kennung, name: $0.name, arten: $0.arten, groesse: $0.groesse, adresse: $0.adresse,
                                  licht: $0.licht, ausrichtung: $0.ausrichtung, mikroklima: $0.mikroklima, zugang: $0.zugang,
                                  wetterort: $0.wetterort, notiz: $0.notiz, favorit: $0.favorit,
                                  archiviertAm: $0.archiviertAm, angelegtAm: $0.angelegtAm, planBreite: $0.planBreite, planTiefe: $0.planTiefe,
                                  planNord: $0.planNord, planEbenen: $0.planEbenen == nil ? nil : $0.ebenen)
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
                GesichertesFoto(kennung: $0.kennung, aufgenommenAm: $0.aufgenommenAm, bild: $0.bild, pflanze: $0.pflanze?.kennung, ernte: $0.ernte?.kennung)
            },
            wuensche: try dienst.wuensche().map {
                GesicherterWunsch(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, anzahl: $0.anzahl, dringlichkeit: $0.dringlichkeit,
                                  steckbrief: $0.steckbrief, beet: $0.beet, notiz: $0.notiz, angelegtAm: $0.angelegtAm)
            },
            steckbriefe: try dienst.eigeneSteckbriefe().compactMap { e in
                e.steckbrief.map { GesicherterSteckbrief(steckbrief: $0, angelegtAm: e.angelegtAm) }
            },
            ernten: try dienst.ernten().map {
                GesicherteErnte(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, beetName: $0.beetName, datum: $0.datum, menge: $0.menge,
                                einheit: $0.einheit, qualitaet: $0.qualitaet, verlust: $0.verlust, verlustgrund: $0.verlustgrund,
                                notiz: $0.notiz, angelegtAm: $0.angelegtAm, pflanze: $0.pflanze?.kennung, beet: $0.beet?.kennung)
            },
            verwendungen: try kontext.fetch(FetchDescriptor<Verwendung>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesicherteVerwendung(kennung: $0.kennung, art: $0.art, menge: $0.menge, datum: $0.datum, notiz: $0.notiz,
                                     angelegtAm: $0.angelegtAm, ernte: $0.ernte?.kennung)
            },
            artikel: try dienst.lagerartikel().map {
                GesicherterArtikel(kennung: $0.kennung, name: $0.name, gruppe: $0.gruppe, charge: $0.charge, menge: $0.menge,
                                   einheit: $0.einheit, mindestbestand: $0.mindestbestand, lagerort: $0.lagerort,
                                   haltbarBis: $0.haltbarBis, notiz: $0.notiz, angelegtAm: $0.angelegtAm)
            },
            lagerbewegungen: try kontext.fetch(FetchDescriptor<Lagerbewegung>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesicherteLagerbewegung(kennung: $0.kennung, art: $0.art, menge: $0.menge, datum: $0.datum, notiz: $0.notiz,
                                        angelegtAm: $0.angelegtAm, artikel: $0.artikel?.kennung)
            },
            keimtests: try kontext.fetch(FetchDescriptor<Keimtest>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesicherterKeimtest(kennung: $0.kennung, datum: $0.datum, geprueft: $0.geprueft, gekeimt: $0.gekeimt, notiz: $0.notiz,
                                    angelegtAm: $0.angelegtAm, artikel: $0.artikel?.kennung)
            },
            ausleihen: try kontext.fetch(FetchDescriptor<Ausleihe>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesicherteAusleihe(kennung: $0.kennung, an: $0.an, seit: $0.seit, zurueckAm: $0.zurueckAm, notiz: $0.notiz,
                                   angelegtAm: $0.angelegtAm, artikel: $0.artikel?.kennung)
            },
            anbauten: try dienst.anbauten().map {
                GesicherterAnbau(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, steckbrief: $0.steckbrief, beginn: $0.beginn, ende: $0.ende,
                                 stand: $0.stand, anzahl: $0.anzahl, notiz: $0.notiz, beetName: $0.beetName, angelegtAm: $0.angelegtAm,
                                 beet: $0.beet?.kennung, pflanze: $0.pflanze?.kennung)
            },
            anzuchten: try dienst.anzuchten().map {
                GesicherteAnzucht(kennung: $0.kennung, name: $0.name, sorte: $0.sorte, steckbrief: $0.steckbrief, gesaetAm: $0.gesaetAm,
                                  gesaet: $0.gesaet, gekeimt: $0.gekeimt, gekeimtAm: $0.gekeimtAm, pikiertAm: $0.pikiertAm,
                                  verloren: $0.verloren, ausgepflanzt: $0.ausgepflanzt, ort: $0.ort, notiz: $0.notiz, beendet: $0.beendet,
                                  saatgutName: $0.saatgutName, angelegtAm: $0.angelegtAm, saatgut: $0.saatgut?.kennung)
            },
            arbeitsvorlagen: try dienst.eigeneVorlagen().map {
                GesicherteArbeitsvorlage(kennung: $0.kennung, name: $0.name, art: $0.art, schritte: $0.schritte, werkzeug: $0.werkzeug, material: $0.material,
                                         sicherheit: $0.sicherheit, schnittrecht: $0.schnittrecht, frostfrei: $0.frostfrei, minuten: $0.minuten, angelegtAm: $0.angelegtAm)
            },
            wasser: try dienst.wasser().map {
                GesicherterWassereintrag(kennung: $0.kennung, art: $0.art, menge: $0.menge, datum: $0.datum, quelle: $0.quelle, notiz: $0.notiz,
                                         ortName: $0.ortName, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung, garten: $0.garten?.kennung)
            },
            messungen: try dienst.messungen().map {
                GesicherteMessung(kennung: $0.kennung, groesse: $0.groesse, eigenerName: $0.eigenerName, wert: $0.wert, einheit: $0.einheit, datum: $0.datum,
                                  verfahren: $0.verfahren, tiefe: $0.tiefe, notiz: $0.notiz, beetName: $0.beetName, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung)
            },
            gaben: try dienst.gaben().map {
                GesicherteGabe(kennung: $0.kennung, art: $0.art, name: $0.name, menge: $0.menge, einheit: $0.einheit, datum: $0.datum,
                               ausBestand: $0.ausBestand, notiz: $0.notiz, beetName: $0.beetName, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung)
            },
            komposte: try dienst.komposte().map {
                GesicherterKompost(kennung: $0.kennung, name: $0.name, ort: $0.ort, begonnenAm: $0.begonnenAm, phase: $0.phase, notiz: $0.notiz,
                                   angelegtAm: $0.angelegtAm)
            },
            kompostereignisse: try kontext.fetch(FetchDescriptor<Kompostereignis>(sortBy: [SortDescriptor(\.angelegtAm)])).map {
                GesichertesKompostereignis(kennung: $0.kennung, art: $0.art, wert: $0.wert, datum: $0.datum, notiz: $0.notiz, angelegtAm: $0.angelegtAm,
                                           kompost: $0.kompost?.kennung)
            },
            planobjekte: try dienst.planobjekte().map { GesichertesPlanobjekt(werte: $0.werte, angelegtAm: $0.angelegtAm, garten: $0.garten?.kennung) },
            pflanzgruppen: try dienst.pflanzgruppen().map { GesichertePflanzgruppe(werte: $0.werte, angelegtAm: $0.angelegtAm, beet: $0.beet?.kennung) },
            blueten: try dienst.beobachtungen().map {
                GesicherteBluete(kennung: $0.kennung, beginn: $0.beginn, ende: $0.ende, notiz: $0.notiz, angelegtAm: $0.angelegtAm, pflanze: $0.pflanze?.kennung)
            },
            mischungen: try dienst.mischungen().map { GesicherteMischung(werte: $0.werte, angelegtAm: $0.angelegtAm) },
            faelle: try dienst.faelle().map { GesicherterFall(werte: $0.werte, angelegtAm: $0.angelegtAm) },
            tagebuch: try dienst.eintraege().map {
                GesicherterEintrag(werte: $0.werte, fassungen: $0.fassungen, geloeschtAm: $0.geloeschtAm, geaendertAm: $0.geaendertAm, angelegtAm: $0.angelegtAm)
            },
            bilder: try kontext.fetch(FetchDescriptor<Gartenbild>(sortBy: [SortDescriptor(\.aufgenommenAm)])).map {
                GesichertesBild(kennung: $0.kennung, aufgenommenAm: $0.aufgenommenAm, bild: $0.bild, zu: $0.zu)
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
                (garten.planBreite, garten.planTiefe, garten.planNord) = (g.planBreite, g.planTiefe, g.planNord ?? 0)
                garten.planEbenen = try g.planEbenen.map { try JSONEncoder().encode($0) }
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
                (beet.bodenart, beet.humus, beet.verdichtung, beet.wasserabzug) = (g.bodenart, g.humus, g.verdichtung, g.wasserabzug)
                beet.bodennotiz = g.bodennotiz ?? ""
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
            var ernten: [UUID: Ernte] = [:]
            for g in inhalt.ernten ?? [] {
                let ernte = Ernte(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(ernte)
                (ernte.name, ernte.sorte, ernte.beetName, ernte.datum) = (g.name, g.sorte, g.beetName, g.datum)
                (ernte.menge, ernte.einheit, ernte.qualitaet) = (g.menge, g.einheit, g.qualitaet)
                (ernte.verlust, ernte.verlustgrund, ernte.notiz) = (g.verlust, g.verlustgrund, g.notiz)
                ernte.pflanze = g.pflanze.flatMap { pflanzen[$0] }
                ernte.beet = g.beet.flatMap { beete[$0] }
                ernten[g.kennung] = ernte
            }
            for g in inhalt.verwendungen ?? [] {
                let verwendung = Verwendung(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(verwendung)
                (verwendung.art, verwendung.menge, verwendung.datum, verwendung.notiz) = (g.art, g.menge, g.datum, g.notiz)
                verwendung.ernte = g.ernte.flatMap { ernten[$0] }
            }
            var artikel: [UUID: Lagerartikel] = [:]
            for g in inhalt.artikel ?? [] {
                let neu = Lagerartikel(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.name, neu.gruppe, neu.charge, neu.menge, neu.einheit) = (g.name, g.gruppe, g.charge, g.menge, g.einheit)
                (neu.mindestbestand, neu.lagerort, neu.haltbarBis, neu.notiz) = (g.mindestbestand, g.lagerort, g.haltbarBis, g.notiz)
                artikel[g.kennung] = neu
            }
            for g in inhalt.lagerbewegungen ?? [] {
                let bewegung = Lagerbewegung(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(bewegung)
                (bewegung.art, bewegung.menge, bewegung.datum, bewegung.notiz) = (g.art, g.menge, g.datum, g.notiz)
                bewegung.artikel = g.artikel.flatMap { artikel[$0] }
            }
            for g in inhalt.keimtests ?? [] {
                let test = Keimtest(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(test)
                (test.datum, test.geprueft, test.gekeimt, test.notiz) = (g.datum, g.geprueft, g.gekeimt, g.notiz)
                test.artikel = g.artikel.flatMap { artikel[$0] }
            }
            for g in inhalt.ausleihen ?? [] {
                let ausleihe = Ausleihe(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(ausleihe)
                (ausleihe.an, ausleihe.seit, ausleihe.zurueckAm, ausleihe.notiz) = (g.an, g.seit, g.zurueckAm, g.notiz)
                ausleihe.artikel = g.artikel.flatMap { artikel[$0] }
            }
            for g in inhalt.anbauten ?? [] {
                let anbau = Anbau(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(anbau)
                (anbau.name, anbau.sorte, anbau.steckbrief, anbau.beginn, anbau.ende) = (g.name, g.sorte, g.steckbrief, g.beginn, g.ende)
                (anbau.stand, anbau.anzahl, anbau.notiz, anbau.beetName) = (g.stand, g.anzahl, g.notiz, g.beetName)
                anbau.beet = g.beet.flatMap { beete[$0] }
                anbau.pflanze = g.pflanze.flatMap { pflanzen[$0] }
            }
            for g in inhalt.anzuchten ?? [] {
                let anzucht = Anzucht(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(anzucht)
                (anzucht.name, anzucht.sorte, anzucht.steckbrief, anzucht.gesaetAm, anzucht.gesaet) = (g.name, g.sorte, g.steckbrief, g.gesaetAm, g.gesaet)
                (anzucht.gekeimt, anzucht.gekeimtAm, anzucht.pikiertAm) = (g.gekeimt, g.gekeimtAm, g.pikiertAm)
                (anzucht.verloren, anzucht.ausgepflanzt, anzucht.ort, anzucht.notiz) = (g.verloren, g.ausgepflanzt, g.ort, g.notiz)
                (anzucht.beendet, anzucht.saatgutName) = (g.beendet, g.saatgutName)
                anzucht.saatgut = g.saatgut.flatMap { artikel[$0] }
            }
            for g in inhalt.arbeitsvorlagen ?? [] {
                let neu = EigeneArbeitsvorlage(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.name, neu.art, neu.schritte, neu.werkzeug, neu.material) = (g.name, g.art, g.schritte, g.werkzeug, g.material)
                (neu.sicherheit, neu.schnittrecht, neu.frostfrei, neu.minuten) = (g.sicherheit, g.schnittrecht, g.frostfrei, g.minuten)
            }
            for g in inhalt.wasser ?? [] {
                let neu = Wassereintrag(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.art, neu.menge, neu.datum, neu.quelle, neu.notiz) = (g.art, g.menge, g.datum, g.quelle, g.notiz)
                neu.ortName = g.ortName
                neu.beet = g.beet.flatMap { beete[$0] }
                neu.garten = g.garten.flatMap { gaerten[$0] }
            }
            for g in inhalt.messungen ?? [] {
                let neu = Bodenmessung(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.groesse, neu.eigenerName, neu.wert, neu.einheit, neu.datum) = (g.groesse, g.eigenerName, g.wert, g.einheit, g.datum)
                (neu.verfahren, neu.tiefe, neu.notiz, neu.beetName) = (g.verfahren, g.tiefe, g.notiz, g.beetName)
                neu.beet = g.beet.flatMap { beete[$0] }
            }
            for g in inhalt.gaben ?? [] {
                let neu = Bodengabe(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.art, neu.name, neu.menge, neu.einheit, neu.datum) = (g.art, g.name, g.menge, g.einheit, g.datum)
                (neu.ausBestand, neu.notiz, neu.beetName) = (g.ausBestand, g.notiz, g.beetName)
                neu.beet = g.beet.flatMap { beete[$0] }
            }
            var komposte: [UUID: Kompost] = [:]
            for g in inhalt.komposte ?? [] {
                let neu = Kompost(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.name, neu.ort, neu.begonnenAm, neu.phase, neu.notiz) = (g.name, g.ort, g.begonnenAm, g.phase, g.notiz)
                komposte[g.kennung] = neu
            }
            for g in inhalt.kompostereignisse ?? [] {
                let neu = Kompostereignis(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.art, neu.wert, neu.datum, neu.notiz) = (g.art, g.wert, g.datum, g.notiz)
                neu.kompost = g.kompost.flatMap { komposte[$0] }
            }
            for g in inhalt.planobjekte ?? [] {
                let neu = Planobjekt(kennung: g.werte.id, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                neu.werte = g.werte
                neu.garten = g.garten.flatMap { gaerten[$0] }
                neu.beet = g.werte.beet.flatMap { beete[$0] }
            }
            for g in inhalt.pflanzgruppen ?? [] {
                let neu = Pflanzgruppe(kennung: g.werte.id, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                neu.werte = g.werte
                neu.beet = g.beet.flatMap { beete[$0] }
            }
            for g in inhalt.blueten ?? [] {
                let neu = Bluehbeobachtung(kennung: g.kennung, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.beginn, neu.ende, neu.notiz) = (g.beginn, g.ende, g.notiz)
                neu.pflanze = g.pflanze.flatMap { pflanzen[$0] }
            }
            for g in inhalt.mischungen ?? [] { kontext.insert(Staudenmischung(g.werte, angelegtAm: g.angelegtAm)) }
            for g in inhalt.faelle ?? [] { kontext.insert(Gesundheitsfall(g.werte, angelegtAm: g.angelegtAm)) }
            for g in inhalt.tagebuch ?? [] {
                let neu = Tagebucheintrag(g.werte, angelegtAm: g.angelegtAm)
                kontext.insert(neu)
                (neu.fassungen, neu.geloeschtAm, neu.geaendertAm) = (g.fassungen, g.geloeschtAm, g.geaendertAm)
            }
            for g in inhalt.bilder ?? [] { kontext.insert(Gartenbild(kennung: g.kennung, aufgenommenAm: g.aufgenommenAm, bild: g.bild, zu: g.zu)) }
            for g in inhalt.fotos ?? [] {
                let foto = Pflanzenfoto(kennung: g.kennung, aufgenommenAm: g.aufgenommenAm, bild: g.bild)
                kontext.insert(foto)
                foto.pflanze = g.pflanze.flatMap { pflanzen[$0] }
                foto.ernte = g.ernte.flatMap { ernten[$0] }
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
                (arbeit.vorlage, arbeit.anleitung, arbeit.geplanteMinuten) = (g.vorlage ?? "", g.anleitung ?? "", g.geplanteMinuten)
                (arbeit.zeitSeit, arbeit.zeitGesammelt) = (g.zeitSeit, g.zeitGesammelt ?? 0)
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
                (eintrag.art, eintrag.minuten, eintrag.geplanteMinuten, eintrag.geaendertAm) = (g.art, g.minuten, g.geplanteMinuten, g.geaendertAm)
                (eintrag.personen, eintrag.teilweise, eintrag.notiz) = (g.personen ?? 1, g.teilweise ?? false, g.notiz ?? "")
                eintrag.arbeit = g.arbeit.flatMap { arbeiten[$0] }
            }
            try dienst.beeteUebernehmen()
        }
    }
}
