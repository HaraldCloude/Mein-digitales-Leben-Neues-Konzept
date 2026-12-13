// Mein Leben – die 16 Apps mit Farbe, Symbol und Adresse (APP_KATALOG.md, DESIGN.md 2.1 und 5.1).
// Ab P11 wandern Kennung, Farbe und Symbol in die Pakete LifeConnect und LifeDesign.

import SwiftUI

struct AppEintrag: Identifiable, Hashable, Sendable {
    /// A01 bis A16.
    let nummer: String
    let name: String
    let symbol: String
    let farbe: Color
    /// App-Adresse für Sprungziele (ARCHITECTURE.md 4), nur für gebaute Apps.
    let adresse: URL?

    var id: String { nummer }
    /// Gebaut = hat eine Adresse. Nicht gebaute Apps erscheinen blass (NAVIGATION.md 2.3).
    var istGebaut: Bool { adresse != nil }
    var istMeinLeben: Bool { nummer == "A01" }
}

enum AppKatalog {
    /// Alle Apps nach Nummer A01–A16. Farben und Symbole von A11–A16 sind noch offen (O13).
    static let alle: [AppEintrag] = [
        AppEintrag(nummer: "A01", name: "Mein Leben", symbol: "house.fill", farbe: .indigo, adresse: URL(string: "meinleben://heute")),
        AppEintrag(nummer: "A02", name: "Mein Garten", symbol: "leaf.fill", farbe: .green, adresse: nil),
        AppEintrag(nummer: "A03", name: "Meine Gesundheit", symbol: "heart.fill", farbe: .red, adresse: nil),
        AppEintrag(nummer: "A04", name: "Mein Sport", symbol: "figure.run", farbe: .mint, adresse: nil),
        AppEintrag(nummer: "A05", name: "Meine Küche", symbol: "fork.knife", farbe: .orange, adresse: nil),
        AppEintrag(nummer: "A06", name: "Mein Einkauf", symbol: "cart.fill", farbe: .yellow, adresse: nil),
        AppEintrag(nummer: "A07", name: "Meine Finanzen", symbol: "eurosign.circle.fill", farbe: .teal, adresse: nil),
        AppEintrag(nummer: "A08", name: "Meine Reisen", symbol: "airplane", farbe: .cyan, adresse: nil),
        AppEintrag(nummer: "A09", name: "Meine Freizeit", symbol: "ticket.fill", farbe: .purple, adresse: nil),
        AppEintrag(nummer: "A10", name: "Mein Wetter", symbol: "cloud.sun.fill", farbe: .blue, adresse: URL(string: "meinwetter://wetter")),
        AppEintrag(nummer: "A11", name: "Mein Wissen", symbol: "square.dashed", farbe: .gray, adresse: nil),
        AppEintrag(nummer: "A12", name: "Meine Nachrichten", symbol: "square.dashed", farbe: .gray, adresse: nil),
        AppEintrag(nummer: "A13", name: "Mein Zuhause", symbol: "square.dashed", farbe: .gray, adresse: nil),
        AppEintrag(nummer: "A14", name: "Meine Fotos", symbol: "square.dashed", farbe: .gray, adresse: nil),
        AppEintrag(nummer: "A15", name: "Meine Technik", symbol: "square.dashed", farbe: .gray, adresse: nil),
        AppEintrag(nummer: "A16", name: "Meine Projekte", symbol: "square.dashed", farbe: .gray, adresse: nil),
    ]

    /// Für „Heute“: alle gebauten Apps außer Mein Leben selbst (DESIGN.md 8).
    static var verfuegbareFuerHeute: [AppEintrag] {
        alle.filter { $0.istGebaut && !$0.istMeinLeben }
    }
}
