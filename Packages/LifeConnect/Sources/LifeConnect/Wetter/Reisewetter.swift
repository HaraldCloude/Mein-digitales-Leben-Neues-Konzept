// LifeConnect – Reisewetter für Orte weltweit (Mein Wetter 2.0, Etappe W6, Konzept Bereich 6, O19).
// Quelle: Open-Meteo (CC BY 4.0, freie Nutzung nur nicht-kommerziell). Vorhersage bis 16 Tage,
// für spätere Tage der Durchschnitt derselben Kalendertage aus den letzten drei Jahren (ERA5-Archiv).
// Hinaus geht nur die auf etwa 1 km gerundete Koordinate und der Zeitraum.

import Foundation

public struct Reisetag: Equatable, Sendable, Identifiable {
    public enum Art: Equatable, Sendable {
        case vorhersage
        /// Mittel aus so vielen Vorjahren.
        case durchschnitt(jahre: Int)
    }

    /// Kalendertag am Reiseort, „yyyy-MM-dd“.
    public var tag: String
    public var hoechst: Double?
    public var tiefst: Double?
    public var regen: Double?
    public var regenwahrscheinlichkeit: Int?
    public var symbol: Wettersymbol?
    public var art: Art
    public var id: String { tag }

    public init(tag: String, hoechst: Double?, tiefst: Double?, regen: Double?, regenwahrscheinlichkeit: Int?,
                symbol: Wettersymbol?, art: Art) {
        self.tag = tag
        self.hoechst = hoechst
        self.tiefst = tiefst
        self.regen = regen
        self.regenwahrscheinlichkeit = regenwahrscheinlichkeit
        self.symbol = symbol
        self.art = art
    }
}

public protocol Reiseanbieter: Sendable {
    /// Alle Tage von `von` bis `bis` (beide eingeschlossen, Kalendertage nach `kalender`).
    func reisewetter(fuer koordinate: Koordinate, von: Date, bis: Date, kalender: Calendar) async throws(WetterFehler) -> [Reisetag]
}

public struct OpenMeteoReiseAnbieter: Reiseanbieter {
    public static let vorhersageTage = 16
    public static let vergleichsjahre = 3
    public static let quelle = "Open-Meteo.com (CC BY 4.0); nach 16 Tagen Durchschnitt der letzten drei Jahre (ERA5)"

    private let vorhersageBasis: URL
    private let archivBasis: URL
    private let abruf: Datenabruf
    private let jetzt: @Sendable () -> Date

    public init(vorhersageBasis: URL = URL(string: "https://api.open-meteo.com/v1/forecast")!,
                archivBasis: URL = URL(string: "https://archive-api.open-meteo.com/v1/archive")!,
                abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) },
                jetzt: @escaping @Sendable () -> Date = { Date() }) {
        self.vorhersageBasis = vorhersageBasis
        self.archivBasis = archivBasis
        self.abruf = abruf
        self.jetzt = jetzt
    }

    public static func tagText(_ datum: Date, kalender: Calendar) -> String {
        let t = kalender.dateComponents([.year, .month, .day], from: datum)
        return String(format: "%04d-%02d-%02d", t.year!, t.month!, t.day!)
    }

    public func reisewetter(fuer koordinate: Koordinate, von: Date, bis: Date, kalender: Calendar) async throws(WetterFehler) -> [Reisetag] {
        let ort = koordinate.gerundet
        let anfang = kalender.startOfDay(for: von)
        let ende = kalender.startOfDay(for: max(von, bis))
        let heute = kalender.startOfDay(for: jetzt())
        let letzterVorhersagetag = kalender.date(byAdding: .day, value: Self.vorhersageTage - 1, to: heute)!
        var ergebnis: [String: Reisetag] = [:]

        // 1. Vorhersage für den Teil, der in die nächsten 16 Tage fällt.
        let vAnfang = max(anfang, heute)
        let vEnde = min(ende, letzterVorhersagetag)
        if vAnfang <= vEnde {
            let daten = try await laden(vorhersageBasis, ort: ort, von: vAnfang, bis: vEnde, kalender: kalender,
                                        werte: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max")
            for tag in try lesen(daten, art: .vorhersage) { ergebnis[tag.tag] = tag }
        }

        // 2. Durchschnitt der Vorjahre für die übrigen Tage.
        var fehlend: [Date] = []
        var tag = anfang
        while tag <= ende {
            if ergebnis[Self.tagText(tag, kalender: kalender)] == nil { fehlend.append(tag) }
            tag = kalender.date(byAdding: .day, value: 1, to: tag)!
        }
        if let erster = fehlend.first, let letzter = fehlend.last {
            var jeTag: [String: [Reisetag]] = [:]
            for jahre in 1...Self.vergleichsjahre {
                let a = kalender.date(byAdding: .year, value: -jahre, to: erster)!
                let b = kalender.date(byAdding: .year, value: -jahre, to: letzter)!
                // Das Archiv reicht nur bis vor wenigen Tagen; ein Jahr in der Zukunft gibt es dort nicht.
                guard b < heute else { continue }
                let daten = try await laden(archivBasis, ort: ort, von: a, bis: b, kalender: kalender,
                                            werte: "temperature_2m_max,temperature_2m_min,precipitation_sum")
                for alt in try lesen(daten, art: .durchschnitt(jahre: 1)) {
                    // Auf das Reisejahr zurückrechnen (Tag im Reisejahr).
                    guard let datum = Self.datum(alt.tag, kalender: kalender),
                          let neu = kalender.date(byAdding: .year, value: jahre, to: datum) else { continue }
                    jeTag[Self.tagText(neu, kalender: kalender), default: []].append(alt)
                }
            }
            for datum in fehlend {
                let schluessel = Self.tagText(datum, kalender: kalender)
                let werte = jeTag[schluessel] ?? []
                func mittel(_ liste: [Double]) -> Double? { liste.isEmpty ? nil : liste.reduce(0, +) / Double(liste.count) }
                ergebnis[schluessel] = Reisetag(tag: schluessel, hoechst: mittel(werte.compactMap(\.hoechst)),
                                                tiefst: mittel(werte.compactMap(\.tiefst)), regen: mittel(werte.compactMap(\.regen)),
                                                regenwahrscheinlichkeit: nil, symbol: nil, art: .durchschnitt(jahre: werte.count))
            }
        }
        return ergebnis.values.sorted { $0.tag < $1.tag }
    }

    public static func datum(_ text: String, kalender: Calendar) -> Date? {
        let teile = text.split(separator: "-").compactMap { Int($0) }
        guard teile.count == 3 else { return nil }
        return kalender.date(from: DateComponents(year: teile[0], month: teile[1], day: teile[2]))
    }

    private func laden(_ basis: URL, ort: Koordinate, von: Date, bis: Date, kalender: Calendar, werte: String) async throws(WetterFehler) -> Data {
        var teile = URLComponents(url: basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "latitude", value: String(ort.breitengrad)),
            URLQueryItem(name: "longitude", value: String(ort.laengengrad)),
            URLQueryItem(name: "daily", value: werte),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "start_date", value: Self.tagText(von, kalender: kalender)),
            URLQueryItem(name: "end_date", value: Self.tagText(bis, kalender: kalender)),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 30
        return try await Netz.laden(anfrage, mit: abruf)
    }

    private func lesen(_ daten: Data, art: Reisetag.Art) throws(WetterFehler) -> [Reisetag] {
        do { return try Self.lesen(daten, art: art) } catch { throw .antwortUnlesbar }
    }

    static func lesen(_ daten: Data, art: Reisetag.Art) throws -> [Reisetag] {
        struct Antwort: Decodable {
            struct Tage: Decodable {
                let time: [String]
                let weather_code: [Int?]?
                let temperature_2m_max: [Double?]?
                let temperature_2m_min: [Double?]?
                let precipitation_sum: [Double?]?
                let precipitation_probability_max: [Int?]?
            }
            let daily: Tage
        }
        let t = try JSONDecoder().decode(Antwort.self, from: daten).daily
        func wert<T>(_ liste: [T?]?, _ i: Int) -> T? { liste.flatMap { $0.indices.contains(i) ? $0[i] : nil } }
        return t.time.indices.map { i in
            Reisetag(tag: t.time[i], hoechst: wert(t.temperature_2m_max, i), tiefst: wert(t.temperature_2m_min, i),
                     regen: wert(t.precipitation_sum, i), regenwahrscheinlichkeit: wert(t.precipitation_probability_max, i),
                     symbol: wert(t.weather_code, i).map(Self.symbol(wmo:)), art: art)
        }
    }

    /// WMO-Wettercode (Open-Meteo) in das Symbol der App.
    public static func symbol(wmo code: Int) -> Wettersymbol {
        switch code {
        case 0, 1: .klarTag
        case 2: .teilsBewoelktTag
        case 3: .bewoelkt
        case 45, 48: .nebel
        case 51...57, 61...65, 80...82: .regen
        case 66, 67: .schneeregen
        case 71...77, 85, 86: .schnee
        case 95: .gewitter
        case 96, 99: .hagel
        default: .unbekannt
        }
    }
}
