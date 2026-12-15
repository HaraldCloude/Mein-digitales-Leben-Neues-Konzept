// LifeTime – einheitliche Zeitangaben auf Deutsch für alle Apps (PACKAGES.md 9), Phase P11.
// Alle Angaben folgen der Zeitzone des Geräts; für Tests lassen sich Kalender und „jetzt“ vorgeben.

import Foundation

public struct Zeitangaben: Sendable {
    public var kalender: Calendar
    public var sprache: Locale

    /// Gerätekalender mit deutscher Sprache.
    public init(kalender: Calendar = .current, sprache: Locale = Locale(identifier: "de_DE")) {
        var k = kalender
        k.locale = sprache
        self.kalender = k
        self.sprache = sprache
    }

    // MARK: - Stand

    /// „Stand: gerade eben“, „Stand: vor 10 Min.“, „Stand: 09:41“ (heute) oder „Stand: 12.12., 09:41“.
    public func stand(_ zeit: Date, jetzt: Date = Date()) -> String {
        "Stand: " + seit(zeit, jetzt: jetzt)
    }

    /// Wie `stand`, ohne „Stand: “.
    public func seit(_ zeit: Date, jetzt: Date = Date()) -> String {
        let sekunden = jetzt.timeIntervalSince(zeit)
        if sekunden < 60 { return "gerade eben" }
        if sekunden < 3600 { return "vor \(Int(sekunden / 60)) Min." }
        if kalender.isDate(zeit, inSameDayAs: jetzt) { return uhrzeit(zeit) }
        return "\(datumKurz(zeit)), \(uhrzeit(zeit))"
    }

    // MARK: - Tage

    /// „Heute“, „Morgen“ oder der Wochentag („Dienstag“); weiter entfernt mit Datum („So. 20.12.“).
    public func tag(_ datum: Date, jetzt: Date = Date()) -> String {
        if kalender.isDate(datum, inSameDayAs: jetzt) { return "Heute" }
        let heute = kalender.startOfDay(for: jetzt)
        let tage = kalender.dateComponents([.day], from: heute, to: kalender.startOfDay(for: datum)).day ?? 0
        if tage == 1 { return "Morgen" }
        if (2...6).contains(tage) { return datum.formatted(stil.weekday(.wide)) }
        return "\(wochentagKurz(datum)) \(datumKurz(datum))"
    }

    // MARK: - Gültigkeit und Fälligkeit

    /// „bis Mo. 14.12., 10:00“; heute ohne Datum: „bis 10:00“.
    public func gueltigBis(_ ende: Date, jetzt: Date = Date()) -> String {
        "bis " + zeitpunkt(ende, jetzt: jetzt)
    }

    /// „18:00 bis Mo. 14.12., 10:00“; fehlt ein Ende, „ab …“; fehlt der Beginn, „bis …“.
    public func zeitraum(von: Date?, bis: Date?, jetzt: Date = Date()) -> String? {
        switch (von, bis) {
        case let (von?, bis?): "\(zeitpunkt(von, jetzt: jetzt)) bis \(zeitpunkt(bis, jetzt: jetzt))"
        case let (nil, bis?): gueltigBis(bis, jetzt: jetzt)
        case let (von?, nil): "ab \(zeitpunkt(von, jetzt: jetzt))"
        case (nil, nil): nil
        }
    }

    public enum Faelligkeit: Equatable, Sendable {
        case ueberfaellig, heute, spaeter

        public var text: String? {
            switch self {
            case .ueberfaellig: "überfällig"
            case .heute: "heute fällig"
            case .spaeter: nil
            }
        }
    }

    /// Fällig am Tag von `datum`: vorher überfällig, am selben Tag heute fällig.
    public func faelligkeit(_ datum: Date, jetzt: Date = Date()) -> Faelligkeit {
        let tag = kalender.startOfDay(for: datum)
        let heute = kalender.startOfDay(for: jetzt)
        if tag < heute { return .ueberfaellig }
        return tag == heute ? .heute : .spaeter
    }

    /// Für die Sicherungs-Erinnerung (D027): mehr als `tagen` Tage her.
    public func aelterAls(tagen: Int, _ datum: Date, jetzt: Date = Date()) -> Bool {
        guard let grenze = kalender.date(byAdding: .day, value: -tagen, to: jetzt) else { return false }
        return datum < grenze
    }

    // MARK: - Bausteine

    /// „09:41“
    public func uhrzeit(_ zeit: Date) -> String {
        zeit.formatted(stil.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    /// Kalenderwoche nach deutscher Regel (DIN/ISO 8601): Die Woche beginnt am Montag, KW 1 enthält den 4. Januar.
    public func kalenderwoche(_ datum: Date) -> Int {
        var iso = Calendar(identifier: .iso8601)
        iso.timeZone = kalender.timeZone
        return iso.component(.weekOfYear, from: datum)
    }

    /// „Dienstag“
    public func wochentag(_ datum: Date) -> String { datum.formatted(stil.weekday(.wide)) }

    /// „15. Dezember 2026“
    public func datumLang(_ datum: Date) -> String { datum.formatted(stil.day().month(.wide).year()) }

    /// „Dezember 2026“
    public func monatUndJahr(_ datum: Date) -> String { datum.formatted(stil.month(.wide).year()) }

    /// „12.12.“
    public func datumKurz(_ datum: Date) -> String {
        datum.formatted(stil.day(.twoDigits).month(.twoDigits))
    }

    /// „Mo.“ – feste deutsche Kürzel, unabhängig von der Systemversion.
    public func wochentagKurz(_ datum: Date) -> String {
        let kuerzel = ["So.", "Mo.", "Di.", "Mi.", "Do.", "Fr.", "Sa."]
        return kuerzel[(kalender.component(.weekday, from: datum) - 1) % 7]
    }

    private func zeitpunkt(_ zeit: Date, jetzt: Date) -> String {
        if kalender.isDate(zeit, inSameDayAs: jetzt) { return uhrzeit(zeit) }
        return "\(wochentagKurz(zeit)) \(datumKurz(zeit)), \(uhrzeit(zeit))"
    }

    private var stil: Date.FormatStyle {
        Date.FormatStyle(locale: sprache, calendar: kalender, timeZone: kalender.timeZone)
    }
}
