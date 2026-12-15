// Mein Wetter – Rolle eines Ortes (Mein Wetter 2.0, Etappe W1, Konzept Bereich 1).
// Die Rolle zeigt ein Symbol; ab Etappe W3 steuert sie zusätzliche Kacheln (z. B. Gartenwetter beim Garten).

import Foundation

enum OrtRolle: String, CaseIterable, Identifiable, Sendable {
    case zuhause
    case garten
    case ferienhaus
    case arbeit
    case sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .zuhause: "Zuhause"
        case .garten: "Garten"
        case .ferienhaus: "Ferienhaus"
        case .arbeit: "Arbeit"
        case .sonstiges: "Sonstiges"
        }
    }

    var symbol: String {
        switch self {
        case .zuhause: "house"
        case .garten: "leaf"
        case .ferienhaus: "beach.umbrella"
        case .arbeit: "briefcase"
        case .sonstiges: "mappin"
        }
    }

    /// Gefülltes Symbol für den Kopf der Wetterseite.
    var symbolGefuellt: String {
        switch self {
        case .sonstiges: "mappin.circle.fill"
        default: symbol + ".fill"
        }
    }
}

extension Ort {
    /// Rolle als Auswahl; `nil` = keine Rolle gewählt.
    var ortRolle: OrtRolle? {
        get { rolle.flatMap(OrtRolle.init(rawValue:)) }
        set { rolle = newValue?.rawValue }
    }
}
