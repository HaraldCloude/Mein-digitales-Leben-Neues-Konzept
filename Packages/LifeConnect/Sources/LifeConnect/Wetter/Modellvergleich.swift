// LifeConnect – Vorhersagen verschiedener Wettermodelle nebeneinander (Mein Wetter 2.0, Etappe W5).
// Quelle: Open-Meteo (https://open-meteo.com), Daten unter CC BY 4.0, freie Nutzung nur nicht-kommerziell.
// Hinaus geht nur die auf etwa 1 km gerundete Koordinate.

import Foundation

/// Ein Wettermodell, das Open-Meteo anbietet.
public enum Wettermodell: String, CaseIterable, Codable, Sendable, Identifiable {
    case icon = "icon_seamless"
    case ecmwf = "ecmwf_ifs025"
    case gfs = "gfs_seamless"
    case meteofrance = "meteofrance_seamless"

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .icon: "ICON (DWD)"
        case .ecmwf: "ECMWF (Europa)"
        case .gfs: "GFS (USA)"
        case .meteofrance: "ARPEGE/AROME (Météo-France)"
        }
    }
}

public struct Modellstunde: Equatable, Sendable {
    public var zeit: Date
    public var temperatur: Double?
    public var niederschlag: Double?

    public init(zeit: Date, temperatur: Double?, niederschlag: Double?) {
        self.zeit = zeit
        self.temperatur = temperatur
        self.niederschlag = niederschlag
    }
}

public struct Modellvergleich: Equatable, Sendable {
    public var abgerufenAm: Date
    /// Stunden je Modell; Stunden ohne Werte (Modell reicht nicht so weit) fehlen.
    public var modelle: [Wettermodell: [Modellstunde]]
    public static let quelle = "Open-Meteo.com, Modelle von DWD, ECMWF, NOAA und Météo-France (CC BY 4.0)"

    public init(abgerufenAm: Date, modelle: [Wettermodell: [Modellstunde]]) {
        self.abgerufenAm = abgerufenAm
        self.modelle = modelle
    }

    /// Spannweite der Temperatur (höchster minus tiefster Modellwert) je Stunde, nur wo mindestens zwei Modelle Werte haben.
    public var spannweite: [(zeit: Date, grad: Double)] {
        var jeZeit: [Date: [Double]] = [:]
        for stunden in modelle.values {
            for s in stunden { if let t = s.temperatur { jeZeit[s.zeit, default: []].append(t) } }
        }
        return jeZeit.filter { $0.value.count >= 2 }
            .map { (zeit: $0.key, grad: $0.value.max()! - $0.value.min()!) }
            .sorted { $0.zeit < $1.zeit }
    }

    /// Mittlere Spannweite in einem Zeitraum; Maß dafür, wie sicher die Vorhersage ist.
    public func mittlereSpannweite(von: Date, bis: Date) -> Double? {
        let werte = spannweite.filter { $0.zeit >= von && $0.zeit < bis }.map(\.grad)
        return werte.isEmpty ? nil : werte.reduce(0, +) / Double(werte.count)
    }
}

public protocol Modellanbieter: Sendable {
    func vergleich(fuer koordinate: Koordinate, tage: Int) async throws(WetterFehler) -> Modellvergleich
}

public struct OpenMeteoModellAnbieter: Modellanbieter {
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

    public func vergleich(fuer koordinate: Koordinate, tage: Int) async throws(WetterFehler) -> Modellvergleich {
        let ort = koordinate.gerundet
        var teile = URLComponents(url: basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "latitude", value: String(ort.breitengrad)),
            URLQueryItem(name: "longitude", value: String(ort.laengengrad)),
            URLQueryItem(name: "hourly", value: "temperature_2m,precipitation"),
            URLQueryItem(name: "models", value: Wettermodell.allCases.map(\.rawValue).joined(separator: ",")),
            URLQueryItem(name: "forecast_days", value: String(min(max(tage, 1), 16))),
            URLQueryItem(name: "timezone", value: "GMT"),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 20
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do {
            return try Self.lesen(daten, abgerufenAm: jetzt())
        } catch {
            throw .antwortUnlesbar
        }
    }

    /// Die Schlüssel tragen den Modellnamen als Endung, z. B. „temperature_2m_icon_seamless“.
    static func lesen(_ daten: Data, abgerufenAm: Date) throws -> Modellvergleich {
        guard let wurzel = try JSONSerialization.jsonObject(with: daten) as? [String: Any],
              let stunden = wurzel["hourly"] as? [String: Any],
              let zeiten = stunden["time"] as? [String] else { throw WetterFehler.antwortUnlesbar }
        let leser = DateFormatter()
        leser.locale = Locale(identifier: "en_US_POSIX")
        leser.timeZone = TimeZone(identifier: "GMT")
        leser.dateFormat = "yyyy-MM-dd'T'HH:mm"
        let daten = zeiten.map { leser.date(from: $0) }
        func werte(_ name: String) -> [Double?]? {
            (stunden[name] as? [Any]).map { $0.map { ($0 as? NSNumber)?.doubleValue } }
        }
        var ergebnis: [Wettermodell: [Modellstunde]] = [:]
        for modell in Wettermodell.allCases {
            guard let temperaturen = werte("temperature_2m_\(modell.rawValue)") else { continue }
            let regen = werte("precipitation_\(modell.rawValue)") ?? []
            var liste: [Modellstunde] = []
            for (i, zeit) in daten.enumerated() {
                guard let zeit else { continue }
                let t = i < temperaturen.count ? temperaturen[i] : nil
                let r = i < regen.count ? regen[i] : nil
                if t == nil && r == nil { continue }
                liste.append(Modellstunde(zeit: zeit, temperatur: t, niederschlag: r))
            }
            if !liste.isEmpty { ergebnis[modell] = liste }
        }
        guard !ergebnis.isEmpty else { throw WetterFehler.antwortUnlesbar }
        return Modellvergleich(abgerufenAm: abgerufenAm, modelle: ergebnis)
    }
}
