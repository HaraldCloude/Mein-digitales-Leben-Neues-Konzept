// Mein Leben – die 16 Apps mit Farbe, Symbol und Adresse (APP_KATALOG.md, DESIGN.md 2.1 und 5.1).
// Farbe und Symbol kommen aus LifeDesign (LifeTheme).

import Foundation
import LifeDesign

struct AppEintrag: Identifiable, Hashable, Sendable {
    /// A01 bis A16.
    let nummer: String
    let name: String
    /// App-Adresse für Sprungziele (ARCHITECTURE.md 4), nur für gebaute Apps.
    let adresse: URL?

    var id: String { nummer }
    /// Erkennungsfarbe und Symbol aus LifeDesign.
    var thema: LifeTheme { LifeTheme.fuer(nummer) }
    /// Gebaut = hat eine Adresse. Nicht gebaute Apps erscheinen blass (NAVIGATION.md 2.3).
    var istGebaut: Bool { adresse != nil }
    var istMeinLeben: Bool { nummer == "A01" }
}

enum AppKatalog {
    /// Alle Apps nach Nummer A01–A16. Farben und Symbole von A11–A16 sind noch offen (O13).
    static let alle: [AppEintrag] = [
        AppEintrag(nummer: "A01", name: "Mein Leben", adresse: URL(string: "meinleben://heute")),
        AppEintrag(nummer: "A02", name: "Mein Garten", adresse: nil),
        AppEintrag(nummer: "A03", name: "Meine Gesundheit", adresse: nil),
        AppEintrag(nummer: "A04", name: "Mein Sport", adresse: nil),
        AppEintrag(nummer: "A05", name: "Meine Küche", adresse: nil),
        AppEintrag(nummer: "A06", name: "Mein Einkauf", adresse: nil),
        AppEintrag(nummer: "A07", name: "Meine Finanzen", adresse: nil),
        AppEintrag(nummer: "A08", name: "Meine Reisen", adresse: nil),
        AppEintrag(nummer: "A09", name: "Meine Freizeit", adresse: nil),
        AppEintrag(nummer: "A10", name: "Mein Wetter", adresse: URL(string: "meinwetter://wetter")),
        AppEintrag(nummer: "A11", name: "Mein Wissen", adresse: nil),
        AppEintrag(nummer: "A12", name: "Meine Nachrichten", adresse: nil),
        AppEintrag(nummer: "A13", name: "Mein Zuhause", adresse: nil),
        AppEintrag(nummer: "A14", name: "Meine Fotos", adresse: nil),
        AppEintrag(nummer: "A15", name: "Meine Technik", adresse: nil),
        AppEintrag(nummer: "A16", name: "Meine Projekte", adresse: nil),
    ]

    /// Für „Heute“: alle gebauten Apps außer Mein Leben selbst (DESIGN.md 8).
    static var verfuegbareFuerHeute: [AppEintrag] {
        alle.filter { $0.istGebaut && !$0.istMeinLeben }
    }
}
