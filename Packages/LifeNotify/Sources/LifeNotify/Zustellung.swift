// LifeNotify – Ruhezeit und verdeckter Inhalt (Dienst D05, Etappe GD1).
// In der Ruhezeit kommt jede Mitteilung leise: ohne Ton und ohne Aufleuchten. Sie liegt in der Mitteilungszentrale,
// nichts geht verloren.

import Foundation

/// Wie eine App ihre Mitteilungen zustellt.
public struct Zustellung: Codable, Sendable, Equatable {
    public var ruhezeitAn = true
    /// Minuten seit Mitternacht.
    public var ruheVon = 22 * 60
    public var ruheBis = 7 * 60
    /// Wichtige Mitteilungen (z. B. amtliche Unwetterwarnungen) auch in der Ruhezeit mit Ton.
    public var wichtigesImmer = false
    /// Nur der App-Name erscheint, nicht Titel und Text.
    public var inhaltVerbergen = false

    public init() {}

    /// Gilt die Ruhezeit zu dieser Uhrzeit? Beginn gehört dazu, Ende nicht. Gleiche Zeiten: keine Ruhezeit.
    public func istRuhe(minuten: Int) -> Bool {
        guard ruhezeitAn, ruheVon != ruheBis else { return false }
        return ruheVon < ruheBis
            ? (ruheVon..<ruheBis).contains(minuten)
            : minuten >= ruheVon || minuten < ruheBis
    }

    /// Wendet Ruhezeit und Verbergen auf eine Mitteilung an, die zu dieser Uhrzeit (Ortszeit) erscheint.
    public func anwenden(auf mitteilung: LokaleMitteilung, zeit: DateComponents) -> LokaleMitteilung {
        var neu = mitteilung
        if istRuhe(minuten: (zeit.hour ?? 0) * 60 + (zeit.minute ?? 0)), !(mitteilung.wichtig && wichtigesImmer) {
            neu.leise = true
        }
        if inhaltVerbergen {
            neu.titel = "Neue Mitteilung"
            neu.text = "Öffne die App, um sie zu lesen."
        }
        return neu
    }
}

extension MitteilungsEinstellungen {
    public static let zustellungSchluessel = "LifeNotify.zustellung"

    public var zustellung: Zustellung {
        get {
            speicher.data(forKey: Self.zustellungSchluessel)
                .flatMap { try? JSONDecoder().decode(Zustellung.self, from: $0) } ?? Zustellung()
        }
        nonmutating set { speicher.set(try? JSONEncoder().encode(newValue), forKey: Self.zustellungSchluessel) }
    }
}
