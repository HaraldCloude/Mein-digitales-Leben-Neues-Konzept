// Mein Garten – Rückblicke und Markdown-Export des Gartentagebuchs (M02.12), Etappe MG12.
// Rückblicke zeigen nur, was wirklich eingetragen ist; Geplantes zählt nicht mit.

import Foundation

enum Zeitraumart: String, CaseIterable, Identifiable, Sendable {
    case woche, monat, saison, jahr

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .woche: "Woche"
        case .monat: "Monat"
        case .saison: "Jahreszeit"
        case .jahr: "Jahr"
        }
    }
}

struct Rueckblickzeitraum: Equatable, Sendable {
    var art: Zeitraumart
    var anker: Date

    func intervall(_ k: Calendar = .current) -> DateInterval {
        switch art {
        case .woche: return k.dateInterval(of: .weekOfYear, for: anker) ?? DateInterval(start: anker, duration: 7 * 86_400)
        case .monat: return k.dateInterval(of: .month, for: anker) ?? DateInterval(start: anker, duration: 30 * 86_400)
        case .jahr: return k.dateInterval(of: .year, for: anker) ?? DateInterval(start: anker, duration: 365 * 86_400)
        case .saison:
            let (start, _) = Self.saison(anker, k)
            let ende = k.date(byAdding: .month, value: 3, to: start) ?? start
            return DateInterval(start: start, end: ende)
        }
    }

    /// Meteorologische Jahreszeiten: Frühling März bis Mai, Sommer Juni bis August, Herbst September bis November,
    /// Winter Dezember bis Februar.
    private static func saison(_ d: Date, _ k: Calendar) -> (start: Date, name: String) {
        let jahr = k.component(.year, from: d), monat = k.component(.month, from: d)
        let (startMonat, startJahr, name): (Int, Int, String) = switch monat {
        case 3...5: (3, jahr, "Frühling \(jahr)")
        case 6...8: (6, jahr, "Sommer \(jahr)")
        case 9...11: (9, jahr, "Herbst \(jahr)")
        case 12: (12, jahr, "Winter \(jahr)/\(String(format: "%02d", (jahr + 1) % 100))")
        default: (12, jahr - 1, "Winter \(jahr - 1)/\(String(format: "%02d", jahr % 100))")
        }
        return (k.date(from: DateComponents(year: startJahr, month: startMonat, day: 1)) ?? d, name)
    }

    func titel(_ k: Calendar = .current) -> String {
        switch art {
        case .woche:
            let i = intervall(k), letzter = i.end.addingTimeInterval(-1)
            return "KW \(k.component(.weekOfYear, from: anker)): \(i.start.formatted(.dateTime.day().month(.abbreviated))) bis \(letzter.formatted(.dateTime.day().month(.abbreviated).year()))"
        case .monat: return anker.formatted(.dateTime.month(.wide).year())
        case .saison: return Self.saison(anker, k).name
        case .jahr: return String(k.component(.year, from: anker))
        }
    }

    func verschoben(_ schritte: Int, _ k: Calendar = .current) -> Rueckblickzeitraum {
        let (komponente, faktor): (Calendar.Component, Int) = switch art {
        case .woche: (.day, 7)
        case .monat: (.month, 1)
        case .saison: (.month, 3)
        case .jahr: (.year, 1)
        }
        let start = intervall(k).start
        return Rueckblickzeitraum(art: art, anker: k.date(byAdding: komponente, value: schritte * faktor, to: start) ?? anker)
    }

    /// Derselbe Zeitraum ein Jahr früher.
    func vorjahr(_ k: Calendar = .current) -> Rueckblickzeitraum {
        Rueckblickzeitraum(art: art, anker: k.date(byAdding: .year, value: -1, to: anker) ?? anker)
    }

    /// Liegt der Zeitraum ganz in der Zukunft, gibt es nichts zurückzublicken.
    func istZukunft(jetzt: Date, _ k: Calendar = .current) -> Bool { intervall(k).start > jetzt }
}

struct Rueckblick: Equatable {
    let titel: String
    /// Älteste zuerst.
    let ereignisse: [Gartenereignis]
    /// Anzahl je Art im gleichen Zeitraum des Vorjahres.
    let vorjahr: [Ereignisart: Int]

    init(titel: String, ereignisse: [Gartenereignis], in intervall: DateInterval, vorjahr: [Gartenereignis] = []) {
        self.titel = titel
        self.ereignisse = ereignisse.filter { intervall.start <= $0.datum && $0.datum < intervall.end }.sorted { ($0.datum, $0.text) < ($1.datum, $1.text) }
        self.vorjahr = Dictionary(grouping: vorjahr, by: \.art).mapValues(\.count)
    }

    var jeArt: [(art: Ereignisart, ereignisse: [Gartenereignis])] {
        let g = Dictionary(grouping: ereignisse, by: \.art)
        return Ereignisart.allCases.compactMap { a in g[a].map { (a, $0) } }
    }

    func vergleich(_ art: Ereignisart, anzahl: Int) -> String? {
        guard !vorjahr.isEmpty else { return nil }
        return "Vorjahr \(vorjahr[art] ?? 0)"
    }

    /// Vorschlag für einen Tagebucheintrag; gespeichert wird er erst, wenn man ihn sichert.
    var vorschlag: Eintragswerte {
        var zeilen = jeArt.map { a, e in
            var gesehen = Set<String>()
            let beispiele = Array(e.map(\.text).filter { gesehen.insert($0).inserted }.prefix(3))
            return "- \(a.bezeichnung): \(e.count)" + (beispiele.isEmpty ? "" : " (\(beispiele.joined(separator: "; "))\(e.count > beispiele.count ? " …" : ""))")
        }
        if zeilen.isEmpty { zeilen = ["- In diesem Zeitraum ist nichts eingetragen."] }
        return Eintragswerte(datum: .now, titel: "Rückblick \(titel)", text: zeilen.joined(separator: "\n"), schlagwoerter: ["Rückblick"], verweise: ereignisse)
    }
}

/// Markdown-Dateien mit YAML-Kopf für Obsidian. Ohne Standort; Fotos nur, wenn gewünscht.
enum Tagebuchexport {
    static let schema = "meingarten-tagebuch-1"

    struct Datei: Equatable {
        var name: String
        var inhalt: Data
    }

    struct Bild: Equatable {
        var kennung: UUID
        var daten: Data
    }

    static func dateien(_ eintraege: [Eintragswerte], bilder: [UUID: [Bild]] = [:], mitFotos: Bool) -> [Datei] {
        var vergeben = Set<String>(), ergebnis: [Datei] = []
        func frei(_ kern: String, _ endung: String) -> String {
            var name = "\(kern).\(endung)", n = 2
            while !vergeben.insert(name.lowercased()).inserted { name = "\(kern) \(n).\(endung)"; n += 1 }
            return name
        }
        for e in eintraege.sorted(by: { $0.datum < $1.datum }) {
            var fotos: [String] = []
            if mitFotos {
                for (i, b) in (bilder[e.id] ?? []).enumerated() {
                    let name = frei("\(tag(e.datum)) \(dateiname(e.ueberschrift)) Foto \(i + 1)", "jpg")
                    fotos.append(name)
                    ergebnis.append(Datei(name: name, inhalt: b.daten))
                }
            }
            ergebnis.append(Datei(name: frei("\(tag(e.datum)) \(dateiname(e.ueberschrift))", "md"), inhalt: Data(markdown(e, fotos: fotos).utf8)))
        }
        return ergebnis
    }

    static func markdown(_ e: Eintragswerte, fotos: [String] = []) -> String {
        var kopf = ["---", "id: \(e.id.uuidString)", "datum: \(tag(e.datum))", "schema: \(schema)"]
        kopf.append("tags: [" + e.schlagwoerter.map(yaml).joined(separator: ", ") + "]")
        if !e.bezugName.isEmpty { kopf.append("bezug: \(yaml(e.bezugName))") }
        kopf.append("---")
        var teile = [kopf.joined(separator: "\n"), "# \(e.ueberschrift)"]
        if !e.text.isEmpty { teile.append(e.text) }
        if !fotos.isEmpty { teile.append(fotos.map { "![[\($0)]]" }.joined(separator: "\n")) }
        if !e.verweise.isEmpty {
            teile.append("## Aus Mein Garten\n" + e.verweise.map { "- \(tag($0.datum)) \($0.art.bezeichnung): \($0.text)" }.joined(separator: "\n"))
        }
        return teile.joined(separator: "\n\n") + "\n"
    }

    /// 2026-12-17, unabhängig von der Spracheinstellung.
    static func tag(_ d: Date, _ k: Calendar = .current) -> String {
        let c = k.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func dateiname(_ s: String) -> String {
        let verboten = CharacterSet(charactersIn: "/\\:*?\"<>|#^[]").union(.newlines).union(.controlCharacters)
        let sauber = s.unicodeScalars.map { verboten.contains($0) ? " " : String($0) }.joined()
            .split(separator: " ").joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return sauber.isEmpty ? "Eintrag" : String(sauber.prefix(60))
    }

    static func yaml(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"").replacingOccurrences(of: "\n", with: " ") + "\""
    }
}
