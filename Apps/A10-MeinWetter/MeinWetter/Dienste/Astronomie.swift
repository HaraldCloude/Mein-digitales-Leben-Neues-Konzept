// Mein Wetter – Sonne und Mond, auf dem Gerät berechnet (Mein Wetter 2.0, Etappe W2, Konzept Bereich 8).
// Keine Abfrage nach außen. Genauigkeit: etwa ±2 Minuten für Sonnenauf- und -untergang, ±½ Tag für die Mondphase.
//
// Sonne: „Sunrise equation“ (Näherung des Astronomical Almanac, wie bei NOAA), Höhe −0,833° für Auf-/Untergang
// (Lichtbrechung und Sonnenradius), −6° für die bürgerliche Dämmerung.
// Mond: Alter seit einem bekannten Neumond (6.1.2000) über den mittleren synodischen Monat.

import Foundation
import LifeConnect

enum Astronomie {
    // MARK: - Sonne

    struct Sonnentag: Equatable {
        /// `nil`, wenn die Sonne an diesem Tag nicht auf- bzw. untergeht (Polartag oder Polarnacht).
        var aufgang: Date?
        var untergang: Date?
        /// Beginn der bürgerlichen Morgendämmerung und Ende der Abenddämmerung.
        var daemmerungBeginn: Date?
        var daemmerungEnde: Date?
        /// Höchster Sonnenstand (Mittag).
        var hoechststand: Date

        /// Zeit zwischen Auf- und Untergang.
        var tageslaenge: TimeInterval? {
            guard let aufgang, let untergang else { return nil }
            return untergang.timeIntervalSince(aufgang)
        }
    }

    /// Sonnenzeiten für den Kalendertag von `datum` am Ort `koordinate`.
    static func sonne(am datum: Date, koordinate: Koordinate, kalender: Calendar) -> Sonnentag {
        // Mittag des Kalendertages, damit der richtige Sonnentag gewählt wird.
        let mittag = kalender.date(bySettingHour: 12, minute: 0, second: 0, of: datum) ?? datum
        let n = (julianischesDatum(mittag) - 2451545.0 + 0.0008).rounded()
        let jStern = n - koordinate.laengengrad / 360
        let m = normiert(357.5291 + 0.98560028 * jStern)
        let c = 1.9148 * sinG(m) + 0.02 * sinG(2 * m) + 0.0003 * sinG(3 * m)
        let lambda = normiert(m + c + 180 + 102.9372)
        let transit = 2451545.0 + jStern + 0.0053 * sinG(m) - 0.0069 * sinG(2 * lambda)
        let sinDelta = sinG(lambda) * sinG(23.4397)
        let delta = asin(sinDelta) * 180 / .pi

        func zeiten(hoehe: Double) -> (Date?, Date?) {
            let phi = koordinate.breitengrad
            let cosOmega = (sinG(hoehe) - sinG(phi) * sinDelta) / (cosG(phi) * cosG(delta))
            guard (-1...1).contains(cosOmega) else { return (nil, nil) }
            let omega = acos(cosOmega) * 180 / .pi
            return (zeitpunkt(julianisch: transit - omega / 360), zeitpunkt(julianisch: transit + omega / 360))
        }
        let (auf, unter) = zeiten(hoehe: -0.833)
        let (daemmerung1, daemmerung2) = zeiten(hoehe: -6)
        return Sonnentag(aufgang: auf, untergang: unter, daemmerungBeginn: daemmerung1, daemmerungEnde: daemmerung2,
                         hoechststand: zeitpunkt(julianisch: transit))
    }

    // MARK: - Mond

    static let synodischerMonat = 29.530588853
    /// Bekannter Neumond: 6.1.2000, 18:14 UTC (julianisches Datum).
    private static let bezugsNeumond = 2451550.26

    enum Mondphase: Int, CaseIterable {
        case neumond, zunehmendeSichel, erstesViertel, zunehmenderMond, vollmond, abnehmenderMond, letztesViertel, abnehmendeSichel

        var bezeichnung: String {
            switch self {
            case .neumond: "Neumond"
            case .zunehmendeSichel: "Zunehmende Sichel"
            case .erstesViertel: "Erstes Viertel"
            case .zunehmenderMond: "Zunehmender Mond"
            case .vollmond: "Vollmond"
            case .abnehmenderMond: "Abnehmender Mond"
            case .letztesViertel: "Letztes Viertel"
            case .abnehmendeSichel: "Abnehmende Sichel"
            }
        }

        var symbol: String {
            switch self {
            case .neumond: "moonphase.new.moon"
            case .zunehmendeSichel: "moonphase.waxing.crescent"
            case .erstesViertel: "moonphase.first.quarter"
            case .zunehmenderMond: "moonphase.waxing.gibbous"
            case .vollmond: "moonphase.full.moon"
            case .abnehmenderMond: "moonphase.waning.gibbous"
            case .letztesViertel: "moonphase.last.quarter"
            case .abnehmendeSichel: "moonphase.waning.crescent"
            }
        }
    }

    struct Mond: Equatable {
        /// Tage seit dem letzten Neumond (0 bis 29,5).
        var alter: Double
        /// Beleuchteter Teil der Mondscheibe, 0 bis 1.
        var beleuchtung: Double
        var phase: Mondphase
        var naechsterVollmond: Date
        var naechsterNeumond: Date
    }

    static func mond(am datum: Date) -> Mond {
        let jd = julianischesDatum(datum)
        let alter = (jd - bezugsNeumond).truncatingRemainder(dividingBy: synodischerMonat)
        let a = alter < 0 ? alter + synodischerMonat : alter
        let beleuchtung = (1 - cos(2 * .pi * a / synodischerMonat)) / 2
        // Acht gleich lange Abschnitte, mit dem Neumond in der Mitte des ersten.
        let abschnitt = Int(((a / synodischerMonat) * 8 + 0.5).rounded(.down)) % 8
        let halb = synodischerMonat / 2
        let bisVoll = a < halb ? halb - a : synodischerMonat - a + halb
        let bisNeu = synodischerMonat - a
        return Mond(alter: a, beleuchtung: beleuchtung, phase: Mondphase(rawValue: abschnitt)!,
                    naechsterVollmond: datum.addingTimeInterval(bisVoll * 86400),
                    naechsterNeumond: datum.addingTimeInterval(bisNeu * 86400))
    }

    // MARK: - Hilfen

    static func julianischesDatum(_ datum: Date) -> Double { datum.timeIntervalSince1970 / 86400 + 2440587.5 }
    private static func zeitpunkt(julianisch: Double) -> Date { Date(timeIntervalSince1970: (julianisch - 2440587.5) * 86400) }
    private static func normiert(_ grad: Double) -> Double {
        let r = grad.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }
    private static func sinG(_ grad: Double) -> Double { sin(grad * .pi / 180) }
    private static func cosG(_ grad: Double) -> Double { cos(grad * .pi / 180) }
}
