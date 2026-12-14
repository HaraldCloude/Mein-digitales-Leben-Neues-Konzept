// LifeConnect – Anbindung an Bright Sky (https://brightsky.dev), Phase P9.
// Daten des Deutschen Wetterdienstes, ohne Schlüssel und ohne Konto.
// Gesendet werden nur Koordinaten und der Zeitraum (PRIVACY.md).

import Foundation

/// Holt Daten aus dem Internet. Austauschbar, damit Tests ohne Internet laufen.
public typealias Datenabruf = @Sendable (URLRequest) async throws -> (Data, URLResponse)

/// Wetteranbieter für Bright Sky.
public struct BrightSkyAnbieter: Wetteranbieter, Warnungsanbieter, Archivanbieter {
    /// Quellenangabe laut DWD-Nutzungsbedingungen (PACKAGES.md 4.2).
    public static let quelle = "Daten: Deutscher Wetterdienst, über Bright Sky"

    private let basis: URL
    private let abruf: Datenabruf
    private let jetzt: @Sendable () -> Date

    public init(
        basis: URL = URL(string: "https://api.brightsky.dev")!,
        abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) },
        jetzt: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.basis = basis
        self.abruf = abruf
        self.jetzt = jetzt
    }

    /// Messwerte der DWD-Stationen für vergangene Tage: nur `/weather`, ohne aktuelles Wetter.
    public func messwerte(fuer koordinate: Koordinate, von: Date, bis: Date) async throws(WetterFehler) -> [Wetterstunde] {
        let antwort: StundenAntwort = try await lade(
            "weather",
            koordinate: koordinate,
            weitere: [
                URLQueryItem(name: "date", value: Self.zeitangabe(von)),
                URLQueryItem(name: "last_date", value: Self.zeitangabe(bis)),
            ]
        )
        return antwort.weather
            .filter { $0.timestamp >= von && $0.timestamp < bis }
            .map { Wetterstunde(zeit: $0.timestamp, temperatur: $0.temperature, symbol: $0.icon,
                                regenwahrscheinlichkeit: $0.precipitation_probability, details: $0.details) }
            .sorted { $0.zeit < $1.zeit }
    }

    public func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        let ende = ab.addingTimeInterval(TimeInterval(max(tage, 1)) * 24 * 60 * 60)

        let stundenAntwort: StundenAntwort = try await lade(
            "weather",
            koordinate: koordinate,
            weitere: [
                URLQueryItem(name: "date", value: Self.zeitangabe(ab)),
                URLQueryItem(name: "last_date", value: Self.zeitangabe(ende)),
            ]
        )
        let aktuellAntwort: AktuellAntwort = try await lade("current_weather", koordinate: koordinate, weitere: [])

        let stunden = stundenAntwort.weather
            .map { Wetterstunde(zeit: $0.timestamp, temperatur: $0.temperature, symbol: $0.icon,
                                regenwahrscheinlichkeit: $0.precipitation_probability, details: $0.details) }
            .filter { $0.zeit < ende }
            .sorted { $0.zeit < $1.zeit }
        let aktuell = AktuellesWetter(
            zeit: aktuellAntwort.weather.timestamp,
            temperatur: aktuellAntwort.weather.temperature,
            symbol: aktuellAntwort.weather.icon,
            details: aktuellAntwort.weather.details
        )
        return Wettervorhersage(abgerufenAm: jetzt(), aktuell: aktuell, stunden: stunden, quelle: Self.quelle)
    }

    // MARK: - Warnungen

    /// Lädt die Warnungen. Außerhalb Deutschlands (Antwort 404) gibt es keine Warnungen und kein Warngebiet.
    public func warnlage(fuer ort: Warnort) async throws(WetterFehler) -> Warnlage {
        let parameter: [URLQueryItem]
        switch ort {
        case .warngebiet(let nummer):
            parameter = [URLQueryItem(name: "warn_cell_id", value: String(nummer))]
        case .koordinate(let koordinate):
            parameter = [URLQueryItem(name: "lat", value: String(koordinate.breitengrad)),
                         URLQueryItem(name: "lon", value: String(koordinate.laengengrad))]
        }
        let antwort: WarnAntwort
        do {
            antwort = try await lade("alerts", parameter: parameter)
        } catch .dienstNichtErreichbar(status: 404) {
            return Warnlage(warngebiet: nil, warnungen: [])
        }
        let warnungen = antwort.alerts.map {
            Warnung(
                kennung: $0.alert_id,
                art: $0.event_de.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() } ?? "Warnung",
                stufe: Warnstufe(dwd: $0.severity),
                ueberschrift: $0.headline_de ?? "Amtliche Warnung",
                text: [$0.description_de, $0.instruction_de].compactMap { $0 }.joined(separator: "\n\n"),
                gueltigVon: $0.onset,
                gueltigBis: $0.expires
            )
        }
        return Warnlage(warngebiet: antwort.location?.warn_cell_id, warnungen: Warnung.sortiert(warnungen))
    }

    private struct WarnAntwort: Decodable {
        let alerts: [Meldung]
        let location: Gebiet?

        struct Meldung: Decodable {
            let alert_id: String
            let onset: Date?
            let expires: Date?
            let severity: String?
            let event_de: String?
            let headline_de: String?
            let description_de: String?
            let instruction_de: String?
        }

        struct Gebiet: Decodable {
            let warn_cell_id: Int?
        }
    }

    // MARK: - Abruf

    private func lade<T: Decodable>(_ pfad: String, koordinate: Koordinate, weitere: [URLQueryItem]) async throws(WetterFehler) -> T {
        try await lade(pfad, parameter: [
            URLQueryItem(name: "lat", value: String(koordinate.breitengrad)),
            URLQueryItem(name: "lon", value: String(koordinate.laengengrad)),
        ] + weitere)
    }

    private func lade<T: Decodable>(_ pfad: String, parameter: [URLQueryItem]) async throws(WetterFehler) -> T {
        var teile = URLComponents(url: basis.appending(path: pfad), resolvingAgainstBaseURL: false)!
        teile.queryItems = parameter
        // „+“ der Zeitzone ausdrücklich kodieren, sonst lesen Server es als Leerzeichen.
        teile.percentEncodedQuery = teile.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 20
        anfrage.setValue("application/json", forHTTPHeaderField: "Accept")

        let daten: Data
        let antwort: URLResponse
        do {
            (daten, antwort) = try await abruf(anfrage)
        } catch let fehler as URLError {
            throw Self.einordnen(fehler)
        } catch {
            throw .dienstNichtErreichbar(status: nil)
        }

        if let http = antwort as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw .dienstNichtErreichbar(status: http.statusCode)
        }
        do {
            return try Self.decoder.decode(T.self, from: daten)
        } catch {
            throw .antwortUnlesbar
        }
    }

    static func einordnen(_ fehler: URLError) -> WetterFehler {
        switch fehler.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .internationalRoamingOff, .callIsActive:
            .keineVerbindung
        default:
            .dienstNichtErreichbar(status: nil)
        }
    }

    // MARK: - Format der Antworten (nur die benötigten Felder)

    private struct StundenAntwort: Decodable {
        let weather: [Eintrag]
    }

    private struct AktuellAntwort: Decodable {
        let weather: Eintrag
    }

    /// Ein Eintrag aus `/weather` (Stundenwerte) oder `/current_weather` (Messung, Felder mit `_10`/`_60`).
    private struct Eintrag: Decodable {
        let timestamp: Date
        let temperature: Double?
        let icon: Wettersymbol
        let precipitation_probability: Int?
        let details: Wetterdetails

        enum CodingKeys: String, CodingKey {
            case timestamp, temperature, icon, precipitation_probability
            case precipitation, precipitation_60, wind_speed, wind_speed_10, wind_direction, wind_direction_10
            case wind_gust_speed, wind_gust_speed_10, relative_humidity, dew_point, pressure_msl
            case visibility, cloud_cover, sunshine, sunshine_60, solar, solar_60
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            timestamp = try c.decode(Date.self, forKey: .timestamp)
            temperature = try c.decodeIfPresent(Double.self, forKey: .temperature)
            icon = (try? c.decode(Wettersymbol.self, forKey: .icon)) ?? .unbekannt
            precipitation_probability = try c.decodeIfPresent(Int.self, forKey: .precipitation_probability)

            // Freiwillige Werte: ein fehlender oder unlesbarer Wert macht nicht die ganze Antwort unbrauchbar.
            func zahl(_ schluessel: CodingKeys...) -> Double? {
                for s in schluessel { if let wert = try? c.decodeIfPresent(Double.self, forKey: s) { return wert } }
                return nil
            }
            details = Wetterdetails(
                niederschlag: zahl(.precipitation, .precipitation_60),
                windgeschwindigkeit: zahl(.wind_speed, .wind_speed_10),
                windrichtung: zahl(.wind_direction, .wind_direction_10).map { Int($0.rounded()) },
                boeen: zahl(.wind_gust_speed, .wind_gust_speed_10),
                luftfeuchte: zahl(.relative_humidity).map { Int($0.rounded()) },
                taupunkt: zahl(.dew_point),
                luftdruck: zahl(.pressure_msl),
                sicht: zahl(.visibility).map { Int($0.rounded()) },
                bewoelkung: zahl(.cloud_cover).map { Int($0.rounded()) },
                sonnenschein: zahl(.sunshine, .sunshine_60),
                einstrahlung: zahl(.solar, .solar_60)
            )
        }
    }

    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    /// Zeitangabe für die Anfrage, mit Zeitzone (z. B. 2026-12-13T00:00:00+01:00).
    static func zeitangabe(_ datum: Date) -> String {
        datum.formatted(Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: TimeZone(identifier: "Europe/Berlin")!))
    }
}
