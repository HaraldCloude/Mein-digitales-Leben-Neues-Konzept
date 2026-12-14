// LifeConnect – Luftqualität und UV-Index von Open-Meteo (Mein Wetter 2.0, Etappe W2).
// Quelle: https://open-meteo.com (Daten: CAMS/Copernicus), freigegeben vom Auftraggeber am 14.12.2026.
// Gesendet wird nur die auf etwa 1 km gerundete Koordinate. Freie Nutzung nur nicht-kommerziell, mit Quellenangabe.

import Foundation

/// Europäischer Luftqualitätsindex (EAQI) in Stufen.
public enum Luftguete: Int, Sendable, Codable, CaseIterable {
    case gut, ordentlich, maessig, schlecht, sehrSchlecht, extremSchlecht

    /// Stufen laut Europäischer Umweltagentur: 0–20, 20–40, 40–60, 60–80, 80–100, über 100.
    public init(index: Int) {
        switch index {
        case ..<20: self = .gut
        case ..<40: self = .ordentlich
        case ..<60: self = .maessig
        case ..<80: self = .schlecht
        case ...100: self = .sehrSchlecht
        default: self = .extremSchlecht
        }
    }

    public var bezeichnung: String {
        switch self {
        case .gut: "gut"
        case .ordentlich: "ordentlich"
        case .maessig: "mäßig"
        case .schlecht: "schlecht"
        case .sehrSchlecht: "sehr schlecht"
        case .extremSchlecht: "extrem schlecht"
        }
    }
}

/// UV-Index in Stufen (Weltgesundheitsorganisation).
public enum UVStufe: Int, Sendable, Codable, CaseIterable {
    case niedrig, maessig, hoch, sehrHoch, extrem

    public init(index: Double) {
        switch index.rounded() {
        case ..<3: self = .niedrig
        case ..<6: self = .maessig
        case ..<8: self = .hoch
        case ..<11: self = .sehrHoch
        default: self = .extrem
        }
    }

    public var bezeichnung: String {
        switch self {
        case .niedrig: "niedrig"
        case .maessig: "mäßig"
        case .hoch: "hoch"
        case .sehrHoch: "sehr hoch"
        case .extrem: "extrem"
        }
    }
}

public struct Luftqualitaet: Sendable, Codable, Hashable {
    public var abgerufenAm: Date
    /// Europäischer Luftqualitätsindex jetzt.
    public var index: Int?
    /// Feinstaub PM10 und PM2,5, Stickstoffdioxid, Ozon in µg/m³.
    public var feinstaub10: Double?
    public var feinstaub25: Double?
    public var stickstoffdioxid: Double?
    public var ozon: Double?
    /// Höchster UV-Index heute und morgen (Kalendertage in UTC-Stunden, siehe Anbieter).
    public var uvHeute: Double?
    public var uvMorgen: Double?

    public static let quelle = "Luftqualität und UV: Open-Meteo.com, Daten CAMS/Copernicus (CC BY 4.0)"

    public init(abgerufenAm: Date, index: Int?, feinstaub10: Double?, feinstaub25: Double?, stickstoffdioxid: Double?,
                ozon: Double?, uvHeute: Double?, uvMorgen: Double?) {
        self.abgerufenAm = abgerufenAm
        self.index = index
        self.feinstaub10 = feinstaub10
        self.feinstaub25 = feinstaub25
        self.stickstoffdioxid = stickstoffdioxid
        self.ozon = ozon
        self.uvHeute = uvHeute
        self.uvMorgen = uvMorgen
    }

    public var guete: Luftguete? { index.map(Luftguete.init(index:)) }
}

public protocol Luftanbieter: Sendable {
    func luftqualitaet(fuer koordinate: Koordinate, kalender: Calendar) async throws(WetterFehler) -> Luftqualitaet
}

public struct OpenMeteoLuftAnbieter: Luftanbieter {
    private let basis: URL
    private let abruf: Datenabruf
    private let jetzt: @Sendable () -> Date

    public init(basis: URL = URL(string: "https://air-quality-api.open-meteo.com/v1/air-quality")!,
                abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) },
                jetzt: @escaping @Sendable () -> Date = { Date() }) {
        self.basis = basis
        self.abruf = abruf
        self.jetzt = jetzt
    }

    public func luftqualitaet(fuer koordinate: Koordinate, kalender: Calendar) async throws(WetterFehler) -> Luftqualitaet {
        let ort = koordinate.gerundet
        var teile = URLComponents(url: basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "latitude", value: String(ort.breitengrad)),
            URLQueryItem(name: "longitude", value: String(ort.laengengrad)),
            URLQueryItem(name: "current", value: "european_aqi,pm10,pm2_5,nitrogen_dioxide,ozone"),
            URLQueryItem(name: "hourly", value: "uv_index"),
            URLQueryItem(name: "forecast_days", value: "3"),
            URLQueryItem(name: "timezone", value: "GMT"),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 20
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do {
            return try Self.lesen(daten, abgerufenAm: jetzt(), kalender: kalender)
        } catch {
            throw .antwortUnlesbar
        }
    }

    static func lesen(_ daten: Data, abgerufenAm: Date, kalender: Calendar) throws -> Luftqualitaet {
        struct Antwort: Decodable {
            struct Jetzt: Decodable {
                let european_aqi: Double?
                let pm10: Double?
                let pm2_5: Double?
                let nitrogen_dioxide: Double?
                let ozone: Double?
            }
            struct Stunden: Decodable {
                let time: [String]
                let uv_index: [Double?]
            }
            let current: Jetzt?
            let hourly: Stunden?
        }
        let antwort = try JSONDecoder().decode(Antwort.self, from: daten)
        // Zeiten kommen in GMT ohne Zeitzonenangabe („2026-12-14T17:00“).
        let leser = DateFormatter()
        leser.locale = Locale(identifier: "en_US_POSIX")
        leser.timeZone = TimeZone(identifier: "GMT")
        leser.dateFormat = "yyyy-MM-dd'T'HH:mm"
        var uvJeTag: [Date: Double] = [:]
        if let stunden = antwort.hourly {
            for (zeit, wert) in zip(stunden.time, stunden.uv_index) {
                guard let datum = leser.date(from: zeit), let wert else { continue }
                let tag = kalender.startOfDay(for: datum)
                uvJeTag[tag] = max(uvJeTag[tag] ?? 0, wert)
            }
        }
        let heute = kalender.startOfDay(for: abgerufenAm)
        let morgen = kalender.date(byAdding: .day, value: 1, to: heute)!
        let jetzt = antwort.current
        return Luftqualitaet(abgerufenAm: abgerufenAm, index: jetzt?.european_aqi.map { Int($0.rounded()) },
                             feinstaub10: jetzt?.pm10, feinstaub25: jetzt?.pm2_5, stickstoffdioxid: jetzt?.nitrogen_dioxide,
                             ozon: jetzt?.ozone, uvHeute: uvJeTag[heute], uvMorgen: uvJeTag[morgen])
    }
}
