// Mein Wetter – meldet die Wetter-Kurzinfo des Wohnorts an Mein Leben (DATA_MODEL.md 4.3, LifeConnect-Austauschablage).
// Ohne bezahltes Apple-Entwicklerkonto gibt es keine Ablage; dann passiert nichts (D032).

import Foundation
import LifeConnect
import WidgetKit

@MainActor
enum Austausch {
    /// Schreibt die Kurzinfo; Fehler werden bewusst übergangen, Mein Wetter funktioniert ohne Ablage genauso.
    static func meldeWohnort(_ viewModel: WetterViewModel, ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar, let kurzinfo = kurzinfo(viewModel) else { return }
        aendern(ablage, jetzt: jetzt) { $0.wetter = kurzinfo }
    }

    /// Aktive Warnungen als Mitteilungen für die Kachel „Nachrichten“ (ersetzt die bisherigen).
    static func meldeWarnungen(_ warnungen: [(ort: String, warnung: Warnung)], ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar else { return }
        var gesehen = Set<String>()
        let mitteilungen = warnungen.compactMap { eintrag -> Mitteilung? in
            guard gesehen.insert(eintrag.warnung.kennung).inserted else { return nil }
            return Mitteilung(id: eintrag.warnung.kennung, titel: "\(eintrag.warnung.art) – \(eintrag.ort)",
                              text: eintrag.warnung.ueberschrift, erstelltAm: eintrag.warnung.gueltigVon ?? jetzt,
                              gueltigBis: eintrag.warnung.gueltigBis,
                              sprungziel: Sprungziel(app: .meinWetter, bereich: Bereich.warnungen.rawValue))
        }
        aendern(ablage, jetzt: jetzt) { $0.mitteilungen = mitteilungen }
    }

    // MARK: Neue Inhalte für Mein Garten, Mein Sport, Meine Reisen (Etappe W7)

    /// Ersetzt die Gießempfehlung dieses Garten-Ortes; andere Gärten bleiben.
    static func meldeGarten(_ info: GartenKurzinfo, ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar else { return }
        aendern(ablage, jetzt: jetzt) { $0.garten = ($0.garten ?? []).filter { $0.ort != info.ort } + [info] }
    }

    /// Die besten Zeiten der nächsten 3 Tage am Wohnort für jede Sportart.
    static func trainingsfenster(stunden: [Wetterstunde], ort: String, koordinate: Koordinate, sport: SportEinstellungen,
                                 jetzt: Date, kalender: Calendar) -> [Trainingsfenster] {
        Sportart.allCases.flatMap { art in
            Sportrechnung.suche(stunden: stunden, grenzen: sport.werte(art), jetzt: jetzt, koordinate: koordinate, kalender: kalender)
                .fenster.map { Trainingsfenster(sportart: art.name, ort: ort, beginn: $0.beginn, ende: $0.ende) }
        }
    }

    static func meldeTrainingsfenster(_ fenster: [Trainingsfenster], ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar else { return }
        aendern(ablage, jetzt: jetzt) { $0.trainingsfenster = fenster }
    }

    static func reiseKurzinfo(ziel: String, von: Date, bis: Date, tage: [Reisetag], jetzt: Date) -> ReiseKurzinfo {
        ReiseKurzinfo(ziel: ziel, von: von, bis: bis, tage: tage.map {
            .init(tag: $0.tag, hoechst: $0.hoechst, tiefst: $0.tiefst, regen: $0.regen, istVorhersage: $0.art == .vorhersage)
        }, stand: jetzt)
    }

    static func meldeReise(_ info: ReiseKurzinfo, ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar else { return }
        aendern(ablage, jetzt: jetzt) { $0.reise = info }
    }

    /// Liest die eigene Datei, ändert sie und schreibt sie aufgeräumt zurück.
    private static func aendern(_ ablage: any Austauschablage, jetzt: Date, _ aenderung: (inout Meldungen) -> Void) {
        var eigene = ablage.lesenAlle().first { $0.appNummer == AppKennung.meinWetter.nummer }
            ?? Meldungen(app: .meinWetter, geschriebenAm: jetzt)
        aenderung(&eigene)
        eigene.geschriebenAm = jetzt
        try? ablage.schreiben(eigene.aufgeraeumt(jetzt: jetzt))
        // Widget „Wetter am Wohnort“ liest dieselbe Datei (Etappe W7).
        WidgetCenter.shared.reloadTimelines(ofKind: "WohnortWetter")
    }

    static func kurzinfo(_ viewModel: WetterViewModel) -> WetterKurzinfo? {
        guard let anzeige = viewModel.anzeige else { return nil }
        let aktuell = anzeige.vorhersage.aktuell
        return WetterKurzinfo(ort: viewModel.ortName, temperatur: aktuell.temperatur, symbol: aktuell.symbol,
                              hoechstwert: viewModel.heute?.hoechstwert, tiefstwert: viewModel.heute?.tiefstwert,
                              warnung: viewModel.warnungen.first?.ueberschrift, stand: anzeige.vorhersage.abgerufenAm)
    }
}
