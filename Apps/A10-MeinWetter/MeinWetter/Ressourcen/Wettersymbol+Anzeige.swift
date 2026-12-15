// Mein Wetter – Darstellung von Wettersymbolen und Temperaturen (DESIGN.md 5.2: mehrfarbige SF Symbols).

import LifeConnect
import SwiftUI

extension Wettersymbol {
    /// Name des SF Symbols.
    var sfSymbol: String {
        switch self {
        case .klarTag: "sun.max.fill"
        case .klarNacht: "moon.stars.fill"
        case .teilsBewoelktTag: "cloud.sun.fill"
        case .teilsBewoelktNacht: "cloud.moon.fill"
        case .bewoelkt: "cloud.fill"
        case .nebel: "cloud.fog.fill"
        case .wind: "wind"
        case .regen: "cloud.rain.fill"
        case .schneeregen: "cloud.sleet.fill"
        case .schnee: "cloud.snow.fill"
        case .hagel: "cloud.hail.fill"
        case .gewitter: "cloud.bolt.rain.fill"
        case .unbekannt: "questionmark.circle"
        }
    }
}

/// Zeigt ein Wettersymbol in festen Farben: Wolken grau, Sonne gelb, Niederschlag blau.
/// (Die mehrfarbigen Varianten zeichnen Wolken weiß und wären auf hellen Karten unsichtbar.)
struct WetterBild: View {
    let symbol: Wettersymbol

    var body: some View {
        let (erste, zweite) = farben
        Image(systemName: symbol.sfSymbol)
            .symbolRenderingMode(.palette)
            .foregroundStyle(erste, zweite)
            .accessibilityHidden(true)
    }

    private var farben: (Color, Color) {
        switch symbol {
        case .klarTag: (.yellow, .yellow)
        case .klarNacht: (.indigo, .yellow)
        case .teilsBewoelktTag: (.gray, .yellow)
        case .teilsBewoelktNacht: (.gray, .indigo)
        case .bewoelkt, .nebel, .wind, .unbekannt: (.gray, .gray)
        case .regen: (.gray, .blue)
        case .schneeregen, .schnee, .hagel: (.gray, .cyan)
        case .gewitter: (.gray, .yellow)
        }
    }
}

enum Anzeige {
    /// „4°“ – immer ganze Grad Celsius (PACKAGES.md 4.2). Unbekannt: „–“.
    static func temperatur(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded()))°"
    }

    /// Für VoiceOver: „4 Grad“.
    static func temperaturGesprochen(_ wert: Double?) -> String {
        guard let wert else { return "Temperatur unbekannt" }
        return "\(Int(wert.rounded())) Grad"
    }

    /// „0,4 mm“ – eine Nachkommastelle, deutsches Komma.
    static func millimeter(_ wert: Double) -> String {
        wert.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "de_DE"))) + " mm"
    }

    /// „12 km/h“.
    static func kmh(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded())) km/h"
    }

    /// „1013 hPa“.
    static func hektopascal(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded())) hPa"
    }

    /// Sicht: unter 1 km in Metern, sonst ganze Kilometer („800 m“, „24 km“).
    static func sicht(_ meter: Int?) -> String {
        guard let meter else { return "–" }
        return meter < 1000 ? "\(meter) m" : "\(Int((Double(meter) / 1000).rounded())) km"
    }

    /// „2,5 Std.“.
    static func stunden(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return wert.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "de_DE"))) + " Std."
    }

    /// „08:12“ (Uhrzeit dieses Geräts), unbekannt: „–“.
    static func uhrzeit(_ datum: Date?) -> String {
        guard let datum else { return "–" }
        return datum.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "de_DE")))
    }

    /// „7 Std. 42 Min.“.
    static func dauer(_ sekunden: TimeInterval?) -> String {
        guard let sekunden else { return "–" }
        let minuten = Int((sekunden / 60).rounded())
        return "\(minuten / 60) Std. \(minuten % 60) Min."
    }

    /// „1,23 €“ aus millionstel Euro; kleine Beträge als „unter 0,01 €“.
    static func euro(_ mikro: Int) -> String {
        if mikro > 0 && mikro < 10_000 { return "unter 0,01 €" }
        return (Double(mikro) / 1_000_000).formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "de_DE"))) + " €"
    }

    /// „Fr. 25.12.“.
    static func tag(_ datum: Date) -> String {
        datum.formatted(.dateTime.weekday(.abbreviated).day(.twoDigits).month(.twoDigits).locale(Locale(identifier: "de_DE")))
    }

    /// „14 µg/m³“.
    static func mikrogramm(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded())) µg/m³"
    }

    /// „3 (mäßig)“.
    static func uv(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded())) (\(UVStufe(index: wert).bezeichnung))"
    }

    /// „12 km“ bzw. „850 m“.
    static func kilometer(_ meter: Double) -> String {
        meter < 1000 ? "\(Int(meter.rounded())) m" : "\(Int((meter / 1000).rounded())) km"
    }

    /// „2 Std. 15 Min.“ bzw. „40 Min.“
    static func dauer(_ sekunden: TimeInterval) -> String {
        let minuten = Int((sekunden / 60).rounded())
        return minuten < 60 ? "\(minuten) Min." : "\(minuten / 60) Std. \(minuten % 60) Min."
    }

    /// „1,5“ – eine Nachkommastelle, deutsches Format.
    static func zahl(_ wert: Double) -> String {
        wert.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "de_DE")))
    }

    /// „123 mm“ – ganze Millimeter für Monats- und Jahressummen.
    static func millimeterGanz(_ wert: Double) -> String { "\(Int(wert.rounded())) mm" }

    /// „48 Std.“
    static func stundenGanz(_ wert: Double?) -> String {
        guard let wert else { return "–" }
        return "\(Int(wert.rounded())) Std."
    }

    /// „Dezember“.
    static func monatsname(_ datum: Date) -> String {
        datum.formatted(.dateTime.month(.wide).locale(Locale(identifier: "de_DE")))
    }

    /// „85 %“.
    static func prozent(_ wert: Int?) -> String {
        guard let wert else { return "–" }
        return "\(wert) %"
    }
}
