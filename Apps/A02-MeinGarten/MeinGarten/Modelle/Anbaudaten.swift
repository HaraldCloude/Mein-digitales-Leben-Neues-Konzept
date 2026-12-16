// Mein Garten – Zeiten, Anbaupausen und Nachbarn für Gemüse und Kräuter (Modulkonzept M02.05), Etappe MG8 (D121).
// Mitgeliefert in Ressourcen/Anbaudaten.json aus Wikipedia und Wikibooks. Eigene Angaben im Steckbrief gehen vor.
// Was keine Quelle nennt, bleibt leer und erscheint als „unbekannt“.

import Foundation

/// Zeitraum in Monatsdritteln: 1 = Anfang Januar, 2 = Mitte Januar, 3 = Ende Januar … 36 = Ende Dezember.
struct Zeitfenster: Codable, Equatable, Hashable, Sendable {
    var von: Int
    /// `nil` = die Quelle nennt nur den Beginn.
    var bis: Int?

    init(von: Int, bis: Int?) { (self.von, self.bis) = (von, bis) }

    /// Ganze Monate, wie sie im Steckbrief stehen.
    init(_ monate: Monatsspanne) { self.init(von: monate.von * 3 - 2, bis: monate.bis * 3) }

    static func drittel(_ datum: Date, kalender: Calendar = .current) -> Int {
        let teile = kalender.dateComponents([.month, .day], from: datum)
        return ((teile.month ?? 1) - 1) * 3 + min(((teile.day ?? 1) - 1) / 10, 2) + 1
    }

    func enthaelt(_ drittel: Int) -> Bool {
        guard let bis else { return drittel >= von }
        return von <= bis ? (von...bis).contains(drittel) : drittel >= von || drittel <= bis
    }

    /// Nennt die Quelle nur den Beginn, zählt nur dieser Monat; wie lange es weitergeht, wäre geraten.
    func beruehrt(monat: Int) -> Bool {
        guard bis != nil else { return (von - 1) / 3 + 1 == monat }
        return (monat * 3 - 2...monat * 3).contains(where: enthaelt)
    }

    var text: String {
        func monat(_ d: Int) -> String { Monatsspanne.namen[(d - 1) / 3] }
        let teil = ["Anfang ", "Mitte ", "Ende "]
        func beginn(_ d: Int) -> String { (d - 1) % 3 == 0 ? monat(d) : teil[(d - 1) % 3] + monat(d) }
        guard let bis else { return "ab \(beginn(von))" }
        if von == bis { return teil[(von - 1) % 3] + monat(von) }
        let schluss = (bis - 1) % 3 == 2 ? monat(bis) : teil[(bis - 1) % 3] + monat(bis)
        return beginn(von) == schluss ? schluss : "\(beginn(von)) bis \(schluss)"
    }
}

enum Anbauschritt: String, CaseIterable, Identifiable, Codable, Sendable {
    case vorkultur, aussaat, pflanzung, ernte

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .vorkultur: "Drinnen vorziehen"
        case .aussaat: "Ins Beet säen"
        case .pflanzung: "Ins Beet pflanzen"
        case .ernte: "Ernten"
        }
    }

    var symbol: String {
        switch self {
        case .vorkultur: "house"
        case .aussaat: "circle.grid.3x3.fill"
        case .pflanzung: "leaf"
        case .ernte: "basket"
        }
    }
}

struct Anbaudaten: Decodable, Sendable {
    struct Quelle: Decodable, Equatable, Hashable, Sendable {
        enum Ort: String, Decodable, Sendable { case wikipedia, wikibooks, wikipediaEn }
        let ort: Ort
        let titel: String
        /// Version der Seite, aus der die Angabe stammt.
        let stand: Int

        var name: String {
            switch ort {
            case .wikipedia: "Wikipedia: \(titel)"
            case .wikibooks: "Wikibooks: \(titel.replacing("/ ", with: ", "))"
            case .wikipediaEn: "Wikipedia (englisch): \(titel)"
            }
        }

        var adresse: URL? {
            let host = switch ort {
            case .wikipedia: "de.wikipedia.org"
            case .wikibooks: "de.wikibooks.org"
            case .wikipediaEn: "en.wikipedia.org"
            }
            return URL(string: "https://\(host)/w/index.php?oldid=\(stand)")
        }
    }

    struct Zeit: Decodable, Equatable, Sendable {
        let art: Anbauschritt
        let von: Int
        let bis: Int?
        var fenster: Zeitfenster { Zeitfenster(von: von, bis: bis) }
    }

    struct Art: Decodable, Sendable {
        /// Kennung des Steckbriefs.
        let id: String
        let zeiten: [Zeit]?
        let hinweis: String?
        /// Jahre bis zur nächsten Pflanze derselben Familie im selben Beet.
        let pauseVon: Int?
        let pauseBis: Int?
        let quellen: [Quelle]
    }

    /// Nennt eine Quelle das Paar gut und eine andere schlecht, stehen beide da.
    struct Nachbarn: Decodable, Sendable {
        let a: String
        let b: String
        let gut: [Int]?
        let schlecht: [Int]?
        let hinweis: String?
    }

    let arten: [Art]
    let nachbarquellen: [Quelle]
    let nachbarn: [Nachbarn]

    static let mitgeliefert: Anbaudaten = {
        guard let adresse = Bundle.main.url(forResource: "Anbaudaten", withExtension: "json"),
              let daten = try? JSONDecoder().decode(Anbaudaten.self, from: Data(contentsOf: adresse)) else {
            return Anbaudaten(arten: [], nachbarquellen: [], nachbarn: [])
        }
        return daten
    }()

    private static let nachArt = Dictionary(mitgeliefert.arten.map { ($0.id, $0) }) { a, _ in a }
    private static let nachPaar = Dictionary(mitgeliefert.nachbarn.map { (Set([$0.a, $0.b]), $0) }) { a, _ in a }

    static func art(_ id: String) -> Art? { nachArt[id] }
    /// Quellen aller Aussagen zu Nachbarn dieser Art.
    static func nachbarquellen(fuer id: String) -> [Quelle] {
        let nummern = Set(mitgeliefert.nachbarn.filter { $0.a == id || $0.b == id }.flatMap { ($0.gut ?? []) + ($0.schlecht ?? []) })
        return nummern.sorted().compactMap { mitgeliefert.nachbarquellen.indices.contains($0) ? mitgeliefert.nachbarquellen[$0] : nil }
    }
    static func paar(_ a: String, _ b: String) -> Nachbarn? { a == b ? nil : nachPaar[[a, b]] }
}

/// Alles zum Anbau einer Art, eigene Angaben zuerst.
struct Anbauangaben {
    let steckbrief: Steckbrief
    let art: Anbaudaten.Art?

    init(_ steckbrief: Steckbrief) {
        self.steckbrief = steckbrief
        art = Anbaudaten.art(steckbrief.id)
    }

    private func eigene(_ schritt: Anbauschritt) -> Monatsspanne? {
        switch schritt {
        case .vorkultur: steckbrief.vorkultur
        case .aussaat: steckbrief.aussaat
        case .pflanzung: steckbrief.pflanzung
        case .ernte: steckbrief.ernte
        }
    }

    func istEigen(_ schritt: Anbauschritt) -> Bool { eigene(schritt) != nil }

    func zeiten(_ schritt: Anbauschritt) -> [Zeitfenster] {
        eigene(schritt).map { [Zeitfenster($0)] } ?? (art?.zeiten ?? []).filter { $0.art == schritt }.map(\.fenster)
    }

    /// „März, August bis September“; `nil` = unbekannt.
    func text(_ schritt: Anbauschritt) -> String? {
        let zeiten = zeiten(schritt)
        return zeiten.isEmpty ? nil : zeiten.map(\.text).joined(separator: " und ")
    }

    var hatZeiten: Bool { Anbauschritt.allCases.contains { !zeiten($0).isEmpty } }

    /// Jahre Pause zur selben Familie.
    var pause: (von: Int, bis: Int?)? {
        steckbrief.anbaupause.map { ($0, nil) } ?? art?.pauseVon.map { ($0, art?.pauseBis) }
    }

    var pausenText: String? {
        pause.map { p in
            if let bis = p.bis { "\(p.von) bis \(bis) Jahre" } else if steckbrief.anbaupause != nil { p.von == 1 ? "1 Jahr" : "\(p.von) Jahre" } else { "mindestens \(p.von) Jahre" }
        }
    }
}
