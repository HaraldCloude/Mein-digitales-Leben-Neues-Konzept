// Mein Wetter – erfundene Daten für Vorschauen und Oberflächen-Tests.
// Ohne Internet, immer gleich. Echte Daten kommen nur von Bright Sky und der Apple-Ortssuche.

import Foundation
import LifeConnect

struct BeispielAnbieter: Wetteranbieter, Warnungsanbieter {
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        Self.beispiel(ab: ab, tage: tage, jetzt: Date())
    }

    /// Eine erfundene Frostwarnung für jeden Ort.
    func warnlage(fuer ort: Warnort) async throws(WetterFehler) -> Warnlage {
        let jetzt = Date()
        return Warnlage(warngebiet: 100_000_001, warnungen: [
            Warnung(kennung: "beispiel-frost", art: "Frost", stufe: .gering,
                    ueberschrift: "Amtliche WARNUNG vor FROST",
                    text: "Es tritt leichter Frost um -2 °C auf.\n\nGgf. Frostschutzmaßnahmen ergreifen.",
                    gueltigVon: jetzt.addingTimeInterval(-3600), gueltigBis: jetzt.addingTimeInterval(12 * 3600)),
        ])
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

/// Erfundene Orte für die Suche in Oberflächen-Tests.
struct BeispielOrtssuche: Ortssuche {
    func suche(_ text: String) async throws -> [Ortstreffer] {
        let orte = [
            Ortstreffer(name: "Musterstadt", zusatz: "Beispielland", koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)),
            Ortstreffer(name: "Musterdorf", zusatz: "Beispielland", koordinate: Koordinate(breitengrad: 51.2, laengengrad: 9.3)),
        ]
        return orte.filter { $0.name.localizedCaseInsensitiveContains(text) }
    }
}
