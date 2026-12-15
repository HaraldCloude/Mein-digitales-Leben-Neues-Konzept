// LifeTime – Wiederholungen für Arbeiten, Aufgaben und Termine (Mein Garten MG2, Mein Leben ML2). Gerechnet wird in ganzen Tagen.

import Foundation

/// Als Text speicherbar, z. B. „tage:3“ oder „wochentage:2,5“.
public enum Wiederholung: Hashable, Sendable, RawRepresentable {
    case einmalig
    /// Alle x Tage, gezählt ab dem Tag des Abhakens.
    case tage(Int)
    /// Alle x Wochen, gezählt ab dem Tag des Abhakens.
    case wochen(Int)
    /// Alle x Monate; 3 = vierteljährlich, 6 = halbjährlich.
    case monate(Int)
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
        case "monate": guard let n = zahlen.first, n > 0 else { return nil }; self = .monate(n)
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
        case .monate(let n): "monate:\(n)"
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
        case .monate(let n): return n == 1 ? "jeden Monat" : "alle \(n) Monate"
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
        case .monate(let n): return kalender.date(byAdding: .month, value: n, to: erledigt).map(tagesmitte)
        case .wochentage:
            // Früher erledigt: der abgehakte Termin zählt. Später erledigt: ab dem Tag danach.
            return ersterTermin(wiederholung, ab: plus(1, max(tagesmitte(faellig), tagesmitte(erledigt))))
        case .jaehrlich:
            let mitte = tagesmitte(faellig), heute = tagesmitte(erledigt)
            return (1...200).lazy.compactMap { kalender.date(byAdding: .year, value: $0, to: mitte) }
                .first { $0 > heute }.map(tagesmitte)
        }
    }

    /// Nächster Termin im festen Takt ab `anker`, gleich wann abgehakt wird. Versäumte Termine fallen dabei weg:
    /// Der nächste liegt immer nach `faellig` und nach `erledigt`. Monate zählen ab dem Anker, damit der 31. nach
    /// einem kurzen Monat wieder der 31. ist.
    public func naechsterKalendertermin(_ wiederholung: Wiederholung, anker: Date, faellig: Date, erledigt: Date) -> Date? {
        let einheit: Calendar.Component, schritt: Int
        switch wiederholung {
        case .einmalig: return nil
        case .wochentage: return naechsterTermin(wiederholung, faellig: faellig, erledigt: erledigt)
        case .tage(let n): (einheit, schritt) = (.day, n)
        case .wochen(let n): (einheit, schritt) = (.day, 7 * n)
        case .monate(let n): (einheit, schritt) = (.month, n)
        case .jaehrlich: (einheit, schritt) = (.year, 1)
        }
        let start = tagesmitte(anker), grenze = max(tagesmitte(faellig), tagesmitte(erledigt))
        let vergangen = kalender.dateComponents([einheit], from: start, to: grenze).value(for: einheit) ?? 0
        var nummer = max(1, vergangen / schritt)
        while let termin = kalender.date(byAdding: einheit, value: nummer * schritt, to: start).map(tagesmitte) {
            if termin > grenze { return termin }
            nummer += 1
        }
        return nil
    }

    /// Wie viele weitere Termine seit `faellig` bis einschließlich heute dazugekommen sind (höchstens 99).
    public func versaeumteTermine(_ wiederholung: Wiederholung, anker: Date, faellig: Date, jetzt: Date) -> Int {
        var termin = faellig, anzahl = 0
        while anzahl < 99, let naechster = naechsterKalendertermin(wiederholung, anker: anker, faellig: termin, erledigt: termin),
              faelligkeit(naechster, jetzt: jetzt) != .spaeter {
            termin = naechster
            anzahl += 1
        }
        return anzahl
    }

    private func plus(_ tage: Int, _ datum: Date) -> Date {
        kalender.date(byAdding: .day, value: tage, to: datum) ?? datum
    }
}

// MARK: - Serien im Kalender (Mein Leben, Etappe ML3)

extension Zeitangaben {
    /// Alle Anfänge einer Serie mit `von` <= Anfang < `bis`. Die Uhrzeit von `beginn` bleibt, auch über die Zeitumstellung.
    /// Monate und Jahre zählen ab `beginn`, damit der 31. nach einem kurzen Monat wieder der 31. ist.
    /// - Parameter letzterTag: Tag, an dem die Serie noch stattfinden darf; `nil` = ohne Ende.
    public func vorkommen(_ wiederholung: Wiederholung, beginn: Date, letzterTag: Date? = nil, von: Date, bis: Date) -> [Date] {
        var grenze = bis
        if let letzterTag, let danach = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: letzterTag)) {
            grenze = min(grenze, danach)
        }
        let einheit: Calendar.Component, schritt: Int
        var wochentage: Set<Int>?
        switch wiederholung {
        case .einmalig: return beginn >= von && beginn < grenze ? [beginn] : []
        case .wochentage(let tage): (einheit, schritt, wochentage) = (.day, 1, tage)
        case .tage(let n): (einheit, schritt) = (.day, n)
        case .wochen(let n): (einheit, schritt) = (.day, 7 * n)
        case .monate(let n): (einheit, schritt) = (.month, n)
        case .jaehrlich: (einheit, schritt) = (.year, 1)
        }
        // Einen Schritt vor dem Fenster anfangen; was davor liegt, fällt unten heraus.
        let vergangen = kalender.dateComponents([einheit], from: beginn, to: max(beginn, von)).value(for: einheit) ?? 0
        var nummer = max(0, vergangen / schritt - 1), liste: [Date] = []
        while let termin = kalender.date(byAdding: einheit, value: nummer * schritt, to: beginn), termin < grenze {
            if termin >= von, wochentage?.contains(kalender.component(.weekday, from: termin)) ?? true { liste.append(termin) }
            nummer += 1
        }
        return liste
    }
}
