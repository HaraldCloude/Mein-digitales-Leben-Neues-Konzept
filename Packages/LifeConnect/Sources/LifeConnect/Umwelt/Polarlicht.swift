// LifeConnect – Polarlicht-Vorhersage des NOAA Space Weather Prediction Center (Mein Wetter, Etappe W13).
// Quelle: https://www.spaceweather.gov, freigegeben vom Auftraggeber am 15.12.2026 (D115).
// Beide Dateien gelten für die ganze Erde: Es wird kein Ort gesendet. Nutzung frei, Quelle nennen, kein Logo.

import Foundation

/// Erdmagnetische Aktivität (Kp, 0 bis 9) für drei Stunden ab `beginn`.
public struct KpWert: Sendable, Codable, Hashable {
    public static let dauer: TimeInterval = 3 * 3600
    public var beginn: Date
    public var kp: Double

    public init(beginn: Date, kp: Double) {
        self.beginn = beginn
        self.kp = kp
    }
}

/// Stärke des Polarlichts (0 bis 100) je Grad, vorhergesagt für etwa 30 bis 90 Minuten (Modell OVATION).
public struct Polarlichtkarte: Sendable, Hashable {
    public var gueltigUm: Date
    /// 360 Längengrade (0 bis 359 Ost) mal 181 Breitengrade (−90 bis 90).
    private var werte: [UInt8]

    /// - Parameter punkte: Längengrad, Breitengrad, Wert. Fehlende Punkte zählen als 0.
    public init(gueltigUm: Date, punkte: [(laenge: Int, breite: Int, wert: Int)]) {
        self.gueltigUm = gueltigUm
        werte = Array(repeating: 0, count: 360 * 181)
        for punkt in punkte where (0..<360).contains(punkt.laenge) && (-90...90).contains(punkt.breite) {
            werte[punkt.laenge * 181 + punkt.breite + 90] = UInt8(clamping: punkt.wert)
        }
    }

    /// Wert am nächsten Gitterpunkt.
    public func wert(an ort: Koordinate) -> Int {
        let laenge = ((Int(ort.laengengrad.rounded()) % 360) + 360) % 360
        let breite = min(90, max(-90, Int(ort.breitengrad.rounded())))
        return Int(werte[laenge * 181 + breite + 90])
    }
}

public enum Polarlicht {
    public static let quelle = "Polarlicht: NOAA Space Weather Prediction Center"
}

public protocol Polarlichtanbieter: Sendable {
    /// Vorhersage für etwa drei Tage, aufsteigend, dazu die letzten Tage.
    func kpVorhersage() async throws(WetterFehler) -> [KpWert]
    func kurzfrist() async throws(WetterFehler) -> Polarlichtkarte
}

public struct NOAAPolarlichtAnbieter: Polarlichtanbieter {
    private let basis: URL
    private let abruf: Datenabruf

    public init(basis: URL = URL(string: "https://services.swpc.noaa.gov")!,
                abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) }) {
        self.basis = basis
        self.abruf = abruf
    }

    public func kpVorhersage() async throws(WetterFehler) -> [KpWert] {
        let daten = try await laden("products/noaa-planetary-k-index-forecast.json")
        do { return try Self.kpLesen(daten) } catch { throw .antwortUnlesbar }
    }

    public func kurzfrist() async throws(WetterFehler) -> Polarlichtkarte {
        let daten = try await laden("json/ovation_aurora_latest.json")
        do { return try Self.karteLesen(daten) } catch { throw .antwortUnlesbar }
    }

    private func laden(_ pfad: String) async throws(WetterFehler) -> Data {
        var anfrage = URLRequest(url: basis.appending(path: pfad))
        anfrage.timeoutInterval = 20
        return try await Netz.laden(anfrage, mit: abruf)
    }

    struct Unlesbar: Error {}

    static func kpLesen(_ daten: Data) throws -> [KpWert] {
        struct Zeile: Decodable {
            let time_tag: String
            let kp: Double?
        }
        // Zeiten in UTC ohne Zeitzonenangabe („2026-12-16T03:00:00“).
        let werte = try JSONDecoder().decode([Zeile].self, from: daten).compactMap { zeile -> KpWert? in
            guard let kp = zeile.kp, let beginn = try? Date(zeile.time_tag + "Z", strategy: .iso8601) else { return nil }
            return KpWert(beginn: beginn, kp: kp)
        }
        guard !werte.isEmpty else { throw Unlesbar() }
        return werte.sorted { $0.beginn < $1.beginn }
    }

    static func karteLesen(_ daten: Data) throws -> Polarlichtkarte {
        struct Antwort: Decodable {
            let zeit: String
            let coordinates: [[Int]]
            enum CodingKeys: String, CodingKey {
                case zeit = "Forecast Time"
                case coordinates
            }
        }
        let antwort = try JSONDecoder().decode(Antwort.self, from: daten)
        let punkte = antwort.coordinates.filter { $0.count == 3 }.map { (laenge: $0[0], breite: $0[1], wert: $0[2]) }
        guard !punkte.isEmpty else { throw Unlesbar() }
        return Polarlichtkarte(gueltigUm: try Date(antwort.zeit, strategy: .iso8601), punkte: punkte)
    }
}
