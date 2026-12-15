// LifeNotify – Mitteilungen auf dem Gerät (PACKAGES.md 6, D033), Phase P11.
// Nur lokale Mitteilungen, keine Push-Mitteilungen über einen Server.

import Foundation
@preconcurrency import UserNotifications

/// Eine Mitteilung mit einheitlichem Aufbau (App-Name, Titel, Text) und Sprungziel.
public struct LokaleMitteilung: Sendable, Equatable {
    /// Eindeutig; eine zweite Mitteilung mit derselben Kennung ersetzt die erste.
    public var kennung: String
    public var appName: String
    public var titel: String
    public var text: String
    /// App-Adresse, die beim Antippen geöffnet wird, z. B. `meinwetter://warnungen`.
    public var sprungziel: URL?
    /// Darf auf Wunsch auch in der Ruhezeit mit Ton kommen, z. B. eine amtliche Unwetterwarnung.
    public var wichtig: Bool
    /// Ohne Ton und ohne Aufleuchten; setzt die Ruhezeit (siehe `Zustellung`).
    public var leise = false

    public init(kennung: String, appName: String, titel: String, text: String, sprungziel: URL? = nil, wichtig: Bool = false) {
        self.kennung = kennung
        self.appName = appName
        self.titel = titel
        self.text = text
        self.sprungziel = sprungziel
        self.wichtig = wichtig
    }
}

/// Eine Mitteilung, die das Gerät zu einem späteren Zeitpunkt zeigt, auch wenn die App geschlossen ist.
public struct GeplanteMitteilung: Sendable, Equatable {
    public var mitteilung: LokaleMitteilung
    /// Jahr, Monat, Tag, Stunde und Minute in der Zeitzone des Geräts.
    public var zeitpunkt: DateComponents

    public init(mitteilung: LokaleMitteilung, zeitpunkt: DateComponents) {
        self.mitteilung = mitteilung
        self.zeitpunkt = zeitpunkt
    }
}

/// Erlaubnis des Systems für Mitteilungen.
public enum MitteilungsErlaubnis: Sendable, Equatable {
    case nichtGefragt, erteilt, abgelehnt

    public var text: String {
        switch self {
        case .nichtGefragt: "noch nicht gefragt"
        case .erteilt: "erteilt"
        case .abgelehnt: "im System ausgeschaltet"
        }
    }
}

public protocol Mitteilungsdienst: Sendable {
    func erlaubnis() async -> MitteilungsErlaubnis
    /// Fragt beim ersten Gebrauch nach; danach liefert es nur den Stand.
    func erlaubnisAnfragen() async -> MitteilungsErlaubnis
    /// Zeigt die Mitteilung sofort.
    func senden(_ mitteilung: LokaleMitteilung) async
    /// Ersetzt alle bisher geplanten Mitteilungen der Gruppe; eine leere Liste löscht sie.
    /// Apple behält je App höchstens 64 geplante Mitteilungen.
    func planen(_ geplant: [GeplanteMitteilung], gruppe: String) async
}

/// Mitteilungen über Apples Mitteilungszentrale.
public final class AppleMitteilungen: NSObject, Mitteilungsdienst, UNUserNotificationCenterDelegate, @unchecked Sendable {
    private let zentrale = UNUserNotificationCenter.current()
    private let einstellungen: MitteilungsEinstellungen
    private let beimAntippen: @MainActor @Sendable (URL) -> Void

    /// - Parameters:
    ///   - einstellungen: Ruhezeit und Verbergen des Inhalts.
    ///   - beimAntippen: öffnet das Sprungziel in der App.
    public init(einstellungen: MitteilungsEinstellungen = MitteilungsEinstellungen(),
                beimAntippen: @escaping @MainActor @Sendable (URL) -> Void) {
        self.einstellungen = einstellungen
        self.beimAntippen = beimAntippen
        super.init()
        zentrale.delegate = self
    }

    public func erlaubnis() async -> MitteilungsErlaubnis {
        switch await zentrale.notificationSettings().authorizationStatus {
        case .notDetermined: .nichtGefragt
        case .authorized, .provisional, .ephemeral: .erteilt
        default: .abgelehnt
        }
    }

    public func erlaubnisAnfragen() async -> MitteilungsErlaubnis {
        guard await erlaubnis() == .nichtGefragt else { return await erlaubnis() }
        _ = try? await zentrale.requestAuthorization(options: [.alert, .sound, .badge])
        return await erlaubnis()
    }

    public func senden(_ mitteilung: LokaleMitteilung) async {
        guard await erlaubnis() == .erteilt else { return }
        let fertig = einstellungen.zustellung.anwenden(
            auf: mitteilung, zeit: Calendar.current.dateComponents([.hour, .minute], from: Date()))
        try? await zentrale.add(UNNotificationRequest(identifier: mitteilung.kennung, content: inhalt(fertig), trigger: nil))
    }

    public func planen(_ geplant: [GeplanteMitteilung], gruppe: String) async {
        let erlaubt = await erlaubnis() == .erteilt
        let alte = await zentrale.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("\(gruppe)/") }
        // Ab hier ohne Unterbrechung, damit sich zwei Planungen nicht mischen.
        guard !Task.isCancelled else { return }
        zentrale.removePendingNotificationRequests(withIdentifiers: alte)
        guard erlaubt else { return }
        let zustellung = einstellungen.zustellung
        for eintrag in geplant {
            let fertig = zustellung.anwenden(auf: eintrag.mitteilung, zeit: eintrag.zeitpunkt)
            zentrale.add(UNNotificationRequest(
                identifier: "\(gruppe)/\(eintrag.mitteilung.kennung)", content: inhalt(fertig),
                trigger: UNCalendarNotificationTrigger(dateMatching: eintrag.zeitpunkt, repeats: false)), withCompletionHandler: nil)
        }
    }

    private func inhalt(_ mitteilung: LokaleMitteilung) -> UNNotificationContent {
        let inhalt = UNMutableNotificationContent()
        inhalt.title = mitteilung.titel
        inhalt.subtitle = mitteilung.appName
        inhalt.body = mitteilung.text
        if mitteilung.leise {
            inhalt.interruptionLevel = .passive
        } else {
            inhalt.sound = .default
        }
        if let ziel = mitteilung.sprungziel { inhalt.userInfo = ["sprungziel": ziel.absoluteString] }
        return inhalt
    }

    // Auch zeigen, wenn die App gerade offen ist.
    public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        notification.request.content.interruptionLevel == .passive ? [.list] : [.banner, .list, .sound]
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let text = response.notification.request.content.userInfo["sprungziel"] as? String,
              let url = URL(string: text) else { return }
        await beimAntippen(url)
    }
}

/// Für Vorschauen und Tests: merkt sich, was gesendet wurde.
public actor TestMitteilungen: Mitteilungsdienst {
    public private(set) var gesendet: [LokaleMitteilung] = []
    public private(set) var geplant: [String: [GeplanteMitteilung]] = [:]
    private var stand: MitteilungsErlaubnis

    public init(erlaubnis: MitteilungsErlaubnis = .erteilt) { stand = erlaubnis }

    public func erlaubnis() async -> MitteilungsErlaubnis { stand }
    public func erlaubnisAnfragen() async -> MitteilungsErlaubnis { stand }
    public func senden(_ mitteilung: LokaleMitteilung) async {
        if stand == .erteilt { gesendet.append(mitteilung) }
    }
    public func planen(_ geplant: [GeplanteMitteilung], gruppe: String) async {
        self.geplant[gruppe] = stand == .erteilt ? geplant : []
    }
}
