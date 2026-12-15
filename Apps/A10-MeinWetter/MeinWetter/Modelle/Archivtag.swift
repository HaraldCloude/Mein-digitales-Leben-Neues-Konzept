// Mein Wetter – ein Tag im eigenen Wetterarchiv (Mein Wetter 2.0, Etappe W4, Konzept Bereich 9).
// Gemessene Tageswerte eines gespeicherten Ortes, nur auf dem Gerät (eigener Speicher „Archiv“).

import Foundation
import SwiftData

@Model
final class Archivtag {
    /// „<Ort-Kennung>|2026-12-13“, damit jeder Tag je Ort nur einmal vorkommt.
    @Attribute(.unique) var schluessel: String
    var ort: UUID
    /// Tagesbeginn (Ortszeit des Geräts).
    var tag: Date
    var hoechst: Double?
    var tiefst: Double?
    var mittel: Double?
    /// Niederschlag in mm, Sonnenschein in Stunden, stärkste Böe in km/h.
    var regen: Double?
    var sonne: Double?
    var boee: Double?
    /// Anzahl der Stunden mit Messwerten (24 = vollständig).
    var stunden: Int

    init(ort: UUID, werte: Tageswert) {
        self.schluessel = Self.schluessel(ort: ort, tag: werte.tag)
        self.ort = ort
        self.tag = werte.tag
        self.stunden = werte.stunden
        uebernehmen(werte)
    }

    func uebernehmen(_ werte: Tageswert) {
        hoechst = werte.hoechst
        tiefst = werte.tiefst
        mittel = werte.mittel
        regen = werte.regen
        sonne = werte.sonne
        boee = werte.boee
        stunden = werte.stunden
    }

    var werte: Tageswert {
        Tageswert(tag: tag, hoechst: hoechst, tiefst: tiefst, mittel: mittel, regen: regen, sonne: sonne, boee: boee, stunden: stunden)
    }

    static func schluessel(ort: UUID, tag: Date) -> String {
        let teile = Calendar(identifier: .gregorian).dateComponents(in: .current, from: tag)
        return String(format: "%@|%04d-%02d-%02d", ort.uuidString, teile.year ?? 0, teile.month ?? 0, teile.day ?? 0)
    }
}

/// Tageswerte als einfacher Wert (für Rechnung, Tests, Export und Sicherung).
struct Tageswert: Codable, Equatable, Sendable {
    var tag: Date
    var hoechst: Double?
    var tiefst: Double?
    var mittel: Double?
    var regen: Double?
    var sonne: Double?
    var boee: Double?
    var stunden: Int
}
