// Mein Leben – welche Aufgaben in welcher Ansicht stehen und in welcher Reihenfolge (Etappe ML2, M01.03 Abschnitt 5).

import Foundation
import LifeTime

enum Aufgabensicht: String, CaseIterable, Identifiable, Sendable {
    case heute, siebenTage, alle, ohneTermin, wartend, erledigt

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .heute: "Heute"
        case .siebenTage: "Nächste 7 Tage"
        case .alle: "Alle offenen"
        case .ohneTermin: "Ohne Termin"
        case .wartend: "Wartend"
        case .erledigt: "Erledigt"
        }
    }

    var symbol: String {
        switch self {
        case .heute: "sun.max"
        case .siebenTage: "calendar"
        case .alle: "tray.full"
        case .ohneTermin: "tray"
        case .wartend: "hourglass"
        case .erledigt: "checkmark.circle"
        }
    }
}

struct Aufgabenabschnitt: Identifiable {
    var titel: String
    var aufgaben: [Aufgabe]
    var id: String { titel }
}

enum Aufgabenliste {
    /// Offene Aufgaben einer Ansicht, nach Fälligkeit gegliedert. Leere Abschnitte entfallen.
    static func abschnitte(_ aufgaben: [Aufgabe], sicht: Aufgabensicht, jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> [Aufgabenabschnitt] {
        let offene = aufgaben.filter { $0.erledigtAm == nil && (sicht != .wartend || $0.stand == .wartend) }
        let ende = zeit.kalender.date(byAdding: .day, value: 7, to: zeit.kalender.startOfDay(for: jetzt)) ?? jetzt
        func mit(_ faelligkeit: Zeitangaben.Faelligkeit, bis grenze: Date = .distantFuture) -> [Aufgabe] {
            offene.filter { a in a.faelligAm.map { zeit.faelligkeit($0, jetzt: jetzt) == faelligkeit && $0 < grenze } ?? false }
                .sorted(by: nachTermin)
        }
        let ueberfaellig = Aufgabenabschnitt(titel: "Überfällig", aufgaben: mit(.ueberfaellig))
        let heute = Aufgabenabschnitt(titel: "Heute", aufgaben: mit(.heute))
        let ohne = Aufgabenabschnitt(titel: "Ohne Termin", aufgaben: offene.filter { $0.faelligAm == nil }.sorted(by: nachTermin))
        let alle: [Aufgabenabschnitt] = switch sicht {
        case .heute: [ueberfaellig, heute]
        case .siebenTage: [ueberfaellig, heute, Aufgabenabschnitt(titel: "Nächste Tage", aufgaben: mit(.spaeter, bis: ende))]
        case .alle, .wartend: [ueberfaellig, heute, Aufgabenabschnitt(titel: "Demnächst", aufgaben: mit(.spaeter)), ohne]
        case .ohneTermin: [ohne]
        case .erledigt: []
        }
        return alle.filter { !$0.aufgaben.isEmpty }
    }

    /// Früher fällig zuerst, am selben Tag nach Priorität, dann nach Titel. Ohne Termin zählt nur die Priorität.
    static func nachTermin(_ a: Aufgabe, _ b: Aufgabe) -> Bool {
        (a.faelligAm ?? .distantFuture, a.prioritaet, a.titel) < (b.faelligAm ?? .distantFuture, b.prioritaet, b.titel)
    }

    static func passt(_ aufgabe: Aufgabe, suche: String, kategorie: Aufgabenkategorie?) -> Bool {
        let text = suche.trimmingCharacters(in: .whitespaces)
        return (kategorie == nil || aufgabe.art == kategorie)
            && (text.isEmpty || aufgabe.titel.localizedStandardContains(text) || aufgabe.notiz.localizedStandardContains(text))
    }
}
