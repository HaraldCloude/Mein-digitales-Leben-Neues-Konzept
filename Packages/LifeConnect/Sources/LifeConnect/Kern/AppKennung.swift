// LifeConnect – feste Kennung je App und Sprungziele (PACKAGES.md 4.1, ARCHITECTURE.md 4), Phase P11.
// Farbe und Symbol kommen aus LifeDesign (gleiche Nummer A01–A16).

import Foundation

/// Eine der 16 Apps.
public struct AppKennung: Sendable, Hashable, Identifiable {
    /// A01 bis A16.
    public let nummer: String
    public let name: String
    /// URL-Schema der App, z. B. `meinwetter`. `nil`, solange die App nicht gebaut ist.
    public let schema: String?
    /// Erster Bereich der App, z. B. `wetter`.
    public let startbereich: String?

    public var id: String { nummer }
    public var istGebaut: Bool { schema != nil }

    /// Adresse des ersten Bereichs, z. B. `meinwetter://wetter`.
    public var adresse: URL? { startbereich.flatMap { Sprungziel(app: self, bereich: $0).adresse } }

    public init(nummer: String, name: String, schema: String? = nil, startbereich: String? = nil) {
        self.nummer = nummer
        self.name = name
        self.schema = schema
        self.startbereich = startbereich
    }

    public static let meinLeben = AppKennung(nummer: "A01", name: "Mein Leben", schema: "meinleben", startbereich: "heute")
    public static let meinGarten = AppKennung(nummer: "A02", name: "Mein Garten", schema: "meingarten", startbereich: "arbeiten")
    public static let meinWetter = AppKennung(nummer: "A10", name: "Mein Wetter", schema: "meinwetter", startbereich: "wetter")

    /// Alle Apps nach Nummer (APP_KATALOG.md).
    public static let alle: [AppKennung] = [
        .meinLeben,
        .meinGarten,
        AppKennung(nummer: "A03", name: "Meine Gesundheit"),
        AppKennung(nummer: "A04", name: "Mein Sport"),
        AppKennung(nummer: "A05", name: "Meine Küche"),
        AppKennung(nummer: "A06", name: "Mein Einkauf"),
        AppKennung(nummer: "A07", name: "Meine Finanzen"),
        AppKennung(nummer: "A08", name: "Meine Reisen"),
        AppKennung(nummer: "A09", name: "Meine Freizeit"),
        .meinWetter,
        AppKennung(nummer: "A11", name: "Mein Wissen"),
        AppKennung(nummer: "A12", name: "Meine Nachrichten"),
        AppKennung(nummer: "A13", name: "Mein Zuhause"),
        AppKennung(nummer: "A14", name: "Meine Fotos"),
        AppKennung(nummer: "A15", name: "Meine Technik"),
        AppKennung(nummer: "A16", name: "Meine Projekte"),
    ]

    public static func mitNummer(_ nummer: String) -> AppKennung? {
        alle.first { $0.nummer == nummer }
    }
}

/// Ein Bereich in einer App, z. B. „Mein Wetter → Warnungen“.
public struct Sprungziel: Sendable, Hashable, Codable {
    /// Nummer der App, z. B. A10.
    public let appNummer: String
    /// Bereich laut NAVIGATION.md, z. B. `warnungen`.
    public let bereich: String

    public init(app: AppKennung, bereich: String) {
        self.appNummer = app.nummer
        self.bereich = bereich.lowercased()
    }

    /// `meinwetter://warnungen`; `nil` für nicht gebaute Apps.
    public var adresse: URL? {
        guard let schema = AppKennung.mitNummer(appNummer)?.schema else { return nil }
        return URL(string: "\(schema)://\(bereich)")
    }

    /// Liest eine Adresse einer bestimmten App. Fremde Adressen ergeben `nil`.
    /// Welcher Bereich gültig ist, entscheidet die App; unbekannte Bereiche öffnen ihren ersten Bereich.
    public static func aus(_ url: URL, fuer app: AppKennung) -> Sprungziel? {
        guard let schema = app.schema, url.scheme?.lowercased() == schema else { return nil }
        return Sprungziel(app: app, bereich: url.host() ?? "")
    }
}
