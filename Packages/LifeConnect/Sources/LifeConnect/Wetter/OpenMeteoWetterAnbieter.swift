// LifeConnect – Wetter für Orte, die Bright Sky nicht abdeckt (Mein Wetter 2.0, Etappe W6, O19).
// Bright Sky (DWD MOSMIX) reicht über viele Stationen weltweit; wo keine Station nahe genug ist,
// antwortet der Dienst mit 404. Dann springt Open-Meteo ein (CC BY 4.0, nur nicht-kommerziell).

import Foundation

public struct OpenMeteoWetterAnbieter: Wetteranbieter {
    public static let quelle = "Open-Meteo.com (CC BY 4.0), für Orte ohne nahe DWD-Station"
    private let basis: URL
    private let abruf: Datenabruf
    private let jetzt: @Sendable () -> Date

    public init(basis: URL = URL(string: "https://api.open-meteo.com/v1/forecast")!,
                abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) },
                jetzt: @escaping @Sendable () -> Date = { Date() }) {
        self.basis = basis
        self.abruf = abruf
        self.jetzt = jetzt
    }

    static let stundenWerte = "temperature_2m,weather_code,is_day,precipitation_probability,precipitation,wind_speed_10m,"
        + "wind_direction_10m,wind_gusts_10m,relative_humidity_2m,dew_point_2m,pressure_msl,visibility,cloud_cover,"
        + "sunshine_duration,shortwave_radiation"
    static let aktuellWerte = "temperature_2m,weather_code,is_day,precipitation,wind_speed_10m,wind_direction_10m,"
        + "wind_gusts_10m,relative_humidity_2m,pressure_msl,cloud_cover"

    public func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        let ort = koordinate.gerundet
        let ende = ab.addingTimeInterval(TimeInterval(max(tage, 1)) * 86_400)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "GMT")!
        var teile = URLComponents(url: basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "latitude", value: String(ort.breitengrad)),
            URLQueryItem(name: "longitude", value: String(ort.laengengrad)),
            URLQueryItem(name: "hourly", value: Self.stundenWerte),
            URLQueryItem(name: "current", value: Self.aktuellWerte),
            URLQueryItem(name: "timezone", value: "GMT"),
            URLQueryItem(name: "start_date", value: OpenMeteoReiseAnbieter.tagText(ab, kalender: utc)),
            URLQueryItem(name: "end_date", value: OpenMeteoReiseAnbieter.tagText(ende, kalender: utc)),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 20
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do {
            var vorhersage = try Self.lesen(daten, abgerufenAm: jetzt())
            vorhersage.stunden = vorhersage.stunden.filter { $0.zeit >= ab && $0.zeit < ende }
            return vorhersage
        } catch {
            throw .antwortUnlesbar
        }
    }

    static func symbol(wmo: Int?, tag: Bool) -> Wettersymbol {
        guard let wmo else { return .unbekannt }
        let s = OpenMeteoReiseAnbieter.symbol(wmo: wmo)
        guard !tag else { return s }
        switch s {
        case .klarTag: return .klarNacht
        case .teilsBewoelktTag: return .teilsBewoelktNacht
        default: return s
        }
    }

    static func lesen(_ daten: Data, abgerufenAm: Date) throws -> Wettervorhersage {
        struct Antwort: Decodable {
            struct Stunden: Decodable {
                let time: [String]
                let temperature_2m: [Double?]?
                let weather_code: [Int?]?
                let is_day: [Int?]?
                let precipitation_probability: [Int?]?
                let precipitation: [Double?]?
                let wind_speed_10m: [Double?]?
                let wind_direction_10m: [Int?]?
                let wind_gusts_10m: [Double?]?
                let relative_humidity_2m: [Int?]?
                let dew_point_2m: [Double?]?
                let pressure_msl: [Double?]?
                let visibility: [Double?]?
                let cloud_cover: [Int?]?
                let sunshine_duration: [Double?]?
                let shortwave_radiation: [Double?]?
            }
            struct Jetzt: Decodable {
                let time: String
                let temperature_2m: Double?
                let weather_code: Int?
                let is_day: Int?
                let precipitation: Double?
                let wind_speed_10m: Double?
                let wind_direction_10m: Int?
                let wind_gusts_10m: Double?
                let relative_humidity_2m: Int?
                let pressure_msl: Double?
                let cloud_cover: Int?
            }
            let hourly: Stunden
            let current: Jetzt?
        }
        let antwort = try JSONDecoder().decode(Antwort.self, from: daten)
        let leser = DateFormatter()
        leser.locale = Locale(identifier: "en_US_POSIX")
        leser.timeZone = TimeZone(identifier: "GMT")
        leser.dateFormat = "yyyy-MM-dd'T'HH:mm"
        let h = antwort.hourly
        func w<T>(_ liste: [T?]?, _ i: Int) -> T? { liste.flatMap { $0.indices.contains(i) ? $0[i] : nil } }
        let stunden: [Wetterstunde] = h.time.indices.compactMap { i in
            guard let zeit = leser.date(from: h.time[i]) else { return nil }
            // Open-Meteo gibt Werte für die vorangehende Stunde wie Bright Sky; Sonnenschein in Sekunden, Strahlung als Mittel in W/m².
            let details = Wetterdetails(niederschlag: w(h.precipitation, i), windgeschwindigkeit: w(h.wind_speed_10m, i),
                                        windrichtung: w(h.wind_direction_10m, i), boeen: w(h.wind_gusts_10m, i),
                                        luftfeuchte: w(h.relative_humidity_2m, i), taupunkt: w(h.dew_point_2m, i),
                                        luftdruck: w(h.pressure_msl, i), sicht: w(h.visibility, i).map { Int($0) },
                                        bewoelkung: w(h.cloud_cover, i), sonnenschein: w(h.sunshine_duration, i).map { $0 / 60 },
                                        einstrahlung: w(h.shortwave_radiation, i).map { $0 / 1000 })
            return Wetterstunde(zeit: zeit, temperatur: w(h.temperature_2m, i),
                                symbol: symbol(wmo: w(h.weather_code, i), tag: w(h.is_day, i) != 0),
                                regenwahrscheinlichkeit: w(h.precipitation_probability, i), details: details)
        }
        guard !stunden.isEmpty else { throw WetterFehler.antwortUnlesbar }
        let aktuell: AktuellesWetter
        if let j = antwort.current, let zeit = leser.date(from: j.time) {
            aktuell = AktuellesWetter(zeit: zeit, temperatur: j.temperature_2m, symbol: symbol(wmo: j.weather_code, tag: j.is_day != 0),
                                      details: Wetterdetails(niederschlag: j.precipitation, windgeschwindigkeit: j.wind_speed_10m,
                                                             windrichtung: j.wind_direction_10m, boeen: j.wind_gusts_10m,
                                                             luftfeuchte: j.relative_humidity_2m, luftdruck: j.pressure_msl,
                                                             bewoelkung: j.cloud_cover))
        } else {
            let naechste = stunden.min { abs($0.zeit.timeIntervalSince(abgerufenAm)) < abs($1.zeit.timeIntervalSince(abgerufenAm)) }!
            aktuell = AktuellesWetter(zeit: naechste.zeit, temperatur: naechste.temperatur, symbol: naechste.symbol, details: naechste.details)
        }
        return Wettervorhersage(abgerufenAm: abgerufenAm, aktuell: aktuell, stunden: stunden, quelle: quelle)
    }
}

/// Fragt zuerst den Hauptanbieter (Bright Sky); hat er für den Ort keine Station (404), den Ersatz (Open-Meteo).
public struct WeltweiterWetteranbieter: Wetteranbieter {
    private let haupt: any Wetteranbieter
    private let ersatz: any Wetteranbieter
    private let ersatzErlaubt: @Sendable () async -> Bool

    public init(haupt: any Wetteranbieter, ersatz: any Wetteranbieter, ersatzErlaubt: @escaping @Sendable () async -> Bool = { true }) {
        self.haupt = haupt
        self.ersatz = ersatz
        self.ersatzErlaubt = ersatzErlaubt
    }

    public func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        do {
            return try await haupt.vorhersage(fuer: koordinate, ab: ab, tage: tage)
        } catch {
            guard error == .dienstNichtErreichbar(status: 404), await ersatzErlaubt() else { throw error }
            return try await ersatz.vorhersage(fuer: koordinate, ab: ab, tage: tage)
        }
    }
}
