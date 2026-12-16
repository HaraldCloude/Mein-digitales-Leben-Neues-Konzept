// LifeConnect – eine Pflanze auf Wunsch in Wikipedia und Wikidata nachschlagen (Mein Garten MG5, D117).
// Gesendet wird nur der Suchbegriff, und nur nach einem Tipp des Nutzers. Wikipedia: CC BY-SA 4.0, Wikidata: CC0.

import Foundation

/// Ein gefundener Artikel zu einer Pflanze.
public struct Pflanzentreffer: Sendable, Hashable, Identifiable {
    public var titel: String
    /// Aus Wikidata; leer, wenn dort keiner steht (z. B. bei Kultursorten).
    public var botanisch: String
    public var wikidata: String

    public var id: String { wikidata }

    public init(titel: String, botanisch: String, wikidata: String) {
        self.titel = titel
        self.botanisch = botanisch
        self.wikidata = wikidata
    }
}

public struct Pflanzenartikel: Sendable, Equatable {
    public var titel: String
    /// Fassung des Artikels, damit sich die Quelle später genau wiederfinden lässt.
    public var stand: Int
    public var text: String
    /// Deutscher und wissenschaftlicher Name der Familie, wenn der Artikel sie nennt.
    public var familieDeutsch: String?
    public var familie: String?

    public init(titel: String, stand: Int, text: String) {
        self.titel = titel
        self.stand = stand
        self.text = text
        if let fund = text.firstMatch(of: /(\p{Lu}[\p{Ll}]+(?:gewächse|blütler|gräser|früchtler|farngewächse))n?\s*\((?:[^)]*?\b)?(\p{Lu}\p{Ll}+aceae)/) {
            (familieDeutsch, familie) = (String(fund.1), String(fund.2))
        }
    }

    /// Adresse genau dieser Fassung.
    public static func adresse(titel: String, stand: Int?) -> URL? {
        var teile = URLComponents(string: "https://de.wikipedia.org/w/index.php")
        teile?.queryItems = [URLQueryItem(name: "title", value: titel)] + (stand.map { [URLQueryItem(name: "oldid", value: String($0))] } ?? [])
        return teile?.url
    }
}

public protocol Pflanzenauskunft: Sendable {
    /// Bis zu acht Artikel, nur Pflanzen und andere Lebewesen mit botanischem Namen und genaue Treffer.
    func suchen(_ name: String) async throws(WetterFehler) -> [Pflanzentreffer]
    func artikel(_ treffer: Pflanzentreffer) async throws(WetterFehler) -> Pflanzenartikel
}

public struct WikipediaPflanzenauskunft: Pflanzenauskunft {
    private let abruf: Datenabruf

    public init(abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) }) { self.abruf = abruf }

    public func suchen(_ name: String) async throws(WetterFehler) -> [Pflanzentreffer] {
        let begriff = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !begriff.isEmpty else { return [] }
        let seiten = try await laden("de.wikipedia.org", ["action": "query", "generator": "search", "gsrsearch": begriff, "gsrlimit": "8",
                                                          "prop": "pageprops", "ppprop": "wikibase_item|disambiguation"])
        let gefunden: [(titel: String, wikidata: String)]
        do { gefunden = try Self.seitenLesen(seiten) } catch { throw .antwortUnlesbar }
        guard !gefunden.isEmpty else { return [] }
        let daten = try await laden("www.wikidata.org", ["action": "wbgetentities", "ids": gefunden.map(\.wikidata).joined(separator: "|"),
                                                         "props": "claims"])
        let namen: [String: String]
        do { namen = try Self.namenLesen(daten) } catch { throw .antwortUnlesbar }
        return gefunden.compactMap { seite in
            let botanisch = namen[seite.wikidata] ?? ""
            let genau = seite.titel.localizedCaseInsensitiveCompare(begriff) == .orderedSame
            return botanisch.isEmpty && !genau ? nil : Pflanzentreffer(titel: seite.titel, botanisch: botanisch, wikidata: seite.wikidata)
        }
    }

    public func artikel(_ treffer: Pflanzentreffer) async throws(WetterFehler) -> Pflanzenartikel {
        let daten = try await laden("de.wikipedia.org", ["action": "query", "titles": treffer.titel, "redirects": "1",
                                                         "prop": "extracts|revisions", "rvprop": "ids", "explaintext": "1"])
        do { return try Self.artikelLesen(daten) } catch { throw .antwortUnlesbar }
    }

    private func laden(_ server: String, _ angaben: [String: String]) async throws(WetterFehler) -> Data {
        var teile = URLComponents()
        (teile.scheme, teile.host, teile.path) = ("https", server, "/w/api.php")
        teile.queryItems = (angaben.merging(["format": "json", "formatversion": "2"]) { a, _ in a })
            .sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        // „+“ bliebe sonst stehen und würde als Leerzeichen gelesen.
        teile.percentEncodedQuery = teile.percentEncodedQuery?.replacing("+", with: "%2B")
        guard let adresse = teile.url else { throw .antwortUnlesbar }
        var anfrage = URLRequest(url: adresse)
        anfrage.timeoutInterval = 20
        anfrage.setValue("MeinGarten-App/1.0", forHTTPHeaderField: "User-Agent")
        return try await Netz.laden(anfrage, mit: abruf)
    }

    struct Unlesbar: Error {}

    static func seitenLesen(_ daten: Data) throws -> [(titel: String, wikidata: String)] {
        struct Antwort: Decodable {
            struct Abfrage: Decodable { let pages: [Seite]? }
            struct Seite: Decodable { let title: String; let index: Int?; let pageprops: Angaben? }
            struct Angaben: Decodable { let wikibase_item: String?; let disambiguation: String? }
            let query: Abfrage?
        }
        return (try JSONDecoder().decode(Antwort.self, from: daten).query?.pages ?? [])
            .sorted { ($0.index ?? 0) < ($1.index ?? 0) }
            .compactMap { seite in
                guard let kennung = seite.pageprops?.wikibase_item, seite.pageprops?.disambiguation == nil else { return nil }
                return (seite.title, kennung)
            }
    }

    /// Wikidata-Kennung → botanischer Name (Eigenschaft P225).
    static func namenLesen(_ daten: Data) throws -> [String: String] {
        guard let wurzel = try JSONSerialization.jsonObject(with: daten) as? [String: Any],
              let eintraege = wurzel["entities"] as? [String: Any] else { throw Unlesbar() }
        return eintraege.compactMapValues { eintrag in
            let angaben = (eintrag as? [String: Any])?["claims"] as? [String: Any]
            let name = (angaben?["P225"] as? [[String: Any]])?.first?["mainsnak"] as? [String: Any]
            return (name?["datavalue"] as? [String: Any])?["value"] as? String
        }
    }

    static func artikelLesen(_ daten: Data) throws -> Pflanzenartikel {
        struct Antwort: Decodable {
            struct Abfrage: Decodable { let pages: [Seite] }
            struct Seite: Decodable { let title: String; let extract: String?; let revisions: [Fassung]? }
            struct Fassung: Decodable { let revid: Int }
            let query: Abfrage
        }
        guard let seite = try JSONDecoder().decode(Antwort.self, from: daten).query.pages.first,
              let text = seite.extract, let stand = seite.revisions?.first?.revid else { throw Unlesbar() }
        return Pflanzenartikel(titel: seite.title, stand: stand, text: text)
    }
}
