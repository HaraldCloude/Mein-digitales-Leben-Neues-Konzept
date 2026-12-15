// Mein Leben – Bereiche und Sprungziele (NAVIGATION.md 2.1, ARCHITECTURE.md 4).

import Foundation
import LifeConnect
import Observation
import SwiftUI

/// Die Bereiche von Mein Leben, in der Reihenfolge der Tab-Leiste.
enum Bereich: String, CaseIterable, Identifiable, Sendable {
    case heute, planen, apps, einstellungen

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .heute: "Heute"
        case .planen: "Planen"
        case .apps: "Apps"
        case .einstellungen: "Einstellungen"
        }
    }

    /// Tastenkürzel ⌘1, ⌘2 … in der Reihenfolge der Bereiche (NAVIGATION.md 1).
    var taste: KeyEquivalent { KeyEquivalent(Character(String((Bereich.allCases.firstIndex(of: self) ?? 0) + 1))) }

    var symbol: String {
        switch self {
        case .heute: "sun.horizon.fill"
        case .planen: "checklist"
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
    /// Aufgaben oder Kalender im Bereich „Planen“.
    var planteil = Planteil.aufgaben
    /// Wird beim Öffnen der App und um Mitternacht erneuert, damit „Heute“ stimmt.
    var jetzt = Date()
    /// Wird bei „Aktualisieren“ (⌘R) hochgezählt; Ansichten laden dann neu.
    var aktualisierung = 0

    func oeffne(_ url: URL) {
        bereich = Bereich.aus(url)
    }
}
