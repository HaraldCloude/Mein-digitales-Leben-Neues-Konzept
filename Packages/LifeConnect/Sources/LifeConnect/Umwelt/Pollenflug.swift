// LifeConnect – Pollenflug-Gefahrenindex des Deutschen Wetterdienstes (Mein Wetter 2.0, Etappe W2).
// Quelle: https://opendata.dwd.de/climate_environment/health/alerts/s31fg.json (freigegeben vom Auftraggeber am 14.12.2026).
// Die Datei gilt für ganz Deutschland: Es wird nichts Persönliches gesendet, keine Koordinate.

import Foundation

/// Belastung laut DWD-Legende: 0, 0-1, 1, 1-2, 2, 2-3, 3.
public enum Pollenbelastung: String, Sendable, Codable, CaseIterable, Comparable {
    case keine = "0"
    case keineBisGering = "0-1"
    case gering = "1"
    case geringBisMittel = "1-2"
    case mittel = "2"
    case mittelBisHoch = "2-3"
    case hoch = "3"

    public var bezeichnung: String {
        switch self {
        case .keine: "keine"
        case .keineBisGering: "keine bis gering"
        case .gering: "gering"
        case .geringBisMittel: "gering bis mittel"
        case .mittel: "mittel"
        case .mittelBisHoch: "mittel bis hoch"
        case .hoch: "hoch"
        }
    }

    /// 0 bis 6, für Vergleich und Balken.
    public var stufe: Int { Self.allCases.firstIndex(of: self)! }

    public static func < (a: Self, b: Self) -> Bool { a.stufe < b.stufe }
}

/// Belastung einer Pollenart für heute, morgen und übermorgen.
public struct Pollenwert: Sendable, Codable, Hashable {
    /// Deutscher Name, z. B. „Birke“.
    public var art: String
    public var heute: Pollenbelastung?
    public var morgen: Pollenbelastung?
    public var uebermorgen: Pollenbelastung?

    public init(art: String, heute: Pollenbelastung?, morgen: Pollenbelastung?, uebermorgen: Pollenbelastung?) {
        self.art = art
        self.heute = heute
        self.morgen = morgen
        self.uebermorgen = uebermorgen
    }
}

/// Eine Region des Pollenflug-Index (Teilregion, wo es sie gibt).
public struct Pollenregion: Sendable, Codable, Hashable, Identifiable {
    /// Nummer der Teilregion; bei Regionen ohne Teilregion die Nummer der Region.
    public var id: Int
    /// Bundesland bzw. Ländergruppe, z. B. „Brandenburg und Berlin“.
    public var region: String
    /// Teilregion, z. B. „Harz“; leer, wenn die Region nicht geteilt ist.
    public var teilregion: String
    public var werte: [Pollenwert]

    public init(id: Int, region: String, teilregion: String, werte: [Pollenwert]) {
        self.id = id
        self.region = region
        self.teilregion = teilregion
        self.werte = werte
    }

    public var name: String { teilregion.isEmpty ? region : teilregion }
}

/// Der ganze Pollenflug-Index.
public struct Pollenflug: Sendable, Codable, Hashable {
    public var ausgegebenAm: String
    public var regionen: [Pollenregion]
    public static let quelle = "Pollenflug: Deutscher Wetterdienst"

    public init(ausgegebenAm: String, regionen: [Pollenregion]) {
        self.ausgegebenAm = ausgegebenAm
        self.regionen = regionen
    }

    public func region(_ id: Int) -> Pollenregion? { regionen.first { $0.id == id } }

    /// Die Pollenregionen eines Bundeslandes (Schlüssel 1–16 aus dem Gemeindeschlüssel).
    public func regionen(bundesland: Int) -> [Pollenregion] {
        guard let nummer = Self.regionsnummer(bundesland: bundesland) else { return [] }
        var treffer = regionen.filter { Self.regionsnummer(von: $0.id) == nummer }
        // Saarland hat eine eigene Teilregion innerhalb „Rheinland-Pfalz und Saarland“.
        if bundesland == 10 { treffer = treffer.filter { $0.id == 103 } }
        if bundesland == 7 { treffer = treffer.filter { $0.id != 103 } }
        return treffer
    }

    /// Region des Index aus der Teilregion: 11 → 10, 103 → 100, 50 → 50.
    static func regionsnummer(von id: Int) -> Int { id >= 100 ? id / 10 * 10 : (id % 10 == 0 ? id : id / 10 * 10) }

    /// Bundesland (Gemeindeschlüssel 01–16) → Region des Pollenflug-Index.
    static func regionsnummer(bundesland: Int) -> Int? {
        switch bundesland {
        case 1, 2: 10        // Schleswig-Holstein, Hamburg
        case 13: 20          // Mecklenburg-Vorpommern
        case 3, 4: 30        // Niedersachsen, Bremen
        case 5: 40           // Nordrhein-Westfalen
        case 11, 12: 50      // Berlin, Brandenburg
        case 15: 60          // Sachsen-Anhalt
        case 16: 70          // Thüringen
        case 14: 80          // Sachsen
        case 6: 90           // Hessen
        case 7, 10: 100      // Rheinland-Pfalz, Saarland
        case 8: 110          // Baden-Württemberg
        case 9: 120          // Bayern
        default: nil
        }
    }

    /// Bundesland aus der Nummer des DWD-Warngebiets (9 Stellen: Kennziffer + Gemeindeschlüssel, z. B. 803159016).
    public static func bundesland(warngebiet: Int) -> Int? {
        guard (100_000_000...999_999_999).contains(warngebiet) else { return nil }
        let land = (warngebiet / 1_000_000) % 100
        return (1...16).contains(land) ? land : nil
    }
}

public protocol Pollenanbieter: Sendable {
    func pollenflug() async throws(WetterFehler) -> Pollenflug
}

/// Lädt den Pollenflug-Index beim DWD.
public struct DWDPollenAnbieter: Pollenanbieter {
    public static let adresse = URL(string: "https://opendata.dwd.de/climate_environment/health/alerts/s31fg.json")!
    private let abruf: Datenabruf

    public init(abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) }) {
        self.abruf = abruf
    }

    public func pollenflug() async throws(WetterFehler) -> Pollenflug {
        var anfrage = URLRequest(url: Self.adresse)
        anfrage.timeoutInterval = 20
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do {
            return try Self.lesen(daten)
        } catch {
            throw .antwortUnlesbar
        }
    }

    /// Deutsche Namen der Pollenarten (die Datei schreibt ohne Umlaute).
    static let artNamen = ["Hasel": "Hasel", "Erle": "Erle", "Esche": "Esche", "Birke": "Birke",
                           "Graeser": "Gräser", "Roggen": "Roggen", "Beifuss": "Beifuß", "Ambrosia": "Ambrosia"]
    /// Reihenfolge nach der Blütezeit im Jahr.
    static let artReihenfolge = ["Hasel", "Erle", "Esche", "Birke", "Gräser", "Roggen", "Beifuß", "Ambrosia"]

    static func lesen(_ daten: Data) throws -> Pollenflug {
        struct Datei: Decodable {
            let last_update: String?
            let content: [Eintrag]
        }
        struct Eintrag: Decodable {
            let region_id: Int
            let partregion_id: Int
            let region_name: String
            let partregion_name: String?
            let Pollen: [String: [String: String]]
        }
        let datei = try JSONDecoder().decode(Datei.self, from: daten)
        let regionen = datei.content.map { eintrag in
            let werte = eintrag.Pollen.map { art, tage in
                Pollenwert(art: artNamen[art] ?? art,
                           heute: tage["today"].flatMap(Pollenbelastung.init(rawValue:)),
                           morgen: tage["tomorrow"].flatMap(Pollenbelastung.init(rawValue:)),
                           uebermorgen: tage["dayafter_to"].flatMap(Pollenbelastung.init(rawValue:)))
            }.sorted { (artReihenfolge.firstIndex(of: $0.art) ?? 99) < (artReihenfolge.firstIndex(of: $1.art) ?? 99) }
            return Pollenregion(id: eintrag.partregion_id > 0 ? eintrag.partregion_id : eintrag.region_id,
                                region: eintrag.region_name, teilregion: eintrag.partregion_name ?? "", werte: werte)
        }
        return Pollenflug(ausgegebenAm: datei.last_update ?? "", regionen: regionen)
    }
}
