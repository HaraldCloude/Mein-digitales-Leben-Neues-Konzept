// LifeConnect – Schulferien der Bundesländer (Mein Leben, Etappe ML3).
// Quelle: OpenHolidays API (https://www.openholidaysapi.org), freigegeben vom Auftraggeber am 15.12.2026. Lizenz: ODbL.
// Gesendet werden nur Bundesland und Zeitraum, nichts Persönliches.

import Foundation

public enum Bundesland: String, CaseIterable, Codable, Sendable, Identifiable {
    case badenWuerttemberg = "BW", bayern = "BY", berlin = "BE", brandenburg = "BB", bremen = "HB", hamburg = "HH"
    case hessen = "HE", mecklenburgVorpommern = "MV", niedersachsen = "NI", nordrheinWestfalen = "NW", rheinlandPfalz = "RP"
    case saarland = "SL", sachsen = "SN", sachsenAnhalt = "ST", schleswigHolstein = "SH", thueringen = "TH"

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .badenWuerttemberg: "Baden-Württemberg"
        case .bayern: "Bayern"
        case .berlin: "Berlin"
        case .brandenburg: "Brandenburg"
        case .bremen: "Bremen"
        case .hamburg: "Hamburg"
        case .hessen: "Hessen"
        case .mecklenburgVorpommern: "Mecklenburg-Vorpommern"
        case .niedersachsen: "Niedersachsen"
        case .nordrheinWestfalen: "Nordrhein-Westfalen"
        case .rheinlandPfalz: "Rheinland-Pfalz"
        case .saarland: "Saarland"
        case .sachsen: "Sachsen"
        case .sachsenAnhalt: "Sachsen-Anhalt"
        case .schleswigHolstein: "Schleswig-Holstein"
        case .thueringen: "Thüringen"
        }
    }
}

public struct Schulferien: Codable, Sendable, Hashable {
    public var land: Bundesland
    public var name: String
    /// Erster und letzter Ferientag als „yyyy-MM-dd“: Kalendertage ohne Zeitzone.
    public var erster: String
    public var letzter: String

    public init(land: Bundesland, name: String, erster: String, letzter: String) {
        self.land = land
        self.name = name
        self.erster = erster
        self.letzter = letzter
    }
}

public protocol Ferienanbieter: Sendable {
    /// Ferien eines Landes vom 1. Januar des Jahres an, drei Jahre lang (mehr erlaubt der Dienst je Abruf nicht).
    func ferien(_ land: Bundesland, abJahr jahr: Int) async throws(WetterFehler) -> [Schulferien]
}

public struct OpenHolidaysAnbieter: Ferienanbieter {
    public static let quelle = "Schulferien: OpenHolidays API, Lizenz ODbL"
    public static let seite = URL(string: "https://www.openholidaysapi.org/en/")!
    public static let lizenz = URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")!
    private static let basis = URL(string: "https://openholidaysapi.org/SchoolHolidays")!
    private let abruf: Datenabruf

    public init(abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) }) { self.abruf = abruf }

    public func ferien(_ land: Bundesland, abJahr jahr: Int) async throws(WetterFehler) -> [Schulferien] {
        var teile = URLComponents(url: Self.basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "countryIsoCode", value: "DE"),
            URLQueryItem(name: "subdivisionCode", value: "DE-\(land.rawValue)"),
            URLQueryItem(name: "languageIsoCode", value: "DE"),
            URLQueryItem(name: "validFrom", value: "\(jahr)-01-01"),
            URLQueryItem(name: "validTo", value: "\(jahr + 2)-12-31"),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 20
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do { return try Self.lesen(daten, land: land) } catch { throw .antwortUnlesbar }
    }

    /// Es gelten die Termine der allgemeinbildenden Schulen. Weggelassen werden Sonderregeln für einzelne Orte
    /// (z. B. Nordsee-Inseln) und für Berufsschulen, sonst stünden dieselben Ferien doppelt da.
    static func lesen(_ daten: Data, land: Bundesland) throws -> [Schulferien] {
        struct Eintrag: Decodable {
            struct Name: Decodable { let text: String }
            struct Gruppe: Decodable { let code: String }
            let startDate: String
            let endDate: String
            let name: [Name]
            let groups: [Gruppe]?
            let tags: [String]?
        }
        var gesehen: Set<Schulferien> = []
        return try JSONDecoder().decode([Eintrag].self, from: daten)
            .filter { eintrag in
                let gruppen = eintrag.groups ?? []
                return eintrag.tags?.contains("Exception") != true && (gruppen.isEmpty || gruppen.contains { $0.code.hasSuffix("-ABS") })
            }
            .map { Schulferien(land: land, name: $0.name.first?.text ?? "Schulferien", erster: $0.startDate, letzter: $0.endDate) }
            .filter { gesehen.insert($0).inserted }
            .sorted { $0.erster < $1.erster }
    }
}

/// Erfundene Ferien für Oberflächen-Tests: in jedem Land vom 20. bis 31. Dezember.
public struct BeispielFerien: Ferienanbieter {
    public init() {}
    public func ferien(_ land: Bundesland, abJahr jahr: Int) async throws(WetterFehler) -> [Schulferien] {
        (jahr...jahr + 2).map { Schulferien(land: land, name: "Musterferien", erster: "\($0)-12-20", letzter: "\($0)-12-31") }
    }
}
