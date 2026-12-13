// LifeConnect – Anbindung an Bright Sky (https://brightsky.dev), Phase P9.
// Daten des Deutschen Wetterdienstes, ohne Schlüssel und ohne Konto.
// Gesendet werden nur Koordinaten und der Zeitraum (PRIVACY.md).

import Foundation

/// Holt Daten aus dem Internet. Austauschbar, damit Tests ohne Internet laufen.
public typealias Datenabruf = @Sendable (URLRequest) async throws -> (Data, URLResponse)

/// Wetteranbieter für Bright Sky.
public struct BrightSkyAnbieter: Wetteranbieter {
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
                                regenwahrscheinlichkeit: $0.precipitation_probability) }
            .filter { $0.zeit < ende }
            .sorted { $0.zeit < $1.zeit }
        let aktuell = AktuellesWetter(
            zeit: aktuellAntwort.weather.timestamp,
            temperatur: aktuellAntwort.weather.temperature,
            symbol: aktuellAntwort.weather.icon
        )
        return Wettervorhersage(abgerufenAm: jetzt(), aktuell: aktuell, stunden: stunden, quelle: Self.quelle)
    }

    // MARK: - Abruf

    private func lade<T: Decodable>(_ pfad: String, koordinate: Koordinate, weitere: [URLQueryItem]) async throws(WetterFehler) -> T {
        var teile = URLComponents(url: basis.appending(path: pfad), resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "lat", value: String(koordinate.breitengrad)),
            URLQueryItem(name: "lon", value: String(koordinate.laengengrad)),
        ] + weitere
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

    private struct Eintrag: Decodable {
        let timestamp: Date
        let temperature: Double?
        let icon: Wettersymbol
        let precipitation_probability: Int?

        enum CodingKeys: String, CodingKey {
            case timestamp, temperature, icon, precipitation_probability
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            timestamp = try c.decode(Date.self, forKey: .timestamp)
            temperature = try c.decodeIfPresent(Double.self, forKey: .temperature)
            icon = (try? c.decode(Wettersymbol.self, forKey: .icon)) ?? .unbekannt
            precipitation_probability = try c.decodeIfPresent(Int.self, forKey: .precipitation_probability)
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
