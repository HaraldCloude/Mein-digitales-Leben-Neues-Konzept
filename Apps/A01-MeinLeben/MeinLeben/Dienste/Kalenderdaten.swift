// Mein Leben – führt alles zusammen, was der Kalender zeigt (Etappe ML3): eigene Termine, Apple Kalender, Aufgaben,
// Feiertage und Schulferien. Nichts davon wird kopiert oder gespeichert.

import Foundation
import LifeConnect
import LifeTime

struct Kalendereintrag: Identifiable, Equatable {
    enum Art: Equatable {
        /// Eigener Termin mit dem Anfang dieses Vorkommens.
        case eigen(UUID, vorkommen: Date)
        case apple
        case aufgabe(UUID)
        case appAufgabe(FaelligeAufgabe)
        case feiertag
        case ferien(Bundesland)
    }

    var id: String
    var art: Art
    var titel: String
    var ort = ""
    /// Ganztägig: Beginn des ersten Tages bis Beginn des Tages nach dem letzten.
    var beginn: Date
    var ende: Date
    var ganztaegig: Bool

    /// Termine sind eigene und die aus Apple Kalender; der Rest sind Hinweise zum Tag.
    var istTermin: Bool {
        switch art {
        case .eigen, .apple: true
        default: false
        }
    }

    var istFerien: Bool { if case .ferien = art { true } else { false } }

    func beruehrt(von: Date, bis: Date) -> Bool { beginn < bis && (ende > von || beginn == ende && beginn >= von) }

    /// Feiertage, ganztägige Termine, Aufgaben, dann nach Uhrzeit.
    fileprivate var rang: Int {
        switch art {
        case .feiertag: 0
        case .ferien: 1
        case .eigen, .apple: ganztaegig ? 2 : 4
        case .aufgabe, .appAufgabe: 3
        }
    }

    static func reihenfolge(_ a: Self, _ b: Self) -> Bool {
        a.rang != b.rang ? a.rang < b.rang : (a.beginn, a.titel) < (b.beginn, b.titel)
    }
}

struct Kalenderdaten {
    var eigene: [Kalendertermin] = []
    var apple: [Termin] = []
    var aufgaben: [Aufgabe] = []
    var appAufgaben: [FaelligeAufgabe] = []
    var feiertage = true
    var ferien: [Schulferien] = []
    var zeit = Zeitangaben()

    /// Alles, was den Zeitraum berührt, nach Tag und Reihenfolge.
    func eintraege(von: Date, bis: Date) -> [Kalendereintrag] {
        let kalender = zeit.kalender
        func danach(_ tag: Date) -> Date { kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: tag)) ?? tag }
        func ganzerTag(_ id: String, _ art: Kalendereintrag.Art, _ titel: String, _ erster: Date, _ letzter: Date? = nil) -> Kalendereintrag {
            Kalendereintrag(id: id, art: art, titel: titel, beginn: kalender.startOfDay(for: erster), ende: danach(letzter ?? erster), ganztaegig: true)
        }
        var liste: [Kalendereintrag] = []
        for termin in eigene {
            for anfang in termin.vorkommen(von: von, bis: bis, zeit: zeit) {
                let ende = termin.ende(fuer: anfang, kalender: kalender), id = "e-\(termin.kennung)-\(anfang.timeIntervalSince1970)"
                let art = Kalendereintrag.Art.eigen(termin.kennung, vorkommen: anfang)
                var eintrag = termin.ganztaegig ? ganzerTag(id, art, termin.titel, anfang, ende)
                    : Kalendereintrag(id: id, art: art, titel: termin.titel, beginn: anfang, ende: ende, ganztaegig: false)
                eintrag.ort = termin.ort
                liste.append(eintrag)
            }
        }
        let freieTage = feiertage ? (kalender.component(.year, from: von)...kalender.component(.year, from: bis)).flatMap(zeit.feiertage(jahr:)) : []
        liste += freieTage.map { ganzerTag("f-\($0.datum.timeIntervalSince1970)", .feiertag, $0.name, $0.datum) }
        liste += apple.filter { termin in
            // Ein abonnierter Feiertagskalender soll denselben Feiertag nicht doppelt zeigen.
            !(termin.ganztaegig && freieTage.contains { kalender.isDate($0.datum, inSameDayAs: termin.beginn) && Self.gleicherFeiertag($0.name, termin.titel) })
        }.map { termin in
            Kalendereintrag(id: "k-\(termin.id)", art: .apple, titel: termin.titel, beginn: termin.beginn, ende: termin.ende, ganztaegig: termin.ganztaegig)
        }
        for aufgabe in aufgaben where aufgabe.erledigtAm == nil {
            if let tag = aufgabe.faelligAm { liste.append(ganzerTag("a-\(aufgabe.kennung)", .aufgabe(aufgabe.kennung), aufgabe.titel, tag)) }
        }
        liste += appAufgaben.map { ganzerTag("m-\($0.id)", .appAufgabe($0), $0.aufgabe.titel, $0.aufgabe.faelligAm) }
        for spanne in ferien {
            guard let erster = tag(spanne.erster), let letzter = tag(spanne.letzter) else { continue }
            liste.append(ganzerTag("s-\(spanne.land.rawValue)-\(spanne.erster)-\(spanne.letzter)", .ferien(spanne.land), "\(spanne.name) \(spanne.land.name)", erster, letzter))
        }
        return liste.filter { $0.beruehrt(von: von, bis: bis) }.sorted(by: Kalendereintrag.reihenfolge)
    }

    /// Einträge je Tag (Schlüssel: Tagesbeginn). Mehrtägige stehen an jedem ihrer Tage.
    func jeTag(_ tage: [Date]) -> [Date: [Kalendereintrag]] {
        guard let erster = tage.min(), let letzter = tage.max(), let ende = zeit.kalender.date(byAdding: .day, value: 1, to: letzter) else { return [:] }
        let alle = eintraege(von: erster, bis: ende)
        return Dictionary(uniqueKeysWithValues: tage.map { tag in
            let danach = zeit.kalender.date(byAdding: .day, value: 1, to: tag) ?? tag
            return (tag, alle.filter { $0.beruehrt(von: tag, bis: danach) })
        })
    }

    private func tag(_ text: String) -> Date? {
        let t = text.split(separator: "-").compactMap { Int($0) }
        return t.count == 3 ? zeit.kalender.date(from: DateComponents(year: t[0], month: t[1], day: t[2], hour: 12)) : nil
    }

    /// Apple schreibt z. B. „1. Weihnachtstag“ und „Neujahrstag“.
    static func gleicherFeiertag(_ a: String, _ b: String) -> Bool {
        func kern(_ name: String) -> String {
            name.lowercased().replacingOccurrences(of: "feiertag", with: "tag").replacingOccurrences(of: "erster", with: "1.")
                .replacingOccurrences(of: "zweiter", with: "2.").filter { $0.isLetter || $0.isNumber }
        }
        let x = kern(a), y = kern(b)
        return x == y || x.hasPrefix(y) || y.hasPrefix(x)
    }
}

/// Tage, Wochen und Monate für die Ansichten. Die Woche beginnt am Montag.
enum Kalenderraster {
    static func wochenbeginn(_ datum: Date, _ kalender: Calendar) -> Date {
        let tag = kalender.startOfDay(for: datum)
        return kalender.date(byAdding: .day, value: -((kalender.component(.weekday, from: tag) + 5) % 7), to: tag) ?? tag
    }

    static func tage(ab start: Date, anzahl: Int, _ kalender: Calendar) -> [Date] {
        (0..<anzahl).compactMap { kalender.date(byAdding: .day, value: $0, to: start) }
    }

    /// Alle Wochen, die der Monat berührt, je sieben Tage.
    static func wochen(monat datum: Date, _ kalender: Calendar) -> [[Date]] {
        guard let monat = kalender.dateInterval(of: .month, for: datum) else { return [] }
        var wochen: [[Date]] = [], start = wochenbeginn(monat.start, kalender)
        while start < monat.end {
            wochen.append(tage(ab: start, anzahl: 7, kalender))
            start = kalender.date(byAdding: .day, value: 7, to: start) ?? monat.end
        }
        return wochen
    }

    struct Platz: Equatable {
        var spalte: Int
        var spalten: Int
    }

    /// Verteilt sich überschneidende Termine auf Spalten nebeneinander. `termine` sind nach Beginn sortiert.
    static func spalten(_ termine: [(beginn: Date, ende: Date)]) -> [Platz] {
        var plaetze: [Platz] = [], enden: [Date] = [], gruppe = 0..<0
        func abschliessen() { for i in gruppe { plaetze[i].spalten = enden.count } }
        for (i, termin) in termine.enumerated() {
            if enden.allSatisfy({ $0 <= termin.beginn }) {
                abschliessen()
                (enden, gruppe) = ([], i..<i)
            }
            let spalte = enden.firstIndex { $0 <= termin.beginn } ?? enden.count
            if spalte == enden.count { enden.append(termin.ende) } else { enden[spalte] = termin.ende }
            plaetze.append(Platz(spalte: spalte, spalten: 1))
            gruppe = gruppe.lowerBound..<(i + 1)
        }
        abschliessen()
        return plaetze
    }
}
