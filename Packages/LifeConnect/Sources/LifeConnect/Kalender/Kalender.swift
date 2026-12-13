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

    public var id: String { "\(kennung)|\(beginn.timeIntervalSince1970)" }

    public init(kennung: String, titel: String, beginn: Date, ende: Date, ganztaegig: Bool) {
        self.kennung = kennung
        self.titel = titel
        self.beginn = beginn
        self.ende = ende
        self.ganztaegig = ganztaegig
    }
}

@MainActor
public protocol Kalenderleser: AnyObject {
    var freigabe: Freigabe { get }
    func freigabeAnfragen() async -> Freigabe
    /// Termine des Tages von `tag`, ganztägige zuerst, dann nach Beginn.
    func termine(am tag: Date, kalender: Calendar) -> [Termin]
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

    public func termine(am tag: Date, kalender: Calendar) -> [Termin] {
        guard freigabe == .erteilt,
              let ende = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: tag))
        else { return [] }
        let abfrage = speicher.predicateForEvents(withStart: kalender.startOfDay(for: tag), end: ende, calendars: nil)
        let termine = speicher.events(matching: abfrage).map {
            Termin(kennung: $0.calendarItemIdentifier, titel: $0.title ?? "Termin",
                   beginn: $0.startDate, ende: $0.endDate, ganztaegig: $0.isAllDay)
        }
        return Termin.sortiert(termine)
    }
}

/// Für Vorschauen und Oberflächen-Tests: erfundene Termine.
@MainActor
public final class BeispielKalender: Kalenderleser {
    public init() {}
    public var freigabe: Freigabe { .erteilt }
    public func freigabeAnfragen() async -> Freigabe { .erteilt }
    public func termine(am tag: Date, kalender: Calendar) -> [Termin] {
        let beginn = kalender.startOfDay(for: tag)
        func um(_ stunde: Int, _ minute: Int = 0) -> Date {
            beginn.addingTimeInterval(TimeInterval(stunde * 3600 + minute * 60))
        }
        return Termin.sortiert([
            Termin(kennung: "b2", titel: "Zahnarzt", beginn: um(10, 30), ende: um(11, 15), ganztaegig: false),
            Termin(kennung: "b3", titel: "Gartenclub", beginn: um(18), ende: um(20), ganztaegig: false),
            Termin(kennung: "b1", titel: "Geburtstag Musterfrau", beginn: beginn, ende: um(24), ganztaegig: true),
        ])
    }
}
