// Mein Wetter – Werte, die die App aus den Daten des Wetterdienstes berechnet (Mein Wetter 2.0, Etappe W1).
// Reine Rechnungen ohne Internet; Tests in MeinWetterTests.

import Foundation
import LifeConnect

enum Wetterrechnung {
    // MARK: - Gefühlte Temperatur

    /// Gefühlte Temperatur in °C.
    /// - Kälte mit Wind (bis 10 °C, Wind über 4,8 km/h): Windchill-Formel (JAG/TI, auch vom DWD verwendet).
    /// - Hitze mit Feuchte (ab 26,7 °C, Feuchte ab 40 %): Hitzeindex nach Rothfusz (US-Wetterdienst).
    /// - Sonst: die gemessene Temperatur.
    static func gefuehlteTemperatur(temperatur: Double?, wind: Double?, luftfeuchte: Int?) -> Double? {
        guard let t = temperatur else { return nil }
        if let v = wind, t <= 10, v > 4.8 {
            let faktor = pow(v, 0.16)
            return 13.12 + 0.6215 * t - 11.37 * faktor + 0.3965 * t * faktor
        }
        if let rh = luftfeuchte.map(Double.init), t >= 26.7, rh >= 40 {
            let f = t * 9 / 5 + 32
            let hi = -42.379 + 2.04901523 * f + 10.14333127 * rh - 0.22475541 * f * rh
                - 0.00683783 * f * f - 0.05481717 * rh * rh + 0.00122874 * f * f * rh
                + 0.00085282 * f * rh * rh - 0.00000199 * f * f * rh * rh
            return (hi - 32) * 5 / 9
        }
        return t
    }

    // MARK: - Wind

    private static let richtungen = ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
    private static let richtungenGesprochen = ["Nord", "Nordost", "Ost", "Südost", "Süd", "Südwest", "West", "Nordwest"]

    /// Himmelsrichtung, aus der der Wind kommt („SW“).
    static func windrichtung(_ grad: Int?) -> String? {
        guard let grad else { return nil }
        return richtungen[sektor(grad)]
    }

    /// Für VoiceOver: „Südwest“.
    static func windrichtungGesprochen(_ grad: Int?) -> String? {
        guard let grad else { return nil }
        return richtungenGesprochen[sektor(grad)]
    }

    private static func sektor(_ grad: Int) -> Int {
        let normiert = ((grad % 360) + 360) % 360
        return Int((Double(normiert) / 45).rounded()) % 8
    }

    // MARK: - Luftdruck

    enum Drucktendenz: Equatable {
        case steigend, fallend, gleichbleibend

        var text: String {
            switch self {
            case .steigend: "steigend"
            case .fallend: "fallend"
            case .gleichbleibend: "gleichbleibend"
            }
        }

        var symbol: String {
            switch self {
            case .steigend: "arrow.up.right"
            case .fallend: "arrow.down.right"
            case .gleichbleibend: "arrow.right"
            }
        }
    }

    /// Tendenz des Luftdrucks: jetzt gegen in drei Stunden. Ab 1 hPa Unterschied steigt oder fällt er.
    static func drucktendenz(stunden: [Wetterstunde], jetzt: Date, kalender: Calendar) -> Drucktendenz? {
        guard let beginn = kalender.dateInterval(of: .hour, for: jetzt)?.start,
              let jetztDruck = stunden.first(where: { $0.zeit == beginn })?.details?.luftdruck,
              let spaeterDruck = stunden.first(where: { $0.zeit == beginn.addingTimeInterval(3 * 3600) })?.details?.luftdruck
        else { return nil }
        let unterschied = spaeterDruck - jetztDruck
        if unterschied >= 1 { return .steigend }
        if unterschied <= -1 { return .fallend }
        return .gleichbleibend
    }

    // MARK: - Nächste Stunde

    struct NaechsteStunde: Equatable {
        /// Erwarteter Niederschlag in mm.
        var menge: Double?
        /// Regenwahrscheinlichkeit in Prozent.
        var wahrscheinlichkeit: Int?

        /// Regen ist zu erwarten: ab 0,1 mm oder ab 50 % Wahrscheinlichkeit.
        var regnet: Bool { (menge ?? 0) >= 0.1 || (wahrscheinlichkeit ?? 0) >= 50 }

        var text: String {
            guard regnet else { return "Kein Regen erwartet" }
            var teile: [String] = []
            if let menge, menge >= 0.1 { teile.append(Anzeige.millimeter(menge)) }
            if let wahrscheinlichkeit { teile.append("\(wahrscheinlichkeit) %") }
            return "Regen erwartet" + (teile.isEmpty ? "" : ": " + teile.joined(separator: ", "))
        }
    }

    /// Niederschlag der kommenden Stunde (die Stunde, die als nächstes beginnt).
    static func naechsteStunde(stunden: [Wetterstunde], jetzt: Date, kalender: Calendar) -> NaechsteStunde? {
        guard let beginn = kalender.dateInterval(of: .hour, for: jetzt)?.end,
              let stunde = stunden.first(where: { $0.zeit == beginn })
        else { return nil }
        return NaechsteStunde(menge: stunde.details?.niederschlag, wahrscheinlichkeit: stunde.regenwahrscheinlichkeit)
    }

    // MARK: - Tageswerte

    /// Sonnenstunden des Tages von `datum` (Summe der Stunden), `nil` ohne Angaben.
    static func sonnenstunden(stunden: [Wetterstunde], am datum: Date, kalender: Calendar) -> Double? {
        let minuten = stunden.filter { kalender.isDate($0.zeit, inSameDayAs: datum) }.compactMap(\.details?.sonnenschein)
        guard !minuten.isEmpty else { return nil }
        return minuten.reduce(0, +) / 60
    }

    /// Niederschlag des Tages von `datum` in mm, `nil` ohne Angaben.
    static func niederschlagssumme(stunden: [Wetterstunde], am datum: Date, kalender: Calendar) -> Double? {
        let mengen = stunden.filter { kalender.isDate($0.zeit, inSameDayAs: datum) }.compactMap(\.details?.niederschlag)
        guard !mengen.isEmpty else { return nil }
        return mengen.reduce(0, +)
    }

    /// Stärkste Böe des Tages von `datum` in km/h.
    static func staerksteBoee(stunden: [Wetterstunde], am datum: Date, kalender: Calendar) -> Double? {
        stunden.filter { kalender.isDate($0.zeit, inSameDayAs: datum) }.compactMap(\.details?.boeen).max()
    }
}
