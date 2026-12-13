// Mein Wetter – meldet die Wetter-Kurzinfo des Wohnorts an Mein Leben (DATA_MODEL.md 4.3, LifeConnect-Austauschablage).
// Ohne bezahltes Apple-Entwicklerkonto gibt es keine Ablage; dann passiert nichts (D032).

import Foundation
import LifeConnect

@MainActor
enum Austausch {
    /// Schreibt die Kurzinfo; Fehler werden bewusst übergangen, Mein Wetter funktioniert ohne Ablage genauso.
    static func meldeWohnort(_ viewModel: WetterViewModel, ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar, let kurzinfo = kurzinfo(viewModel) else { return }
        try? ablage.schreiben(Meldungen(app: .meinWetter, geschriebenAm: jetzt, wetter: kurzinfo))
    }

    static func kurzinfo(_ viewModel: WetterViewModel) -> WetterKurzinfo? {
        guard let anzeige = viewModel.anzeige else { return nil }
        let aktuell = anzeige.vorhersage.aktuell
        return WetterKurzinfo(ort: viewModel.ortName, temperatur: aktuell.temperatur, symbol: aktuell.symbol,
                              hoechstwert: viewModel.heute?.hoechstwert, tiefstwert: viewModel.heute?.tiefstwert,
                              warnung: viewModel.warnungen.first?.ueberschrift, stand: anzeige.vorhersage.abgerufenAm)
    }
}
