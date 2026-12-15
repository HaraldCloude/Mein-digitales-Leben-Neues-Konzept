// Mein Garten – Bereiche und Sprungziele (Konzept Abschnitt 2).
// „Arbeiten“ und „Ernte“ kommen mit ihren Etappen (MG2, MG4) dazu.

import Foundation
import LifeConnect
import Observation
import SwiftUI

/// Die Bereiche von Mein Garten, in der Reihenfolge der Tab-Leiste.
enum Bereich: String, CaseIterable, Identifiable, Sendable {
    case beete, pflanzen, einstellungen

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .beete: "Beete"
        case .pflanzen: "Pflanzen"
        case .einstellungen: "Einstellungen"
        }
    }

    /// Tastenkürzel ⌘1, ⌘2 … in der Reihenfolge der Bereiche (NAVIGATION.md 1).
    var taste: KeyEquivalent { KeyEquivalent(Character(String((Bereich.allCases.firstIndex(of: self) ?? 0) + 1))) }

    var symbol: String {
        switch self {
        case .beete: "square.split.2x2"
        case .pflanzen: "leaf.fill"
        case .einstellungen: "gear"
        }
    }

    /// Bereich zu einer App-Adresse, z. B. `meingarten://pflanzen`.
    /// Unbekannte oder fremde Adressen öffnen den ersten Bereich, nie einen Fehler.
    static func aus(_ url: URL) -> Bereich {
        Sprungziel.aus(url, fuer: .meinGarten).flatMap { Bereich(rawValue: $0.bereich) } ?? .beete
    }
}

@MainActor
@Observable
final class Navigation {
    var bereich: Bereich = .beete

    func oeffne(_ url: URL) {
        bereich = Bereich.aus(url)
    }
}

/// Eine Seite innerhalb eines Bereichs. Gemerkt wird nur die Kennung: Ist der Eintrag gelöscht oder durch eine
/// Sicherung ersetzt, zeigt die Seite einen Hinweis statt alter Daten.
enum Ziel: Hashable {
    case beet(UUID)
    case pflanze(UUID)
}

extension View {
    func gartenZiele() -> some View {
        navigationDestination(for: Ziel.self) { ziel in
            switch ziel {
            case .beet(let kennung): BeetSeite(kennung: kennung)
            case .pflanze(let kennung): PflanzeSeite(kennung: kennung)
            }
        }
    }
}
