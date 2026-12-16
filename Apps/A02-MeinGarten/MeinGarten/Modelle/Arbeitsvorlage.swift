// Mein Garten – Arbeitsbibliothek mit 48 Vorlagen und eigene Vorlagen (Modulkonzept M02.07), Etappe MG9.
// Die Schritte sind allgemein gehalten und keine geprüfte Anleitung für eine bestimmte Pflanze; das steht auch in der App.

import Foundation
import SwiftData

enum Vorlagengruppe: String, CaseIterable, Identifiable, Codable, Sendable {
    case boden, pflanzen, schnitt, rasen, wege, wasser, winter, gewaechshaus, geraete, planung

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .boden: "Boden und Beet"
        case .pflanzen: "Pflanzen"
        case .schnitt: "Gehölze und Hecken"
        case .rasen: "Rasen und Laub"
        case .wege: "Wege und Terrasse"
        case .wasser: "Wasser"
        case .winter: "Winter und Wetter"
        case .gewaechshaus: "Gewächshaus und Frühbeet"
        case .geraete: "Werkzeug und Material"
        case .planung: "Planung"
        }
    }
}

struct Arbeitsvorlage: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    /// `nil` bei eigenen Vorlagen.
    var gruppe: Vorlagengruppe?
    var art: ArbeitsArt
    var schritte: [String] = []
    var werkzeug: [String] = []
    var material: [String] = []
    var sicherheit: [String] = []
    /// Hinweis auf § 39 Bundesnaturschutzgesetz und Nester.
    var schnittrecht: Bool?
    /// Bei Frost besser warten.
    var frostfrei: Bool?
    /// Schätzung; fehlt sie, gilt der gemeinsame Anfangswert.
    var minuten: Int?

    static let anfangsMinuten = 15
    var geplanteMinuten: Int { minuten ?? Self.anfangsMinuten }
    var eigen: Bool { gruppe == nil }

    /// Wird in die Arbeit kopiert und lässt sich dort ändern.
    var anleitung: String { schritte.joined(separator: "\n") }

    func passt(zu suchtext: String) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespacesAndNewlines)
        return suche.isEmpty || ([name, gruppe?.bezeichnung ?? "", art.bezeichnung] + schritte + werkzeug + material).contains { $0.localizedStandardContains(suche) }
    }

    /// Die 48 mitgelieferten Vorlagen in der Reihenfolge des Konzepts.
    static let mitgeliefert: [Arbeitsvorlage] = {
        guard let datei = Bundle.main.url(forResource: "Arbeitsvorlagen", withExtension: "json"), let daten = try? Data(contentsOf: datei) else { return [] }
        return (try? JSONDecoder().decode([Arbeitsvorlage].self, from: daten)) ?? []
    }()
}

@Model
final class EigeneArbeitsvorlage {
    var kennung: UUID = UUID()
    var name: String = ""
    /// ArbeitsArt als Text.
    var art: String = ArbeitsArt.sonstiges.rawValue
    /// Je Zeile ein Eintrag.
    var schritte: String = ""
    var werkzeug: String = ""
    var material: String = ""
    var sicherheit: String = ""
    var schnittrecht: Bool = false
    var frostfrei: Bool = false
    var minuten: Int?
    var angelegtAm: Date = Date.now

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var vorlage: Arbeitsvorlage {
        Arbeitsvorlage(id: kennung.uuidString, name: name, gruppe: nil, art: ArbeitsArt(rawValue: art) ?? .sonstiges, schritte: zeilen(schritte),
                       werkzeug: zeilen(werkzeug), material: zeilen(material), sicherheit: zeilen(sicherheit),
                       schnittrecht: schnittrecht, frostfrei: frostfrei, minuten: minuten)
    }
}

/// Nicht leere Zeilen ohne Leerraum am Rand.
func zeilen(_ text: String) -> [String] { text.split(whereSeparator: \.isNewline).map { sauber(String($0)) }.filter { !$0.isEmpty } }

extension [EigeneArbeitsvorlage] {
    /// Vorlage zu einer gemerkten Kennung, eigene oder mitgelieferte.
    func finde(_ id: String) -> Arbeitsvorlage? {
        id.isEmpty ? nil : first { $0.kennung.uuidString == id }?.vorlage ?? Arbeitsvorlage.mitgeliefert.first { $0.id == id }
    }
}

/// Wortlaut sinngemäß nach § 39 Absatz 5 Satz 1 Nummer 2 Bundesnaturschutzgesetz, gelesen am 16.12.2026. Keine Rechtsauskunft.
enum Schnittrecht {
    static let quelle = URL(string: "https://www.gesetze-im-internet.de/bnatschg_2009/__39.html")!
    static let text = "Vom 1. März bis 30. September ist es in Deutschland verboten, Hecken, Gebüsche und andere Gehölze abzuschneiden, auf den Stock zu setzen oder zu beseitigen. Schonende Form- und Pflegeschnitte am Zuwachs sind erlaubt. Für Bäume auf gärtnerisch genutzten Flächen gibt es eine Ausnahme. Länder und Gemeinden können strengere Regeln haben."
    static let nester = "Sieh vor jedem Schnitt nach Nestern. Brüten Vögel darin oder bist du unsicher, verschiebe die Arbeit."

    /// Liegt der Tag in der Schutzzeit?
    static func schutzzeit(_ datum: Date, kalender: Calendar = .current) -> Bool { (3...9).contains(kalender.component(.month, from: datum)) }
}
