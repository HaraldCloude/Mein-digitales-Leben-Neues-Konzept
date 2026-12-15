// LifeConnect – Wetterdaten, unabhängig vom Wetterdienst (Phase P9).
// Aufbau laut DATA_MODEL.md 3.2 und PACKAGES.md 4.2.

import Foundation

/// Lage eines Ortes in Grad.
public struct Koordinate: Sendable, Codable, Hashable {
    public var breitengrad: Double
    public var laengengrad: Double

    public init(breitengrad: Double, laengengrad: Double) {
        self.breitengrad = breitengrad
        self.laengengrad = laengengrad
    }
}

/// Wettersymbol einer Stunde oder eines Tages.
///
/// Die Rohwerte entsprechen den Symbolnamen von Bright Sky. Unbekannte oder fehlende
/// Werte werden zu `.unbekannt`, damit eine neue Angabe des Dienstes die App nicht stört.
public enum Wettersymbol: String, Sendable, Codable, CaseIterable {
    case klarTag = "clear-day"
    case klarNacht = "clear-night"
    case teilsBewoelktTag = "partly-cloudy-day"
    case teilsBewoelktNacht = "partly-cloudy-night"
    case bewoelkt = "cloudy"
    case nebel = "fog"
    case wind = "wind"
    case regen = "rain"
    case schneeregen = "sleet"
    case schnee = "snow"
    case hagel = "hail"
    case gewitter = "thunderstorm"
    case unbekannt = "unknown"

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let wert = try? container.decode(String.self)
        self = wert.flatMap(Wettersymbol.init(rawValue:)) ?? .unbekannt
    }

    /// Deutsche Bezeichnung, z. B. für VoiceOver.
    public var bezeichnung: String {
        switch self {
        case .klarTag, .klarNacht: "klar"
        case .teilsBewoelktTag, .teilsBewoelktNacht: "teils bewölkt"
        case .bewoelkt: "bewölkt"
        case .nebel: "Nebel"
        case .wind: "windig"
        case .regen: "Regen"
        case .schneeregen: "Schneeregen"
        case .schnee: "Schnee"
        case .hagel: "Hagel"
        case .gewitter: "Gewitter"
        case .unbekannt: "unbekannt"
        }
    }

    /// Schwere für die Wahl des Tagessymbols bei Gleichstand (höher = schwerer).
    public var schwere: Int {
        switch self {
        case .unbekannt: 0
        case .klarTag, .klarNacht: 1
        case .teilsBewoelktTag, .teilsBewoelktNacht: 2
        case .bewoelkt: 3
        case .nebel: 4
        case .wind: 5
        case .regen: 6
        case .schneeregen: 7
        case .schnee: 8
        case .hagel: 9
        case .gewitter: 10
        }
    }

    /// Dieselbe Wetterlage in der Tag-Variante (für Tagessymbole).
    public var tagVariante: Wettersymbol {
        switch self {
        case .klarNacht: .klarTag
        case .teilsBewoelktNacht: .teilsBewoelktTag
        default: self
        }
    }
}

/// Weitere Messwerte einer Stunde oder des aktuellen Wetters (ab Mein Wetter 2.0, Etappe W1).
/// Alle Werte sind freiwillig: Fehlt ein Wert beim Dienst oder in einem älteren Zwischenspeicher, ist er `nil`.
/// Einheiten wie bei Bright Sky: mm, km/h, Grad, %, °C, hPa, m, Minuten.
public struct Wetterdetails: Sendable, Codable, Hashable {
    /// Niederschlag in mm (Stunde; beim aktuellen Wetter: letzte 60 Minuten).
    public var niederschlag: Double?
    /// Mittlerer Wind in km/h.
    public var windgeschwindigkeit: Double?
    /// Woher der Wind weht, in Grad (0 = Nord, 90 = Ost).
    public var windrichtung: Int?
    /// Stärkste Böe in km/h.
    public var boeen: Double?
    /// Relative Luftfeuchte in Prozent.
    public var luftfeuchte: Int?
    /// Taupunkt in °C.
    public var taupunkt: Double?
    /// Luftdruck auf Meereshöhe in hPa.
    public var luftdruck: Double?
    /// Sichtweite in Metern.
    public var sicht: Int?
    /// Bewölkung in Prozent.
    public var bewoelkung: Int?
    /// Sonnenschein in Minuten (Stunde; beim aktuellen Wetter: letzte 60 Minuten).
    public var sonnenschein: Double?
    /// Sonneneinstrahlung der Stunde in kWh/m² (für die Verdunstung, ab Mein Wetter 2.0 W3).
    public var einstrahlung: Double?

    public init(niederschlag: Double? = nil, windgeschwindigkeit: Double? = nil, windrichtung: Int? = nil,
                boeen: Double? = nil, luftfeuchte: Int? = nil, taupunkt: Double? = nil, luftdruck: Double? = nil,
                sicht: Int? = nil, bewoelkung: Int? = nil, sonnenschein: Double? = nil,
                einstrahlung: Double? = nil) {
        self.niederschlag = niederschlag
        self.windgeschwindigkeit = windgeschwindigkeit
        self.windrichtung = windrichtung
        self.boeen = boeen
        self.luftfeuchte = luftfeuchte
        self.taupunkt = taupunkt
        self.luftdruck = luftdruck
        self.sicht = sicht
        self.bewoelkung = bewoelkung
        self.sonnenschein = sonnenschein
        self.einstrahlung = einstrahlung
    }
}

/// Wetter einer Stunde.
public struct Wetterstunde: Sendable, Codable, Hashable {
    public var zeit: Date
    /// Temperatur in °C, falls bekannt.
    public var temperatur: Double?
    public var symbol: Wettersymbol
    /// Regenwahrscheinlichkeit in Prozent, falls bekannt.
    public var regenwahrscheinlichkeit: Int?
    /// Weitere Werte; `nil` in Zwischenspeichern aus Version 1.0.
    public var details: Wetterdetails?

    public init(zeit: Date, temperatur: Double?, symbol: Wettersymbol, regenwahrscheinlichkeit: Int?,
                details: Wetterdetails? = nil) {
        self.zeit = zeit
        self.temperatur = temperatur
        self.symbol = symbol
        self.regenwahrscheinlichkeit = regenwahrscheinlichkeit
        self.details = details
    }
}

/// Aktuell gemessenes Wetter.
public struct AktuellesWetter: Sendable, Codable, Hashable {
    public var zeit: Date
    public var temperatur: Double?
    public var symbol: Wettersymbol
    /// Weitere Werte; `nil` in Zwischenspeichern aus Version 1.0.
    public var details: Wetterdetails?

    public init(zeit: Date, temperatur: Double?, symbol: Wettersymbol, details: Wetterdetails? = nil) {
        self.zeit = zeit
        self.temperatur = temperatur
        self.symbol = symbol
        self.details = details
    }
}

/// Ergebnis eines Abrufs beim Wetterdienst.
public struct Wettervorhersage: Sendable, Codable, Hashable {
    /// Zeitpunkt des Abrufs („Stand: …“).
    public var abgerufenAm: Date
    public var aktuell: AktuellesWetter
    /// Stündliche Werte, aufsteigend nach Zeit.
    public var stunden: [Wetterstunde]
    /// Quellenangabe, die die App anzeigen muss.
    public var quelle: String

    public init(abgerufenAm: Date, aktuell: AktuellesWetter, stunden: [Wetterstunde], quelle: String) {
        self.abgerufenAm = abgerufenAm
        self.aktuell = aktuell
        self.stunden = stunden
        self.quelle = quelle
    }
}

/// Gründe, aus denen kein Wetter geladen werden konnte (PACKAGES.md 4.1, Verbindungsstatus).
public enum WetterFehler: Error, Sendable, Equatable {
    /// Kein Internet oder Verbindung abgebrochen.
    case keineVerbindung
    /// Der Dienst antwortet nicht oder mit einem Fehler.
    case dienstNichtErreichbar(status: Int?)
    /// Die Antwort hat ein unerwartetes Format.
    case antwortUnlesbar
}
