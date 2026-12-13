// Mein Leben – die 16 Apps (APP_KATALOG.md). Kennung und Adresse aus LifeConnect, Farbe und Symbol aus LifeDesign.

import LifeConnect
import LifeDesign

typealias AppEintrag = AppKennung

extension AppKennung {
    /// Erkennungsfarbe und Symbol aus LifeDesign.
    var thema: LifeTheme { LifeTheme.fuer(nummer) }
    var istMeinLeben: Bool { nummer == AppKennung.meinLeben.nummer }
}

enum AppKatalog {
    /// Alle Apps nach Nummer A01–A16.
    static var alle: [AppEintrag] { AppKennung.alle }

    /// Für „Heute“: alle gebauten Apps außer Mein Leben selbst (DESIGN.md 8).
    static var verfuegbareFuerHeute: [AppEintrag] {
        alle.filter { $0.istGebaut && !$0.istMeinLeben }
    }
}
