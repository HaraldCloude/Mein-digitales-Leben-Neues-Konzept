// Mein Wetter – Sportarten mit änderbaren Grenzwerten (Mein Wetter 2.0, Etappe W3, Konzept Bereich 7, Antwort S1).
// Gespeichert in den Einstellungen dieses Geräts; später nutzt Mein Sport dieselben Fenster.

import Foundation
import Observation

enum Sportart: String, CaseIterable, Codable, Identifiable, Sendable {
    case radfahren, wandern

    var id: String { rawValue }

    var name: String {
        switch self {
        case .radfahren: "Radfahren"
        case .wandern: "Wandern"
        }
    }

    var symbol: String {
        switch self {
        case .radfahren: "bicycle"
        case .wandern: "figure.hiking"
        }
    }

    /// Vorschlag von Claude (D092); jeder Wert ist in den Einstellungen änderbar.
    var standard: Grenzwerte {
        switch self {
        case .radfahren: Grenzwerte(temperaturMin: 5, temperaturMax: 28, windMax: 25, boeenMax: 45, regenMax: 30, dauer: 2)
        case .wandern: Grenzwerte(temperaturMin: 0, temperaturMax: 26, windMax: 35, boeenMax: 60, regenMax: 30, dauer: 3)
        }
    }
}

struct Grenzwerte: Codable, Equatable, Sendable {
    /// Temperatur in °C.
    var temperaturMin: Int
    var temperaturMax: Int
    /// Mittlerer Wind und Böen in km/h.
    var windMax: Int
    var boeenMax: Int
    /// Höchste Regenwahrscheinlichkeit in Prozent.
    var regenMax: Int
    /// Länge des Fensters in Stunden.
    var dauer: Int
    /// Nur zwischen Sonnenauf- und -untergang.
    var nurBeiTageslicht: Bool = true
}

@MainActor
@Observable
final class SportEinstellungen {
    static let schluessel = "sportGrenzwerte"
    @ObservationIgnored private let speicher: UserDefaults

    private(set) var grenzwerte: [Sportart: Grenzwerte]

    init(speicher: UserDefaults) {
        self.speicher = speicher
        let gespeichert = speicher.data(forKey: Self.schluessel)
            .flatMap { try? JSONDecoder().decode([String: Grenzwerte].self, from: $0) } ?? [:]
        grenzwerte = Dictionary(uniqueKeysWithValues: Sportart.allCases.map { ($0, gespeichert[$0.rawValue] ?? $0.standard) })
    }

    func werte(_ sport: Sportart) -> Grenzwerte { grenzwerte[sport] ?? sport.standard }

    func setze(_ werte: Grenzwerte, fuer sport: Sportart) {
        grenzwerte[sport] = werte
        sichern()
    }

    func zuruecksetzen(_ sport: Sportart) { setze(sport.standard, fuer: sport) }

    private func sichern() {
        let text = Dictionary(uniqueKeysWithValues: grenzwerte.map { ($0.key.rawValue, $0.value) })
        speicher.set(try? JSONEncoder().encode(text), forKey: Self.schluessel)
    }
}
