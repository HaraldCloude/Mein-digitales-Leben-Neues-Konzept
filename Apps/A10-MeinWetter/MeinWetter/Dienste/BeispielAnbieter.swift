// Mein Wetter – erfundene Daten für Vorschauen und Oberflächen-Tests.
// Ohne Internet, immer gleich. Echte Daten kommen nur von Bright Sky und der Apple-Ortssuche.

import Foundation
import LifeConnect

struct BeispielAnbieter: Wetteranbieter, Warnungsanbieter, Archivanbieter {
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        Self.beispiel(ab: ab, tage: tage, jetzt: Date())
    }

    /// Erfundene Messwerte für das Archiv: dasselbe Muster wie die Vorhersage, Jahreszeit leicht berücksichtigt.
    func messwerte(fuer koordinate: Koordinate, von: Date, bis: Date) async throws(WetterFehler) -> [Wetterstunde] {
        let tage = max(1, Int((bis.timeIntervalSince(von) / 86_400).rounded(.up)))
        let monat = Calendar.current.component(.month, from: von)
        let jahreszeit = [0, -2, -1, 3, 8, 12, 16, 18, 17, 13, 8, 3, 0][monat]
        return Self.beispiel(ab: von, tage: tage, jetzt: von).stunden
            .filter { $0.zeit < bis }
            .map { var s = $0; s.temperatur = s.temperatur.map { $0 + Double(jahreszeit) }; return s }
    }

    /// Eine erfundene Frostwarnung für jeden Ort.
    func warnlage(fuer ort: Warnort) async throws(WetterFehler) -> Warnlage {
        let jetzt = Date()
        return Warnlage(warngebiet: 806_412_000,   // erfundene Gemeinde in Hessen (für den Pollenflug)
                        warnungen: [
            Warnung(kennung: "beispiel-frost", art: "Frost", stufe: .gering,
                    ueberschrift: "Amtliche WARNUNG vor FROST",
                    text: "Es tritt leichter Frost um -2 °C auf.\n\nGgf. Frostschutzmaßnahmen ergreifen.",
                    gueltigVon: jetzt.addingTimeInterval(-3600), gueltigBis: jetzt.addingTimeInterval(12 * 3600)),
        ])
    }

    /// Erfundene Vorhersage: 4 °C, bewölkt; tagsüber wärmer, ab dem dritten Tag Regen.
    /// Wind aus Südwest um 12 km/h (Böen 25), tagsüber etwas Sonne, Luftdruck steigt langsam.
    static func beispiel(ab: Date, tage: Int, jetzt: Date) -> Wettervorhersage {
        let symbole: [Wettersymbol] = [.bewoelkt, .teilsBewoelktTag, .regen, .regen, .bewoelkt, .klarTag, .schnee]
        let stunden = (0..<(tage * 24)).map { stunde in
            let tag = stunde / 24
            let uhrzeit = stunde % 24
            let tagsueber = (6...21).contains(uhrzeit)
            let symbol = tagsueber ? symbole[tag % symbole.count] : .teilsBewoelktNacht
            let regnet = symbole[tag % symbole.count] == .regen
            return Wetterstunde(
                zeit: ab.addingTimeInterval(TimeInterval(stunde) * 3600),
                temperatur: Double(tag % 3) + (tagsueber ? 4 : 0),
                symbol: symbol,
                regenwahrscheinlichkeit: regnet ? 70 : 10,
                details: Wetterdetails(
                    niederschlag: regnet && tagsueber ? 0.4 : 0,
                    windgeschwindigkeit: 8 + Double(uhrzeit % 6),
                    windrichtung: 250,
                    boeen: 20 + Double(uhrzeit % 6),
                    luftfeuchte: tagsueber ? 80 : 92,
                    taupunkt: tagsueber ? 1 : -1,
                    luftdruck: 1005 + Double(stunde) * 0.5,
                    sicht: 20_000,
                    bewoelkung: symbol == .klarTag ? 10 : 75,
                    sonnenschein: tagsueber && (10...15).contains(uhrzeit) ? 20 : 0
                )
            )
        }
        return Wettervorhersage(
            abgerufenAm: jetzt,
            aktuell: AktuellesWetter(zeit: jetzt, temperatur: 4, symbol: .bewoelkt,
                                     details: Wetterdetails(niederschlag: 0, windgeschwindigkeit: 12, windrichtung: 250,
                                                            boeen: 25, luftfeuchte: 85, taupunkt: 1.5, luftdruck: 1012,
                                                            sicht: 24_000, bewoelkung: 75, sonnenschein: 0)),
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
            Ortstreffer(name: "Musternord", zusatz: "Beispielland", koordinate: Koordinate(breitengrad: 69.6, laengengrad: 19)),
        ]
        return orte.filter { $0.name.localizedCaseInsensitiveContains(text) }
    }
}
