// LifeDesign – Erkennungsfarbe und App-Symbol je App (DESIGN.md 2.1, 5.1, Komponente „LifeTheme“), Phase P11.
// Die Kennung A01–A16 ist dieselbe wie in LifeConnect (App-Kennung); LifeDesign nutzt kein anderes Life-Paket.

import SwiftUI

public struct LifeTheme: Sendable, Hashable {
    /// A01 bis A16.
    public let nummer: String
    public let farbe: Color
    /// SF-Symbol-Name.
    public let symbol: String

    public init(nummer: String, farbe: Color, symbol: String) {
        self.nummer = nummer
        self.farbe = farbe
        self.symbol = symbol
    }

    /// Farbe und Symbol einer App. Unbekannte Nummern und A11–A16 (noch offen, O13): grau, gestricheltes Quadrat.
    public static func fuer(_ nummer: String) -> LifeTheme {
        alle[nummer] ?? LifeTheme(nummer: nummer, farbe: .gray, symbol: "square.dashed")
    }

    public static let meinLeben = fuer("A01")
    public static let meinGarten = fuer("A02")
    public static let meinWetter = fuer("A10")

    private static let alle: [String: LifeTheme] = Dictionary(uniqueKeysWithValues: [
        LifeTheme(nummer: "A01", farbe: .indigo, symbol: "house.fill"),
        LifeTheme(nummer: "A02", farbe: .green, symbol: "leaf.fill"),
        LifeTheme(nummer: "A03", farbe: .red, symbol: "heart.fill"),
        LifeTheme(nummer: "A04", farbe: .mint, symbol: "figure.run"),
        LifeTheme(nummer: "A05", farbe: .orange, symbol: "fork.knife"),
        LifeTheme(nummer: "A06", farbe: .yellow, symbol: "cart.fill"),
        LifeTheme(nummer: "A07", farbe: .teal, symbol: "eurosign.circle.fill"),
        LifeTheme(nummer: "A08", farbe: .cyan, symbol: "airplane"),
        LifeTheme(nummer: "A09", farbe: .purple, symbol: "ticket.fill"),
        LifeTheme(nummer: "A10", farbe: .blue, symbol: "cloud.sun.fill"),
    ].map { ($0.nummer, $0) })
}

/// Maße aus DESIGN.md 4.
public enum LifeMass {
    public static let kartenRadius: CGFloat = 16
    public static let kartenAbstand: CGFloat = 12
    public static let symbolRadius: CGFloat = 14
    public static let symbolGroesse: CGFloat = 60
    /// App-Symbol im Bereich „Apps“ auf iPad und Mac.
    public static let symbolGroesseGross: CGFloat = 84
    /// Ab dieser Breite stehen Karten und Spalten nebeneinander (DESIGN.md 9).
    public static let zweiSpaltenAb: CGFloat = 700
    /// Größte Inhaltsbreite auf großen Bildschirmen.
    public static let inhaltBreiteMax: CGFloat = 1100
}
