// Mein Wetter – Werte eines Tages, aus den Stundenwerten berechnet (ARCHITECTURE.md 5.2).

import Foundation
import LifeConnect

struct Wettertag: Hashable, Sendable, Identifiable {
    /// Beginn des Tages (0 Uhr).
    var datum: Date
    var hoechstwert: Double?
    var tiefstwert: Double?
    var symbol: Wettersymbol
    /// Höchste Regenwahrscheinlichkeit des Tages in Prozent.
    var regenwahrscheinlichkeit: Int?

    var id: Date { datum }
}
