// LifeConnect – amtliche Warnungen des DWD (PACKAGES.md 4.2, D042), Phase P10.

import Foundation

/// Schwere einer Warnung nach DWD. Höher = schwerer.
public enum Warnstufe: Int, Sendable, Codable, Comparable, CaseIterable {
    case unbekannt = 0
    case gering = 1        // DWD „minor“: Wetterwarnung
    case maessig = 2       // „moderate“: Markantes Wetter
    case schwer = 3        // „severe“: Unwetter
    case extrem = 4        // „extreme“: Extremes Unwetter

    public static func < (a: Warnstufe, b: Warnstufe) -> Bool { a.rawValue < b.rawValue }

    init(dwd: String?) {
        switch dwd {
        case "minor": self = .gering
        case "moderate": self = .maessig
        case "severe": self = .schwer
        case "extreme": self = .extrem
        default: self = .unbekannt
        }
    }

    public var bezeichnung: String {
        switch self {
        case .unbekannt: "Warnung"
        case .gering: "Wetterwarnung"
        case .maessig: "Markantes Wetter"
        case .schwer: "Unwetterwarnung"
        case .extrem: "Extremes Unwetter"
        }
    }
}

/// Eine aktive Warnung (DATA_MODEL.md 3.3).
public struct Warnung: Sendable, Codable, Hashable, Identifiable {
    /// Kennung der Warnung beim DWD.
    public var kennung: String
    /// Art, z. B. „Frost“.
    public var art: String
    public var stufe: Warnstufe
    public var ueberschrift: String
    /// Beschreibung und Handlungsempfehlung.
    public var text: String
    public var gueltigVon: Date?
    public var gueltigBis: Date?

    public var id: String { kennung }

    public init(kennung: String, art: String, stufe: Warnstufe, ueberschrift: String, text: String,
                gueltigVon: Date?, gueltigBis: Date?) {
        self.kennung = kennung
        self.art = art
        self.stufe = stufe
        self.ueberschrift = ueberschrift
        self.text = text
        self.gueltigVon = gueltigVon
        self.gueltigBis = gueltigBis
    }

    /// Schwerste zuerst, bei gleicher Stufe die früher beginnende.
    public static func sortiert(_ warnungen: [Warnung]) -> [Warnung] {
        warnungen.sorted {
            $0.stufe != $1.stufe ? $0.stufe > $1.stufe : ($0.gueltigVon ?? .distantPast) < ($1.gueltigVon ?? .distantPast)
        }
    }
}

/// Wo eine Warnung abgefragt wird.
public enum Warnort: Sendable, Hashable {
    /// Gespeicherter Ort: nur die Nummer des Warngebiets geht hinaus (D042).
    case warngebiet(Int)
    /// Aktueller Standort: gerundete Koordinaten (D025).
    case koordinate(Koordinate)
}

/// Ergebnis einer Warnungs-Abfrage.
public struct Warnlage: Sendable, Hashable {
    /// Warngebiet (Gemeinde) des abgefragten Ortes. `nil` außerhalb Deutschlands.
    public var warngebiet: Int?
    public var warnungen: [Warnung]

    public init(warngebiet: Int?, warnungen: [Warnung]) {
        self.warngebiet = warngebiet
        self.warnungen = warnungen
    }
}

public protocol Warnungsanbieter: Sendable {
    func warnlage(fuer ort: Warnort) async throws(WetterFehler) -> Warnlage
}
