// LifeNotify – „je Warnung nur eine Mitteilung“, Ein/Aus-Schalter und Sicherungs-Erinnerung (PACKAGES.md 6), Phase P11.
// Alles wird in den Einstellungen der App auf dem Gerät gespeichert (UserDefaults), nichts verlässt das Gerät.

import Foundation
import LifeTime

/// Mitteilungs-Einstellungen einer App.
public struct MitteilungsEinstellungen: @unchecked Sendable {
    let speicher: UserDefaults

    public init(speicher: UserDefaults = .standard) { self.speicher = speicher }

    /// Mitteilungen dieser App ein/aus. Standard: ein.
    public var eingeschaltet: Bool {
        get { speicher.object(forKey: "LifeNotify.eingeschaltet") as? Bool ?? true }
        nonmutating set { speicher.set(newValue, forKey: "LifeNotify.eingeschaltet") }
    }

    // MARK: - Nur einmal melden

    /// Liefert die Kennungen, die noch nie gemeldet wurden, und merkt sie sich.
    /// Es werden höchstens die letzten 200 Kennungen behalten.
    public func neu(_ kennungen: [String]) -> [String] {
        var bekannt = speicher.stringArray(forKey: "LifeNotify.gemeldet") ?? []
        let neu = kennungen.filter { !bekannt.contains($0) }
        bekannt.append(contentsOf: neu)
        speicher.set(Array(bekannt.suffix(200)), forKey: "LifeNotify.gemeldet")
        return neu
    }

    // MARK: - Sicherungs-Erinnerung

    /// Erster Start der App; Ausgangspunkt, solange es noch keine Sicherung gibt.
    public func ersterStart(jetzt: Date = Date()) -> Date {
        if let datum = speicher.object(forKey: "LifeNotify.ersterStart") as? Date { return datum }
        speicher.set(jetzt, forKey: "LifeNotify.ersterStart")
        return jetzt
    }

    /// Wählbare Abstände der Sicherungs-Erinnerung in Tagen (Etappe GD1).
    public static let sicherungsAbstaende = [7, 30]

    /// Nach so vielen Tagen erinnert die App an eine Sicherung. Standard: 30 (D027).
    public var sicherungsTage: Int {
        get {
            let wert = speicher.integer(forKey: "LifeNotify.sicherungsTage")
            return Self.sicherungsAbstaende.contains(wert) ? wert : 30
        }
        nonmutating set { speicher.set(newValue, forKey: "LifeNotify.sicherungsTage") }
    }

    /// Erinnerung, wenn die letzte Sicherung (oder ohne Sicherung der erste Start) länger her ist als eingestellt (D027).
    /// Danach frühestens wieder nach derselben Zeit.
    public func sicherungsErinnerung(appName: String, letzteSicherung: Date?, sprungziel: URL?,
                                     jetzt: Date = Date(), zeit: Zeitangaben = Zeitangaben()) -> LokaleMitteilung? {
        let tage = sicherungsTage
        let seit = letzteSicherung ?? ersterStart(jetzt: jetzt)
        guard zeit.aelterAls(tagen: tage, seit, jetzt: jetzt) else { return nil }
        if let zuletzt = speicher.object(forKey: "LifeNotify.erinnert") as? Date, !zeit.aelterAls(tagen: tage, zuletzt, jetzt: jetzt) {
            return nil
        }
        speicher.set(jetzt, forKey: "LifeNotify.erinnert")
        return LokaleMitteilung(
            kennung: "sicherung-\(appName)", appName: appName, titel: "Zeit für eine Sicherung",
            text: letzteSicherung == nil
                ? "Du hast \(appName) noch nie gesichert."
                : "Deine letzte Sicherung ist älter als \(tage) Tage.",
            sprungziel: sprungziel)
    }
}
