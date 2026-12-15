// LifeConnect – Apple Kalender, nur lesen (PACKAGES.md 4.2, D012). Nichts wird kopiert oder gespeichert.

import EventKit
import Foundation

/// Ein Termin für die Anzeige.
public struct Termin: Sendable, Hashable, Identifiable {
    public var kennung: String
    public var titel: String
    public var beginn: Date
    public var ende: Date
    public var ganztaegig: Bool
    /// Kennung des Apple-Kalenders, aus dem der Termin kommt.
    public var kalender: String

    public var id: String { "\(kennung)|\(beginn.timeIntervalSince1970)" }

    public init(kennung: String, titel: String, beginn: Date, ende: Date, ganztaegig: Bool, kalender: String = "") {
        self.kennung = kennung
        self.titel = titel
        self.beginn = beginn
        self.ende = ende
        self.ganztaegig = ganztaegig
        self.kalender = kalender
    }
}

/// Ein Kalender in Apple Kalender, zum Ein- und Ausblenden.
public struct Kalenderquelle: Sendable, Hashable, Identifiable {
    public var id: String
    public var name: String
    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

@MainActor
public protocol Kalenderleser: AnyObject {
    var freigabe: Freigabe { get }
    func freigabeAnfragen() async -> Freigabe
    /// Termine, die den Zeitraum berühren, ganztägige zuerst, dann nach Beginn. Höchstens vier Jahre (Grenze von EventKit).
    func termine(von: Date, bis: Date, kalender: Calendar) -> [Termin]
    /// Alle Kalender nach Namen; leer ohne Freigabe.
    func quellen() -> [Kalenderquelle]
}

extension Kalenderleser {
    /// Termine des Tages von `tag`.
    public func termine(am tag: Date, kalender: Calendar) -> [Termin] {
        let beginn = kalender.startOfDay(for: tag)
        return termine(von: beginn, bis: kalender.date(byAdding: .day, value: 1, to: beginn) ?? beginn, kalender: kalender)
    }
}

extension Termin {
    public static func sortiert(_ termine: [Termin]) -> [Termin] {
        termine.sorted {
            $0.ganztaegig != $1.ganztaegig ? $0.ganztaegig : ($0.beginn, $0.titel) < ($1.beginn, $1.titel)
        }
    }
}

/// Liest Termine über EventKit.
@MainActor
public final class AppleKalender: Kalenderleser {
    private let speicher = EKEventStore()

    public init() {}

    public var freigabe: Freigabe {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: .nichtGefragt
        case .fullAccess: .erteilt
        default: .abgelehnt
        }
    }

    public func freigabeAnfragen() async -> Freigabe {
        guard freigabe == .nichtGefragt else { return freigabe }
        _ = try? await speicher.requestFullAccessToEvents()
        return freigabe
    }

    public func termine(von: Date, bis: Date, kalender: Calendar) -> [Termin] {
        guard freigabe == .erteilt, von < bis else { return [] }
        let abfrage = speicher.predicateForEvents(withStart: von, end: bis, calendars: nil)
        return Termin.sortiert(speicher.events(matching: abfrage).map {
            Termin(kennung: $0.calendarItemIdentifier, titel: $0.title ?? "Termin", beginn: $0.startDate, ende: $0.endDate,
                   ganztaegig: $0.isAllDay, kalender: $0.calendar?.calendarIdentifier ?? "")
        })
    }

    public func quellen() -> [Kalenderquelle] {
        guard freigabe == .erteilt else { return [] }
        return speicher.calendars(for: .event).map { Kalenderquelle(id: $0.calendarIdentifier, name: $0.title) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

/// Für Vorschauen und Oberflächen-Tests: erfundene Termine.
@MainActor
public final class BeispielKalender: Kalenderleser {
    public init() {}
    public var freigabe: Freigabe { .erteilt }
    public func freigabeAnfragen() async -> Freigabe { .erteilt }
    public func quellen() -> [Kalenderquelle] { [Kalenderquelle(id: "privat", name: "Privat"), Kalenderquelle(id: "verein", name: "Verein")] }

    /// Dieselben drei Termine heute und morgen.
    public func termine(von: Date, bis: Date, kalender: Calendar) -> [Termin] {
        let heute = kalender.startOfDay(for: Date())
        let alle = (0...1).compactMap { kalender.date(byAdding: .day, value: $0, to: heute) }.flatMap { beginn in
            func um(_ stunde: Int, _ minute: Int = 0) -> Date { beginn.addingTimeInterval(TimeInterval(stunde * 3600 + minute * 60)) }
            return [
                Termin(kennung: "b2", titel: "Zahnarzt", beginn: um(10, 30), ende: um(11, 15), ganztaegig: false, kalender: "privat"),
                Termin(kennung: "b3", titel: "Gartenclub", beginn: um(18), ende: um(20), ganztaegig: false, kalender: "verein"),
                Termin(kennung: "b1", titel: "Geburtstag Musterfrau", beginn: beginn, ende: um(24), ganztaegig: true, kalender: "privat"),
            ]
        }
        return Termin.sortiert(alle.filter { $0.beginn < bis && $0.ende > von })
    }
}
