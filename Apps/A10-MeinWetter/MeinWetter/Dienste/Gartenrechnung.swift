// Mein Wetter – Gartenwetter: Verdunstung, Wasserbilanz, Frost (Mein Wetter 2.0, Etappe W3, Konzept Bereich 5).
//
// Alles wird auf dem Gerät aus den Bright-Sky-Werten berechnet, es gibt keine weitere Quelle (D092).
// - Verdunstung (Gras-Referenzverdunstung ET₀) nach FAO-56 Penman-Monteith, Tageswerte.
//   Fehlt die Sonneneinstrahlung, wird nach Hargreaves geschätzt (nur aus Temperatur).
// - 1 mm Wasser entspricht 1 Liter je Quadratmeter.

import Foundation
import LifeConnect

enum Gartenrechnung {
    // MARK: - Verdunstung

    /// Sättigungsdampfdruck in kPa bei T °C (FAO-56, Gl. 11).
    static func saettigungsdruck(_ t: Double) -> Double { 0.6108 * exp(17.27 * t / (t + 237.3)) }

    /// Strahlung am Rand der Atmosphäre in MJ/m² am Tag (FAO-56, Gl. 21).
    static func strahlungObenAuf(breite: Double, tagImJahr: Int) -> Double {
        let phi = breite * .pi / 180
        let j = Double(tagImJahr)
        let dr = 1 + 0.033 * cos(2 * .pi * j / 365)
        let delta = 0.409 * sin(2 * .pi * j / 365 - 1.39)
        let ws = acos(min(1, max(-1, -tan(phi) * tan(delta))))
        return 24 * 60 / .pi * 0.0820 * dr * (ws * sin(phi) * sin(delta) + cos(phi) * cos(delta) * sin(ws))
    }

    /// Tägliche Referenzverdunstung in mm nach FAO-56 Penman-Monteith (Gl. 6).
    /// - Parameters:
    ///   - ea: tatsächlicher Dampfdruck in kPa; rs: Einstrahlung in MJ/m²; u2: Wind in 2 m Höhe in m/s; druck in kPa.
    static func verdunstung(tmax: Double, tmin: Double, ea: Double, rs: Double, u2: Double,
                            breite: Double, tagImJahr: Int, druck: Double = 101.3) -> Double {
        let tmittel = (tmax + tmin) / 2
        let es = (saettigungsdruck(tmax) + saettigungsdruck(tmin)) / 2
        let steigung = 4098 * saettigungsdruck(tmittel) / pow(tmittel + 237.3, 2)
        let gamma = 0.665e-3 * druck
        let ra = strahlungObenAuf(breite: breite, tagImJahr: tagImJahr)
        let rso = 0.75 * ra
        let rns = 0.77 * rs
        let sigma = 4.903e-9
        let verhaeltnis = rso > 0 ? min(1, rs / rso) : 0.5
        let rnl = sigma * (pow(tmax + 273.16, 4) + pow(tmin + 273.16, 4)) / 2
            * (0.34 - 0.14 * sqrt(max(ea, 0))) * (1.35 * verhaeltnis - 0.35)
        let rn = rns - rnl
        let zaehler = 0.408 * steigung * rn + gamma * 900 / (tmittel + 273) * u2 * max(es - ea, 0)
        return max(0, zaehler / (steigung + gamma * (1 + 0.34 * u2)))
    }

    /// Schätzung nach Hargreaves (FAO-56, Gl. 52), wenn die Einstrahlung fehlt.
    static func verdunstungNachHargreaves(tmax: Double, tmin: Double, breite: Double, tagImJahr: Int) -> Double {
        let ra = strahlungObenAuf(breite: breite, tagImJahr: tagImJahr)
        return max(0, 0.0023 * ((tmax + tmin) / 2 + 17.8) * sqrt(max(tmax - tmin, 0)) * 0.408 * ra)
    }

    /// Verdunstung eines Kalendertages aus den Stundenwerten; `nil`, wenn zu wenige Stunden da sind.
    static func verdunstung(stunden: [Wetterstunde], am datum: Date, breite: Double, kalender: Calendar) -> Double? {
        let tag = stunden.filter { kalender.isDate($0.zeit, inSameDayAs: datum) }
        let temperaturen = tag.compactMap(\.temperatur)
        guard temperaturen.count >= 18, let tmax = temperaturen.max(), let tmin = temperaturen.min() else { return nil }
        let tagImJahr = kalender.ordinality(of: .day, in: .year, for: datum) ?? 1

        let taupunkte = tag.compactMap { $0.details?.taupunkt }
        let feuchten = tag.compactMap { s in s.details?.luftfeuchte.flatMap { rh in s.temperatur.map { saettigungsdruck($0) * Double(rh) / 100 } } }
        let ea: Double = if taupunkte.count >= 12 {
            taupunkte.map(saettigungsdruck).reduce(0, +) / Double(taupunkte.count)
        } else if feuchten.count >= 12 {
            feuchten.reduce(0, +) / Double(feuchten.count)
        } else {
            saettigungsdruck(tmin)
        }
        let einstrahlung = tag.compactMap { $0.details?.einstrahlung }
        guard einstrahlung.count >= 18 else {
            return verdunstungNachHargreaves(tmax: tmax, tmin: tmin, breite: breite, tagImJahr: tagImJahr)
        }
        let rs = einstrahlung.reduce(0, +) * 3.6   // kWh/m² → MJ/m²
        let winde = tag.compactMap { $0.details?.windgeschwindigkeit }
        // Wind wird in 10 m Höhe gemessen; umgerechnet auf 2 m (FAO-56, Gl. 47: Faktor 0,748).
        let u2 = winde.isEmpty ? 2 : winde.reduce(0, +) / Double(winde.count) / 3.6 * 0.748
        let drucke = tag.compactMap { $0.details?.luftdruck }
        let druck = drucke.isEmpty ? 101.3 : drucke.reduce(0, +) / Double(drucke.count) / 10
        return verdunstung(tmax: tmax, tmin: tmin, ea: ea, rs: rs, u2: u2, breite: breite, tagImJahr: tagImJahr, druck: druck)
    }

    // MARK: - Wasserbilanz

    struct Giessempfehlung: Equatable {
        /// Regen und Verdunstung der letzten 3 Tage, dann von heute und morgen, in mm.
        var regenVorher: Double
        var verdunstungVorher: Double
        var regenErwartet: Double
        var verdunstungErwartet: Double
        /// Liter je m², die heute gegossen werden sollten (0 = nicht gießen).
        var menge: Int

        var fehlbetrag: Double { verdunstungVorher + verdunstungErwartet - regenVorher - regenErwartet }

        var text: String { menge > 0 ? "Heute gießen: etwa \(menge) l/m²" : "Heute nicht gießen" }

        var begruendung: String {
            if menge > 0 { return "Es verdunstet mehr Wasser, als Regen fällt." }
            if regenErwartet >= 2 { return "Es kommt genug Regen." }
            return "Der Boden hat genug Wasser."
        }
    }

    /// Ab diesem Fehlbetrag (mm) lohnt sich Gießen; gegossen wird in Schritten von 5 l/m², höchstens 25 l/m².
    static let giessenAb = 5.0

    /// Einfache Wasserbilanz über 5 Tage: 3 vergangene Tage, heute und morgen.
    static func giessempfehlung(stunden: [Wetterstunde], heute: Date, breite: Double, kalender: Calendar) -> Giessempfehlung? {
        let start = kalender.startOfDay(for: heute)
        let vorher = (-3 ... -1).compactMap { kalender.date(byAdding: .day, value: $0, to: start) }
        let danach = (0...1).compactMap { kalender.date(byAdding: .day, value: $0, to: start) }
        func summe(_ tage: [Date], _ wert: (Date) -> Double?) -> Double? {
            let werte = tage.map(wert)
            guard werte.allSatisfy({ $0 != nil }) else { return nil }
            return werte.compactMap { $0 }.reduce(0, +)
        }
        let regen: (Date) -> Double? = { tag in
            let werte = stunden.filter { kalender.isDate($0.zeit, inSameDayAs: tag) }.compactMap { $0.details?.niederschlag }
            return werte.count >= 18 ? werte.reduce(0, +) : nil
        }
        let verdunstet: (Date) -> Double? = { verdunstung(stunden: stunden, am: $0, breite: breite, kalender: kalender) }
        guard let rv = summe(vorher, regen), let vv = summe(vorher, verdunstet),
              let re = summe(danach, regen), let ve = summe(danach, verdunstet) else { return nil }
        var empfehlung = Giessempfehlung(regenVorher: rv, verdunstungVorher: vv, regenErwartet: re, verdunstungErwartet: ve, menge: 0)
        let fehlt = empfehlung.fehlbetrag
        if fehlt >= giessenAb { empfehlung.menge = min(25, Int((fehlt / 5).rounded()) * 5) }
        return empfehlung
    }

    // MARK: - Frost

    enum Frost: Equatable {
        case keiner
        /// Lufttemperatur über 0 °C, am Boden aber Frost möglich.
        case bodenfrost(tiefstwert: Double)
        case frost(tiefstwert: Double)

        var text: String {
            switch self {
            case .keiner: "Kein Frost erwartet"
            case .bodenfrost(let t): "Bodenfrost möglich (Luft bis \(Anzeige.temperatur(t)))"
            case .frost(let t): "Frost bis \(Anzeige.temperatur(t))"
            }
        }
    }

    /// Frost von jetzt bis morgen 10 Uhr. Bodenfrost (Annahme, D092): Luft höchstens 3 °C und Taupunkt unter 0 °C.
    static func frost(stunden: [Wetterstunde], jetzt: Date, kalender: Calendar) -> Frost? {
        guard let morgen = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: jetzt)),
              let bis = kalender.date(bySettingHour: 10, minute: 0, second: 0, of: morgen) else { return nil }
        let nacht = stunden.filter { $0.zeit >= jetzt.addingTimeInterval(-3600) && $0.zeit <= bis }
        guard let tiefst = nacht.compactMap(\.temperatur).min() else { return nil }
        if tiefst <= 0 { return .frost(tiefstwert: tiefst) }
        let kaltUndTrocken = nacht.contains { ($0.temperatur ?? 99) <= 3 && ($0.details?.taupunkt ?? 99) < 0 }
        return kaltUndTrocken ? .bodenfrost(tiefstwert: tiefst) : .keiner
    }
}
