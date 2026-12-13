// Mein Wetter – Bereiche und Sprungziele (NAVIGATION.md 3.1, ARCHITECTURE.md 4).

import Foundation
import Observation

/// Die Bereiche von Mein Wetter, in der Reihenfolge der Tab-Leiste.
enum Bereich: String, CaseIterable, Identifiable, Sendable {
    case wetter, orte, warnungen, einstellungen

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .wetter: "Wetter"
        case .orte: "Orte"
        case .warnungen: "Warnungen"
        case .einstellungen: "Einstellungen"
        }
    }

    var symbol: String {
        switch self {
        case .wetter: "cloud.sun.fill"
        case .orte: "mappin.and.ellipse"
        case .warnungen: "exclamationmark.triangle.fill"
        case .einstellungen: "gear"
        }
    }

    /// Bereich zu einer App-Adresse, z. B. `meinwetter://warnungen`.
    /// Unbekannte oder fremde Adressen öffnen den ersten Bereich, nie einen Fehler.
    static func aus(_ url: URL) -> Bereich {
        guard url.scheme?.lowercased() == "meinwetter",
              let name = url.host()?.lowercased(),
              let bereich = Bereich(rawValue: name)
        else { return .wetter }
        return bereich
    }
}

/// Merkt sich den gewählten Bereich.
@MainActor
@Observable
final class Navigation {
    var bereich: Bereich = .wetter

    func oeffne(_ url: URL) {
        bereich = Bereich.aus(url)
    }
}
