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

    public init(kennung: String, appName: String, titel: String, text: String, sprungziel: URL? = nil) {
        self.kennung = kennung
        self.appName = appName
        self.titel = titel
        self.text = text
        self.sprungziel = sprungziel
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
}

/// Mitteilungen über Apples Mitteilungszentrale.
public final class AppleMitteilungen: NSObject, Mitteilungsdienst, UNUserNotificationCenterDelegate, @unchecked Sendable {
    private let zentrale = UNUserNotificationCenter.current()
    private let beimAntippen: @MainActor @Sendable (URL) -> Void

    /// - Parameter beimAntippen: öffnet das Sprungziel in der App.
    public init(beimAntippen: @escaping @MainActor @Sendable (URL) -> Void) {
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
        let inhalt = UNMutableNotificationContent()
        inhalt.title = mitteilung.titel
        inhalt.subtitle = mitteilung.appName
        inhalt.body = mitteilung.text
        inhalt.sound = .default
        if let ziel = mitteilung.sprungziel { inhalt.userInfo = ["sprungziel": ziel.absoluteString] }
        try? await zentrale.add(UNNotificationRequest(identifier: mitteilung.kennung, content: inhalt, trigger: nil))
    }

    // Auch zeigen, wenn die App gerade offen ist.
    public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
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
    private var stand: MitteilungsErlaubnis

    public init(erlaubnis: MitteilungsErlaubnis = .erteilt) { stand = erlaubnis }

    public func erlaubnis() async -> MitteilungsErlaubnis { stand }
    public func erlaubnisAnfragen() async -> MitteilungsErlaubnis { stand }
    public func senden(_ mitteilung: LokaleMitteilung) async {
        if stand == .erteilt { gesendet.append(mitteilung) }
    }
}
