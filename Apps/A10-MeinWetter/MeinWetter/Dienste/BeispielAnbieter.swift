// Mein Wetter – erfundene Wetterdaten für Vorschauen und Oberflächen-Tests.
// Ohne Internet, immer gleich. Echte Daten kommen nur von Bright Sky.

import Foundation
import LifeConnect

struct BeispielAnbieter: Wetteranbieter {
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        Self.beispiel(ab: ab, tage: tage, jetzt: Date())
    }

    /// Erfundene Vorhersage: 4 °C, bewölkt; tagsüber wärmer, ab dem dritten Tag Regen.
    static func beispiel(ab: Date, tage: Int, jetzt: Date) -> Wettervorhersage {
        let symbole: [Wettersymbol] = [.bewoelkt, .teilsBewoelktTag, .regen, .regen, .bewoelkt, .klarTag, .schnee]
        let stunden = (0..<(tage * 24)).map { stunde in
            let tag = stunde / 24
            let uhrzeit = stunde % 24
            let tagsueber = (6...21).contains(uhrzeit)
            return Wetterstunde(
                zeit: ab.addingTimeInterval(TimeInterval(stunde) * 3600),
                temperatur: Double(tag % 3) + (tagsueber ? 4 : 0),
                symbol: tagsueber ? symbole[tag % symbole.count] : .teilsBewoelktNacht,
                regenwahrscheinlichkeit: symbole[tag % symbole.count] == .regen ? 70 : 10
            )
        }
        return Wettervorhersage(
            abgerufenAm: jetzt,
            aktuell: AktuellesWetter(zeit: jetzt, temperatur: 4, symbol: .bewoelkt),
            stunden: stunden,
            quelle: BrightSkyAnbieter.quelle
        )
    }
}
