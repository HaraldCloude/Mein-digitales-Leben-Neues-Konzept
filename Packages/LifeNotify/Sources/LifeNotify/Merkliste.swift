// LifeNotify – „je Warnung nur eine Mitteilung“, Ein/Aus-Schalter und Sicherungs-Erinnerung (PACKAGES.md 6), Phase P11.
// Alles wird in den Einstellungen der App auf dem Gerät gespeichert (UserDefaults), nichts verlässt das Gerät.

import Foundation
import LifeTime

/// Mitteilungs-Einstellungen einer App.
public struct MitteilungsEinstellungen: @unchecked Sendable {
    private let speicher: UserDefaults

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

    /// Erinnerung, wenn die letzte Sicherung (oder ohne Sicherung der erste Start) mehr als 30 Tage her ist (D027).
    /// Danach frühestens wieder nach 30 Tagen.
    public func sicherungsErinnerung(appName: String, letzteSicherung: Date?, sprungziel: URL?,
                                     jetzt: Date = Date(), zeit: Zeitangaben = Zeitangaben()) -> LokaleMitteilung? {
        let seit = letzteSicherung ?? ersterStart(jetzt: jetzt)
        guard zeit.aelterAls(tagen: 30, seit, jetzt: jetzt) else { return nil }
        if let zuletzt = speicher.object(forKey: "LifeNotify.erinnert") as? Date, !zeit.aelterAls(tagen: 30, zuletzt, jetzt: jetzt) {
            return nil
        }
        speicher.set(jetzt, forKey: "LifeNotify.erinnert")
        return LokaleMitteilung(
            kennung: "sicherung-\(appName)", appName: appName, titel: "Zeit für eine Sicherung",
            text: letzteSicherung == nil
                ? "Du hast \(appName) noch nie gesichert."
                : "Deine letzte Sicherung ist älter als 30 Tage.",
            sprungziel: sprungziel)
    }
}
