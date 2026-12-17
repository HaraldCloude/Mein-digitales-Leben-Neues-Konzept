// Mein Garten – Gartentagebuch (Modulkonzept M02.12), Etappe MG12.
// Eigene Texte; Ereignisse aus der App kommen nur nach Bestätigung hinein und bleiben mit Datum und Herkunft erhalten.

import Foundation
import SwiftData

enum Ereignisart: String, CaseIterable, Identifiable, Codable, Sendable {
    case arbeit, ernte, bluete, aussaat, wasser, duengung, gesundheit

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .arbeit: "Arbeiten"
        case .ernte: "Ernten"
        case .bluete: "Blüten"
        case .aussaat: "Aussaaten"
        case .wasser: "Gießen und Regen"
        case .duengung: "Düngen und Bodengaben"
        case .gesundheit: "Pflanzengesundheit"
        }
    }

    var symbol: String {
        switch self {
        case .arbeit: "checkmark.circle"
        case .ernte: "basket"
        case .bluete: "camera.macro"
        case .aussaat: "leaf"
        case .wasser: "drop"
        case .duengung: "shippingbox"
        case .gesundheit: "cross.case"
        }
    }
}

/// Ein bestätigtes Ereignis, so wie es an diesem Tag in der App stand.
struct Gartenereignis: Codable, Hashable, Identifiable, Sendable {
    var art: Ereignisart
    var datum: Date
    var text: String
    var id: String { "\(art.rawValue)|\(datum.timeIntervalSinceReferenceDate)|\(text)" }
}

/// Worauf sich ein Eintrag bezieht; höchstens eines.
enum Tagebuchbezug: Hashable, Codable, Sendable {
    case keiner, garten(UUID), beet(UUID), pflanze(UUID)
}

struct Eintragswerte: Codable, Equatable, Sendable {
    var id = UUID()
    var datum = Date.now
    var titel = ""
    /// Markdown.
    var text = ""
    var schlagwoerter: [String] = []
    var bezug = Tagebuchbezug.keiner
    /// Name von Garten, Beet oder Pflanze beim Sichern; bleibt lesbar, wenn sie gelöscht werden.
    var bezugName = ""
    var verweise: [Gartenereignis] = []

    var leer: Bool { titel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var ueberschrift: String {
        let t = titel.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        return text.split(separator: "\n").first.map { String($0.prefix(60)) }?.trimmingCharacters(in: CharacterSet(charactersIn: "# ")) ?? "Ohne Titel"
    }

    /// „Tomaten, #Regen  ernte“ → ["Tomaten", "Regen", "ernte"]; doppelte (ohne Groß- und Kleinschreibung) fallen weg.
    static func schlagwoerter(aus text: String) -> [String] {
        var gesehen = Set<String>(), ergebnis: [String] = []
        for teil in text.split(whereSeparator: { $0 == "," || $0 == ";" || $0.isWhitespace }) {
            let wort = teil.trimmingCharacters(in: CharacterSet(charactersIn: "#").union(.whitespaces))
            guard !wort.isEmpty, gesehen.insert(wort.lowercased()).inserted else { continue }
            ergebnis.append(String(wort.prefix(40)))
        }
        return ergebnis
    }

    /// Für die Suche: Titel, Text, Schlagwörter und Bezug.
    func passt(zu suche: String) -> Bool {
        let s = suche.trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return true }
        return [titel, text, bezugName, schlagwoerter.joined(separator: " ")].contains { $0.localizedStandardContains(s) }
    }
}

/// Eine frühere Fassung; Änderungen überschreiben nie still.
struct Fassung: Codable, Equatable, Sendable {
    var geaendertAm: Date
    var titel: String
    var text: String
    var schlagwoerter: [String]
}

@Model
final class Tagebucheintrag {
    var kennung: UUID = UUID()
    /// Für die Sortierung; steht auch in den Werten.
    var datum: Date = Date.now
    var titel: String = ""
    /// Eintragswerte als JSON.
    var daten: Data = Data()
    /// Frühere Fassungen als JSON, älteste zuerst.
    var fassungenDaten: Data = Data()
    /// Gesetzt = im Papierkorb.
    var geloeschtAm: Date?
    var geaendertAm: Date?
    var angelegtAm: Date = Date.now

    init(_ werte: Eintragswerte, angelegtAm: Date = .now) {
        self.angelegtAm = angelegtAm
        self.werte = werte
    }

    var werte: Eintragswerte {
        get { (try? JSONDecoder().decode(Eintragswerte.self, from: daten)) ?? Eintragswerte(id: kennung, datum: datum, titel: titel) }
        set { (kennung, datum, titel, daten) = (newValue.id, newValue.datum, newValue.titel, (try? JSONEncoder().encode(newValue)) ?? daten) }
    }

    var fassungen: [Fassung] {
        get { (try? JSONDecoder().decode([Fassung].self, from: fassungenDaten)) ?? [] }
        set { fassungenDaten = (try? JSONEncoder().encode(newValue)) ?? fassungenDaten }
    }
}

enum Papierkorb {
    static let tage = 30

    /// Ganze Tage, bis der Eintrag endgültig gelöscht wird.
    static func restTage(geloeschtAm: Date, jetzt: Date = .now, _ kalender: Calendar = .current) -> Int {
        let ende = kalender.date(byAdding: .day, value: tage, to: geloeschtAm) ?? geloeschtAm
        return max(0, kalender.dateComponents([.day], from: kalender.startOfDay(for: jetzt), to: kalender.startOfDay(for: ende)).day ?? 0)
    }

    static func abgelaufen(geloeschtAm: Date, jetzt: Date = .now, _ kalender: Calendar = .current) -> Bool {
        (kalender.date(byAdding: .day, value: tage, to: geloeschtAm) ?? geloeschtAm) <= jetzt
    }
}
