// LifeConnect – Schnittstelle „Wetteranbieter“ (ARCHITECTURE.md 5.2).
// Mein Wetter spricht nur mit dieser Schnittstelle. Bright Sky ist die einzige Umsetzung.

import Foundation

/// Liefert Wetter für eine Koordinate.
public protocol Wetteranbieter: Sendable {
    /// Lädt das aktuelle Wetter und die stündliche Vorhersage.
    /// - Parameters:
    ///   - koordinate: Lage des Ortes.
    ///   - ab: Beginn des ersten Tages (in der Regel heute 0 Uhr).
    ///   - tage: Anzahl der Tage, für die Stundenwerte geladen werden.
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage
}
