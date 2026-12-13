// Mein Leben – Bereiche und Sprungziele (NAVIGATION.md 2.1, ARCHITECTURE.md 4).

import Foundation
import LifeConnect
import Observation

/// Die Bereiche von Mein Leben, in der Reihenfolge der Tab-Leiste.
enum Bereich: String, CaseIterable, Identifiable, Sendable {
    case heute, apps, einstellungen

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .heute: "Heute"
        case .apps: "Apps"
        case .einstellungen: "Einstellungen"
        }
    }

    var symbol: String {
        switch self {
        case .heute: "sun.horizon.fill"
        case .apps: "square.grid.2x2"
        case .einstellungen: "gear"
        }
    }

    /// Bereich zu einer App-Adresse, z. B. `meinleben://apps`.
    /// Unbekannte oder fremde Adressen öffnen den ersten Bereich, nie einen Fehler.
    static func aus(_ url: URL) -> Bereich {
        Sprungziel.aus(url, fuer: .meinLeben).flatMap { Bereich(rawValue: $0.bereich) } ?? .heute
    }
}

@MainActor
@Observable
final class Navigation {
    var bereich: Bereich = .heute

    func oeffne(_ url: URL) {
        bereich = Bereich.aus(url)
    }
}
