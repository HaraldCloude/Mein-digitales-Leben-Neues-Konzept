// Mein Wetter – Kacheln der Wetterseite (Mein Wetter 2.0, Etappe W1, Konzept Bereich 1).
// Welche Kacheln sichtbar sind und in welcher Reihenfolge, legt der Nutzer fest.
// Gespeichert in den Einstellungen dieses Geräts (UserDefaults), nicht in iCloud.

import Foundation
import Observation

enum WetterKachel: String, CaseIterable, Identifiable, Sendable {
    case naechsteStunde
    case radar
    case garten
    case sport
    case stuendlich
    case verlauf
    case tage
    case wind
    case luft
    case sonne
    case himmel
    case polarlicht
    case pollen
    case luftqualitaet
    case archiv
    case modelle

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .naechsteStunde: "Nächste Stunde"
        case .garten: "Garten heute"
        case .sport: "Sportwetter"
        case .stuendlich: "Stündlich"
        case .verlauf: "Verlauf"
        case .tage: "7 Tage"
        case .wind: "Wind"
        case .luft: "Luft"
        case .sonne: "Sonnenschein"
        case .himmel: "Sonne und Mond"
        case .polarlicht: "Polarlicht"
        case .pollen: "Pollenflug"
        case .luftqualitaet: "Luftqualität und UV"
        case .archiv: "Archiv und Statistik"
        case .modelle: "Modellvergleich"
        case .radar: "Regenradar und Warnkarte"
        }
    }

    var beschreibung: String {
        switch self {
        case .naechsteStunde: "Regen in der nächsten Stunde"
        case .garten: "Gießen und Frost, nur bei Orten mit der Rolle „Garten“"
        case .sport: "Beste Zeiten für Radfahren und Wandern"
        case .stuendlich: "Symbol und Temperatur je Stunde"
        case .verlauf: "Diagramme für Temperatur, Regen und Wind"
        case .tage: "Vorhersage für 7 Tage"
        case .wind: "Wind, Böen und Richtung"
        case .luft: "Feuchte, Taupunkt, Luftdruck, Sicht, Wolken"
        case .sonne: "Sonnenstunden heute und morgen"
        case .himmel: "Auf- und Untergang, Dämmerung, Mondphase"
        case .polarlicht: "Aussicht für drei Nächte, nur bei Orten nördlich des 60. Breitengrads (NOAA)"
        case .pollen: "Pollenbelastung heute bis übermorgen (DWD)"
        case .luftqualitaet: "Feinstaub, Ozon, Stickstoffdioxid, UV-Index (Open-Meteo)"
        case .archiv: "Gemessene Werte, Monat und Jahr, Vergleich mit dem Vorjahr"
        case .modelle: "Temperatur und Regen von vier Wettermodellen, wie sicher die Vorhersage ist (Open-Meteo)"
        case .radar: "Regen der letzten Stunde und der nächsten zwei Stunden auf der Karte, amtliche Warngebiete (DWD)"
        }
    }

    var symbol: String {
        switch self {
        case .naechsteStunde: "umbrella"
        case .garten: "leaf"
        case .sport: "figure.outdoor.cycle"
        case .stuendlich: "clock"
        case .verlauf: "chart.xyaxis.line"
        case .tage: "calendar"
        case .wind: "wind"
        case .luft: "humidity"
        case .sonne: "sun.max"
        case .himmel: "sunrise"
        case .polarlicht: "moon.stars"
        case .pollen: "allergens"
        case .luftqualitaet: "aqi.medium"
        case .archiv: "archivebox"
        case .modelle: "chart.line.uptrend.xyaxis"
        case .radar: "map"
        }
    }
}

/// Reihenfolge und Sichtbarkeit der Kacheln.
struct KachelAuswahl: Equatable, Sendable {
    /// Alle Kacheln in der gewählten Reihenfolge.
    var reihenfolge: [WetterKachel]
    var ausgeblendet: Set<WetterKachel>

    static let standard = KachelAuswahl(reihenfolge: WetterKachel.allCases, ausgeblendet: [])

    var sichtbar: [WetterKachel] { reihenfolge.filter { !ausgeblendet.contains($0) } }

    func istSichtbar(_ kachel: WetterKachel) -> Bool { !ausgeblendet.contains(kachel) }

    mutating func setze(_ kachel: WetterKachel, sichtbar: Bool) {
        if sichtbar { ausgeblendet.remove(kachel) } else { ausgeblendet.insert(kachel) }
    }

    mutating func verschiebe(von quellen: IndexSet, nach ziel: Int) {
        reihenfolge.move(fromOffsets: quellen, toOffset: ziel)
    }

    /// Gespeicherte Form: „stuendlich,-wind,tage“ – ein Minus heißt ausgeblendet.
    var text: String {
        reihenfolge.map { (ausgeblendet.contains($0) ? "-" : "") + $0.rawValue }.joined(separator: ",")
    }

    /// Liest die gespeicherte Form. Unbekannte Namen werden übergangen, neue Kacheln (aus späteren Versionen)
    /// kommen sichtbar ans Ende.
    init(text: String) {
        var reihenfolge: [WetterKachel] = []
        var ausgeblendet: Set<WetterKachel> = []
        for teil in text.split(separator: ",") {
            let versteckt = teil.hasPrefix("-")
            guard let kachel = WetterKachel(rawValue: String(versteckt ? teil.dropFirst() : teil)),
                  !reihenfolge.contains(kachel) else { continue }
            reihenfolge.append(kachel)
            if versteckt { ausgeblendet.insert(kachel) }
        }
        reihenfolge += WetterKachel.allCases.filter { !reihenfolge.contains($0) }
        self.init(reihenfolge: reihenfolge, ausgeblendet: ausgeblendet)
    }

    init(reihenfolge: [WetterKachel], ausgeblendet: Set<WetterKachel>) {
        self.reihenfolge = reihenfolge
        self.ausgeblendet = ausgeblendet
    }
}

/// Hält die Kachel-Auswahl und speichert jede Änderung sofort.
@MainActor
@Observable
final class KachelEinstellungen {
    static let schluessel = "wetterKacheln"

    @ObservationIgnored private let speicher: UserDefaults

    var auswahl: KachelAuswahl {
        didSet { speicher.set(auswahl.text, forKey: Self.schluessel) }
    }

    init(speicher: UserDefaults) {
        self.speicher = speicher
        auswahl = speicher.string(forKey: Self.schluessel).map(KachelAuswahl.init(text:)) ?? .standard
    }

    func zuruecksetzen() { auswahl = .standard }
}
