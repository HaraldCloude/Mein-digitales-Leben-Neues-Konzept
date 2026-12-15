// LifeTime – Wiederholungen für Arbeiten und Termine (Mein Garten, Etappe MG2). Gerechnet wird in ganzen Tagen.

import Foundation

/// Als Text speicherbar, z. B. „tage:3“ oder „wochentage:2,5“.
public enum Wiederholung: Hashable, Sendable, RawRepresentable {
    case einmalig
    /// Alle x Tage, gezählt ab dem Tag des Abhakens.
    case tage(Int)
    /// Alle x Wochen, gezählt ab dem Tag des Abhakens.
    case wochen(Int)
    /// Feste Wochentage wie im Kalender: 1 = Sonntag … 7 = Samstag.
    case wochentage(Set<Int>)
    /// Jedes Jahr am selben Datum.
    case jaehrlich

    public init?(rawValue: String) {
        let teile = rawValue.split(separator: ":", maxSplits: 1).map(String.init)
        let zahlen = teile.count == 2 ? teile[1].split(separator: ",").compactMap { Int($0) } : []
        switch teile.first {
        case "einmalig": self = .einmalig
        case "jaehrlich": self = .jaehrlich
        case "tage": guard let n = zahlen.first, n > 0 else { return nil }; self = .tage(n)
        case "wochen": guard let n = zahlen.first, n > 0 else { return nil }; self = .wochen(n)
        case "wochentage":
            let tage = Set(zahlen.filter { (1...7).contains($0) })
            guard !tage.isEmpty else { return nil }
            self = .wochentage(tage)
        default: return nil
        }
    }

    public var rawValue: String {
        switch self {
        case .einmalig: "einmalig"
        case .tage(let n): "tage:\(n)"
        case .wochen(let n): "wochen:\(n)"
        case .wochentage(let tage): "wochentage:" + tage.sorted().map(String.init).joined(separator: ",")
        case .jaehrlich: "jaehrlich"
        }
    }

    /// „alle 3 Tage“, „Mo., Do.“, „jedes Jahr“
    public var text: String {
        switch self {
        case .einmalig: return "einmalig"
        case .tage(let n): return n == 1 ? "jeden Tag" : "alle \(n) Tage"
        case .wochen(let n): return n == 1 ? "jede Woche" : "alle \(n) Wochen"
        case .jaehrlich: return "jedes Jahr"
        case .wochentage(let tage):
            if tage.count == 7 { return "jeden Tag" }
            let namen = ["So.", "Mo.", "Di.", "Mi.", "Do.", "Fr.", "Sa."]
            return Self.wochenfolge.filter(tage.contains).map { namen[$0 - 1] }.joined(separator: ", ")
        }
    }

    /// Wochentage in deutscher Reihenfolge, Montag zuerst.
    public static let wochenfolge = [2, 3, 4, 5, 6, 7, 1]
}

extension Zeitangaben {
    /// Der Tag, gespeichert als 12 Uhr: So bleibt es auch nach einer Zeitumstellung oder Reise meist derselbe Tag.
    public func tagesmitte(_ datum: Date) -> Date {
        kalender.date(bySettingHour: 12, minute: 0, second: 0, of: datum) ?? datum
    }

    /// Erster Termin ab `start`. Nur bei festen Wochentagen kann das ein späterer Tag sein.
    public func ersterTermin(_ wiederholung: Wiederholung, ab start: Date) -> Date {
        guard case .wochentage(let tage) = wiederholung else { return tagesmitte(start) }
        return tagesmitte((0..<7).lazy.map { plus($0, start) }
            .first { tage.contains(kalender.component(.weekday, from: $0)) } ?? start)
    }

    /// Nächster Termin, nachdem der von `faellig` am Tag `erledigt` abgehakt wurde; `nil` bei einmalig.
    public func naechsterTermin(_ wiederholung: Wiederholung, faellig: Date, erledigt: Date) -> Date? {
        switch wiederholung {
        case .einmalig: return nil
        case .tage(let n): return tagesmitte(plus(n, erledigt))
        case .wochen(let n): return tagesmitte(plus(7 * n, erledigt))
        case .wochentage:
            // Früher erledigt: der abgehakte Termin zählt. Später erledigt: ab dem Tag danach.
            return ersterTermin(wiederholung, ab: plus(1, max(tagesmitte(faellig), tagesmitte(erledigt))))
        case .jaehrlich:
            let mitte = tagesmitte(faellig), heute = tagesmitte(erledigt)
            return (1...200).lazy.compactMap { kalender.date(byAdding: .year, value: $0, to: mitte) }
                .first { $0 > heute }.map(tagesmitte)
        }
    }

    private func plus(_ tage: Int, _ datum: Date) -> Date {
        kalender.date(byAdding: .day, value: tage, to: datum) ?? datum
    }
}
