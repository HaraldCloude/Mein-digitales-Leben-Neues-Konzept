// Mein Garten – Steckbrief einer Pflanze und die Bibliothek, Etappe MG5 (D117).
// 124 Steckbriefe (MG11: 24 Stauden mehr) liefert die App mit (Ressourcen/Pflanzenbibliothek.json), eigene kommen dazu. Was keine Quelle hat, bleibt leer
// und erscheint als „unbekannt“. Quellen und Regeln: Dokumentation/Pflanzenbibliothek.md.

import Foundation
import SwiftData

enum Pflanzengruppe: String, CaseIterable, Identifiable, Codable, Sendable {
    case gemuese, kraeuter, obst, stauden, gehoelze, sonstige

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gemuese: "Gemüse"
        case .kraeuter: "Kräuter"
        case .obst: "Obst"
        case .stauden: "Stauden und Farne"
        case .gehoelze: "Gehölze"
        case .sonstige: "Sonstige"
        }
    }
}

enum Lebensdauer: String, CaseIterable, Identifiable, Codable, Sendable {
    case einjaehrig, einBisZweijaehrig, zweijaehrig, ausdauernd, halbstrauch, strauch, strauchOderBaum, baum

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .einjaehrig: "einjährig"
        case .einBisZweijaehrig: "ein- bis zweijährig"
        case .zweijaehrig: "zweijährig"
        case .ausdauernd: "mehrjährig"
        case .halbstrauch: "Halbstrauch"
        case .strauch: "Strauch"
        case .strauchOderBaum: "Strauch oder Baum"
        case .baum: "Baum"
        }
    }
}

enum Lichtbedarf: String, CaseIterable, Identifiable, Codable, Sendable {
    case sonnig, halbschattig, schattig

    var id: String { rawValue }
    var bezeichnung: String { rawValue }
}

enum Wasserbedarf: String, CaseIterable, Identifiable, Codable, Sendable {
    case trocken, maessig, feucht

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .trocken: "eher trocken"
        case .maessig: "mäßig feucht"
        case .feucht: "feucht"
        }
    }
}

/// Zeitraum in Monaten (1 bis 12); „November bis Februar“ geht über den Jahreswechsel.
struct Monatsspanne: Codable, Equatable, Sendable {
    var von: Int
    var bis: Int

    static let namen = ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"]

    func enthaelt(_ monat: Int) -> Bool { von <= bis ? (von...bis).contains(monat) : monat >= von || monat <= bis }

    var text: String { von == bis ? Self.namen[von - 1] : "\(Self.namen[von - 1]) bis \(Self.namen[bis - 1])" }
}

struct Steckbrief: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name = ""
    var botanisch = ""
    /// Wenn die Kew Gardens heute einen anderen Namen führen.
    var akzeptierterName: String?
    var familie: String?
    var familieDeutsch: String?
    var gruppe = Pflanzengruppe.sonstige
    var weitereNamen: [String] = []
    var lebensdauer: Lebensdauer?
    /// Wuchshöhe in cm.
    var hoeheVon: Int?
    var hoeheBis: Int?
    /// Die Höhe gilt für die blühende Pflanze, nicht für das Gemüse zur Erntezeit.
    var hoeheInBluete: Bool?
    var blueteVon: Int?
    var blueteBis: Int?
    var licht: Lichtbedarf?
    var wasser: Wasserbedarf?
    var wikidata: String?
    var wikipedia: String?
    var wikipediaStand: Int?
    var ipni: String?
    /// Nur wenn die Quelle sie nennt (MG11); die häufigste Farbe zuerst.
    var bluetenfarben: [Bluetenfarbe]?
    var laub: Laubart?

    // Ab hier nur eigene Angaben. Mitgelieferte Zeiten, Pausen und Nachbarn stehen in Anbaudaten.json (MG8).
    var abstand: String?
    /// Drinnen vorziehen.
    var vorkultur: Monatsspanne?
    /// Ins Beet säen.
    var aussaat: Monatsspanne?
    /// Ins Beet pflanzen.
    var pflanzung: Monatsspanne?
    var ernte: Monatsspanne?
    /// Jahre, bis wieder dieselbe Familie ins Beet soll.
    var anbaupause: Int?
    var guteNachbarn: [String]?
    var schlechteNachbarn: [String]?
    var boden: String?
    var schnitt: String?
    var winterhaerte: String?
    /// Stück je m² (MG11). Dafür gibt es noch keine freigegebene Quelle, ebenso für Lebensbereich, Geselligkeit und Winterbild.
    var dichte: Double?
    /// Code so, wie ihn die Quelle schreibt, z. B. „GR 2“; verschiedene Systeme setzt die App nicht gleich.
    var lebensbereich: String?
    var geselligkeit: String?
    var winterbild: String?
    var notiz: String?
    var quelle: String?
    var quelleLink: String?

    var bluete: Monatsspanne? {
        get { blueteVon.flatMap { von in blueteBis.map { Monatsspanne(von: von, bis: $0) } } }
        set { (blueteVon, blueteBis) = (newValue?.von, newValue?.bis) }
    }

    var hoehe: Laenge? {
        get { hoeheBis.map { Laenge(von: hoeheVon, bis: $0) } }
        set { (hoeheVon, hoeheBis) = (newValue?.von, newValue?.bis) }
    }

    /// Ein Link, den der Nutzer eingetragen hat; nur Webadressen.
    var quelleAdresse: URL? {
        quelleLink.flatMap { URL(string: $0) }.flatMap { ["http", "https"].contains($0.scheme?.lowercased()) && $0.host() != nil ? $0 : nil }
    }

    /// Suche in deutschen und botanischen Namen und in der Familie; Groß-/Kleinschreibung und Akzente egal.
    func passt(zu suchtext: String) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !suche.isEmpty else { return true }
        return ([name, botanisch, akzeptierterName ?? "", familie ?? "", familieDeutsch ?? ""] + weitereNamen)
            .contains { $0.localizedStandardContains(suche) }
    }

    /// Derselbe Name, egal ob Haupt- oder Nebenname.
    func heisst(_ gesucht: String) -> Bool {
        let g = gesucht.trimmingCharacters(in: .whitespacesAndNewlines)
        return !g.isEmpty && ([name, botanisch] + weitereNamen).contains { $0.localizedCaseInsensitiveCompare(g) == .orderedSame }
    }
}

extension Steckbrief {
    init(from leser: any Decoder) throws {
        let w = try leser.container(keyedBy: CodingKeys.self)
        func lies<T: Decodable>(_ k: CodingKeys) -> T? { try? w.decodeIfPresent(T.self, forKey: k) }
        self.init(id: try w.decode(String.self, forKey: .id), name: try w.decode(String.self, forKey: .name))
        // Unbekannte oder fehlende Werte bleiben leer, damit auch neuere Sicherungen lesbar sind.
        botanisch = lies(.botanisch) ?? ""
        akzeptierterName = lies(.akzeptierterName)
        familie = lies(.familie)
        familieDeutsch = lies(.familieDeutsch)
        gruppe = lies(.gruppe) ?? .sonstige
        weitereNamen = lies(.weitereNamen) ?? []
        lebensdauer = lies(.lebensdauer)
        hoeheVon = lies(.hoeheVon)
        hoeheBis = lies(.hoeheBis)
        hoeheInBluete = lies(.hoeheInBluete)
        blueteVon = lies(.blueteVon)
        blueteBis = lies(.blueteBis)
        licht = lies(.licht)
        wasser = lies(.wasser)
        wikidata = lies(.wikidata)
        wikipedia = lies(.wikipedia)
        wikipediaStand = lies(.wikipediaStand)
        ipni = lies(.ipni)
        bluetenfarben = lies(.bluetenfarben)
        laub = lies(.laub)
        dichte = lies(.dichte)
        lebensbereich = lies(.lebensbereich)
        geselligkeit = lies(.geselligkeit)
        winterbild = lies(.winterbild)
        abstand = lies(.abstand)
        vorkultur = lies(.vorkultur)
        aussaat = lies(.aussaat)
        pflanzung = lies(.pflanzung)
        anbaupause = lies(.anbaupause)
        guteNachbarn = lies(.guteNachbarn)
        schlechteNachbarn = lies(.schlechteNachbarn)
        ernte = lies(.ernte)
        boden = lies(.boden)
        schnitt = lies(.schnitt)
        winterhaerte = lies(.winterhaerte)
        notiz = lies(.notiz)
        quelle = lies(.quelle)
        quelleLink = lies(.quelleLink)
    }
}

/// Länge in cm, einzeln oder als Bereich.
struct Laenge: Equatable, Sendable {
    var von: Int?
    var bis: Int

    var text: String {
        func zahl(_ cm: Int, _ meter: Bool) -> String { meter ? Zahleneingabe.text(Double(cm) / 100) : String(cm) }
        let meter = bis >= 200 && (von ?? bis) >= 100
        let ende = "\(zahl(bis, meter)) \(meter ? "m" : "cm")"
        guard let von, von != bis else { return von == nil ? "bis \(ende)" : ende }
        return "\(zahl(von, meter)) bis \(ende)"
    }
}

/// Eigener Steckbrief. Hat er die Kennung eines mitgelieferten, zeigt die App ihn an dessen Stelle.
@Model
final class EigenerSteckbrief {
    var schluessel: String = ""
    /// Steckbrief als JSON; so braucht ein neues Feld keine Umstellung der Datenbank.
    var daten: Data = Data()
    var angelegtAm: Date = Date.now

    init(_ steckbrief: Steckbrief, angelegtAm: Date = .now) {
        schluessel = steckbrief.id
        daten = (try? JSONEncoder().encode(steckbrief)) ?? Data()
        self.angelegtAm = angelegtAm
    }

    var steckbrief: Steckbrief? { try? JSONDecoder().decode(Steckbrief.self, from: daten) }
}

/// Mitgelieferte und eigene Steckbriefe zusammen, nach Namen sortiert.
struct Bibliothek {
    static let mitgeliefert: [Steckbrief] = {
        struct Datei: Decodable { let pflanzen: [Steckbrief] }
        guard let adresse = Bundle.main.url(forResource: "Pflanzenbibliothek", withExtension: "json"),
              let datei = try? JSONDecoder().decode(Datei.self, from: Data(contentsOf: adresse)) else { return [] }
        return datei.pflanzen
    }()
    private static let mitgelieferteKennungen = Set(mitgeliefert.map(\.id))

    let alle: [Steckbrief]
    private let eigeneKennungen: Set<String>

    init(eigene: [EigenerSteckbrief]) {
        let eigene = eigene.compactMap(\.steckbrief)
        eigeneKennungen = Set(eigene.map(\.id))
        let kennungen = eigeneKennungen
        alle = (Self.mitgeliefert.filter { !kennungen.contains($0.id) } + eigene)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    subscript(id: String) -> Steckbrief? { id.isEmpty ? nil : alle.first { $0.id == id } }

    func finde(_ name: String) -> Steckbrief? { alle.first { $0.heisst(name) } }

    /// Nur der genaue botanische Name zählt, früher oder heute gültig; eine ähnliche Art wäre geraten.
    func finde(botanisch: String) -> Steckbrief? {
        guard !botanisch.isEmpty else { return nil }
        return alle.first { s in [s.botanisch, s.akzeptierterName ?? ""].contains { $0.caseInsensitiveCompare(botanisch) == .orderedSame } }
    }

    enum Herkunft { case mitgeliefert, angepasst, eigen }

    func herkunft(_ id: String) -> Herkunft {
        guard eigeneKennungen.contains(id) else { return .mitgeliefert }
        return Self.mitgelieferteKennungen.contains(id) ? .angepasst : .eigen
    }
}

/// Amtliche Liste besonders giftiger Pflanzen (BfR, BAnz AT 02.07.2021 B4). Wer nicht darauf steht, ist deshalb nicht ungiftig.
enum Giftliste {
    struct Eintrag: Decodable, Equatable, Sendable {
        /// Art oder nur Gattung; dann gilt der Eintrag für alle Arten der Gattung.
        let botanisch: String
        let teile: String
        /// 3 = hohes, 2 = mittleres Vergiftungsrisiko für Kleinkinder.
        let kategorie: Int
        let nameInDerListe: String?

        var risiko: String { kategorie == 3 ? "Hohes Vergiftungsrisiko" : "Mittleres Vergiftungsrisiko" }
    }

    static let adresse = URL(string: "https://www.bundesanzeiger.de/pub/publication/cb9rFDxrsetJdU4RBZu/content/cb9rFDxrsetJdU4RBZu/BAnz%20AT%2002.07.2021%20B4.pdf")!

    static let eintraege: [Eintrag] = {
        struct Datei: Decodable { let eintraege: [Eintrag] }
        guard let adresse = Bundle.main.url(forResource: "Giftliste", withExtension: "json"),
              let datei = try? JSONDecoder().decode(Datei.self, from: Data(contentsOf: adresse)) else { return [] }
        return datei.eintraege
    }()

    static func eintrag(fuer botanisch: String) -> Eintrag? {
        let worte = botanisch.lowercased().replacing("×", with: " ").split(whereSeparator: \.isWhitespace).map(String.init)
        guard !worte.isEmpty else { return nil }
        return eintraege.first { eintrag in
            let gesucht = eintrag.botanisch.lowercased().split(separator: " ").map(String.init)
            return worte.starts(with: gesucht)
        }
    }
}
