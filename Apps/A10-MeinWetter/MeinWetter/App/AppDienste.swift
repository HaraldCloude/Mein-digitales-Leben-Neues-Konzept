// Mein Wetter – steckt die Dienste zusammen (echte oder Beispieldaten).

import LifeConnect

@MainActor
final class AppDienste {
    let wetter: any Wetteranbieter
    let warnungen: any Warnungsanbieter
    let ortssuche: any Ortssuche
    let standort: any Standortanbieter
    let ablage: any Austauschablage

    init(wetter: any Wetteranbieter, warnungen: any Warnungsanbieter,
         ortssuche: any Ortssuche, standort: any Standortanbieter, ablage: any Austauschablage) {
        self.wetter = wetter
        self.warnungen = warnungen
        self.ortssuche = ortssuche
        self.standort = standort
        self.ablage = ablage
    }

    /// Echte Dienste: Bright Sky, Apple-Ortssuche, Core Location.
    static func echt() -> AppDienste {
        let brightSky = BrightSkyAnbieter()
        return AppDienste(wetter: brightSky, warnungen: brightSky, ortssuche: AppleOrtssuche(), standort: AppleStandort(),
                          ablage: OrdnerAblage.appGruppe())
    }

    /// Erfundene Daten, kein Internet, kein Standort (Vorschauen, Oberflächen-Tests).
    static func beispiel() -> AppDienste {
        AppDienste(wetter: BeispielAnbieter(), warnungen: BeispielAnbieter(),
                   ortssuche: BeispielOrtssuche(), standort: KeinStandort(),
                   ablage: OrdnerAblage(ordner: nil))
    }
}
