// LifeDesign – lesbare Textfarbe aus der Erkennungsfarbe (Phase P13, O15, D084).
// Erkennungsfarben wie Gelb oder Mint sind als Schrift auf hellem Grund kaum lesbar.
// Für Text wird die Farbe deshalb so weit abgedunkelt (hell) bzw. aufgehellt (dunkel),
// bis der Kontrast zur Kartenfläche mindestens 4,5 : 1 beträgt (WCAG-Stufe AA für normalen Text).

import SwiftUI

public enum LifeKontrast {
    /// Mindestkontrast für Text (WCAG 2.2, Stufe AA).
    public static let mindestens: Double = 4.5

    // Alle Werte hier sind linear; ohne „colorSpace: .sRGBLinear“ würde SwiftUI sie als sRGB lesen und viel zu dunkel machen.

    /// Kartenfläche („secondarySystemBackground“) in Hell und Dunkel.
    static func kartenflaeche(_ schema: ColorScheme) -> Color.Resolved {
        schema == .dark ? Color.Resolved(colorSpace: .sRGBLinear, red: 0.0123, green: 0.0123, blue: 0.0140)      // #1C1C1E
                        : Color.Resolved(colorSpace: .sRGBLinear, red: 0.8879, green: 0.8879, blue: 0.9301)      // #F2F2F7
    }

    /// Relative Leuchtdichte nach WCAG (Color.Resolved ist bereits linear).
    static func leuchtdichte(_ f: Color.Resolved) -> Double {
        0.2126 * Double(f.linearRed) + 0.7152 * Double(f.linearGreen) + 0.0722 * Double(f.linearBlue)
    }

    /// Kontrastverhältnis zweier Farben (1 bis 21).
    public static func verhaeltnis(_ a: Color.Resolved, _ b: Color.Resolved) -> Double {
        let x = leuchtdichte(a), y = leuchtdichte(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    /// Textfarbe mit mindestens 4,5 : 1 zur Kartenfläche; der Farbton bleibt erhalten.
    public static func textfarbe(_ farbe: Color.Resolved, schema: ColorScheme) -> Color.Resolved {
        let grund = kartenflaeche(schema)
        let ziel: Float = schema == .dark ? 1 : 0          // aufhellen bzw. abdunkeln
        var f = farbe
        for _ in 0..<80 where verhaeltnis(f, grund) < mindestens {
            f = Color.Resolved(colorSpace: .sRGBLinear, red: f.linearRed + (ziel - f.linearRed) * 0.03,
                               green: f.linearGreen + (ziel - f.linearGreen) * 0.03,
                               blue: f.linearBlue + (ziel - f.linearBlue) * 0.03)
        }
        return f
    }
}

/// Schrift in der Erkennungsfarbe, aber immer gut lesbar (siehe LifeKontrast).
struct LesbareFarbe: ViewModifier {
    let farbe: Color
    @Environment(\.self) private var umgebung
    @Environment(\.colorScheme) private var schema

    func body(content: Content) -> some View {
        content.foregroundStyle(Color(LifeKontrast.textfarbe(farbe.resolve(in: umgebung), schema: schema)))
    }
}

/// Farbe für Knöpfe und Auswahl: Erkennungsfarbe, aber als Schrift gut lesbar.
struct LesbarerAkzent: ViewModifier {
    let farbe: Color
    @Environment(\.self) private var umgebung
    @Environment(\.colorScheme) private var schema

    func body(content: Content) -> some View {
        content.tint(Color(LifeKontrast.textfarbe(farbe.resolve(in: umgebung), schema: schema)))
    }
}

extension View {
    /// Akzentfarbe der App für Knöpfe und Auswahl mit mindestens 4,5 : 1 Kontrast (z. B. Grün in Mein Garten).
    public func lifeAkzent(_ farbe: Color) -> some View { modifier(LesbarerAkzent(farbe: farbe)) }

    /// Schrift in der Erkennungsfarbe mit mindestens 4,5 : 1 Kontrast zur Kartenfläche.
    public func lifeLesbar(_ farbe: Color) -> some View { modifier(LesbareFarbe(farbe: farbe)) }
}
