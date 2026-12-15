// LifeTime – gesetzliche Feiertage in Thüringen, auf dem Gerät berechnet (Mein Leben, Etappe ML3, D114).
// Grundlage: Thüringer Feiertagsgesetz; enthält die neun bundesweit gleichen Feiertage.

import Foundation

public struct Feiertag: Sendable, Hashable {
    public var name: String
    /// 12 Uhr des Tages, wie `Zeitangaben.tagesmitte`.
    public var datum: Date
}

extension Zeitangaben {
    public func feiertage(jahr: Int) -> [Feiertag] {
        func tag(_ monat: Int, _ tag: Int) -> Date {
            kalender.date(from: DateComponents(year: jahr, month: monat, day: tag, hour: 12)) ?? .distantPast
        }
        let ostern = Self.ostersonntag(jahr: jahr)
        func nachOstern(_ tage: Int) -> Date { kalender.date(byAdding: .day, value: tage, to: tag(ostern.monat, ostern.tag)) ?? .distantPast }
        var liste = [
            Feiertag(name: "Neujahr", datum: tag(1, 1)),
            Feiertag(name: "Karfreitag", datum: nachOstern(-2)),
            Feiertag(name: "Ostermontag", datum: nachOstern(1)),
            Feiertag(name: "Tag der Arbeit", datum: tag(5, 1)),
            Feiertag(name: "Christi Himmelfahrt", datum: nachOstern(39)),
            Feiertag(name: "Pfingstmontag", datum: nachOstern(50)),
            Feiertag(name: "Tag der Deutschen Einheit", datum: tag(10, 3)),
            Feiertag(name: "Reformationstag", datum: tag(10, 31)),
            Feiertag(name: "1. Weihnachtsfeiertag", datum: tag(12, 25)),
            Feiertag(name: "2. Weihnachtsfeiertag", datum: tag(12, 26)),
        ]
        if jahr >= 2019 { liste.append(Feiertag(name: "Weltkindertag", datum: tag(9, 20))) }
        return liste.sorted { $0.datum < $1.datum }
    }

    /// Gregorianische Osterformel (Meeus/Jones/Butcher).
    static func ostersonntag(jahr: Int) -> (monat: Int, tag: Int) {
        let a = jahr % 19, b = jahr / 100, c = jahr % 100
        let h = (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
        let l = (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let summe = h + l - 7 * m + 114
        return (summe / 31, summe % 31 + 1)
    }
}
