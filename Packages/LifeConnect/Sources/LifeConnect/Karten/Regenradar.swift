// LifeConnect – Regenradar des DWD über Bright Sky (Mein Wetter 2.0, Etappe W5, Konzept Bereich 3).
// Raster 1 km, alle 5 Minuten, von einer Stunde zurück bis zwei Stunden voraus (Vorhersage).
// Hinaus geht nur die auf etwa 1 km gerundete Koordinate. Quellenvermerk nach DWD-Vorgabe (CC BY 4.0).

import Foundation

public struct Radarbild: Equatable, Sendable {
    public struct Aufnahme: Equatable, Sendable {
        public var zeit: Date
        /// Zeilen von Nord nach Süd, Spalten von West nach Ost; Wert in 0,01 mm je 5 Minuten.
        public var werte: [[Int]]

        public init(zeit: Date, werte: [[Int]]) {
            self.zeit = zeit
            self.werte = werte
        }
    }

    public var aufnahmen: [Aufnahme]
    /// Mittelpunkte der Eckpixel: Nordwest, Südwest, Südost, Nordost.
    public var ecken: [Koordinate]
    /// Lage des abgefragten Ortes im Raster (Spalte, Zeile; mit Nachkommastellen).
    public var ort: (spalte: Double, zeile: Double)
    public static let quelle = "Datenbasis: Deutscher Wetterdienst, Rasterdaten bildlich wiedergegeben; über Bright Sky"

    public init(aufnahmen: [Aufnahme], ecken: [Koordinate], ort: (spalte: Double, zeile: Double)) {
        self.aufnahmen = aufnahmen
        self.ecken = ecken
        self.ort = ort
    }

    public static func == (a: Radarbild, b: Radarbild) -> Bool {
        a.aufnahmen == b.aufnahmen && a.ecken == b.ecken && a.ort.spalte == b.ort.spalte && a.ort.zeile == b.ort.zeile
    }

    public var zeilen: Int { aufnahmen.first?.werte.count ?? 0 }
    public var spalten: Int { aufnahmen.first?.werte.first?.count ?? 0 }

    /// Lage eines Rasterpunkts (auch Pixelränder mit ±0,5); bilinear zwischen den Ecken, genau genug für ±50 km.
    public func koordinate(spalte: Double, zeile: Double) -> Koordinate {
        guard ecken.count == 4, spalten > 1, zeilen > 1 else { return ecken.first ?? Koordinate(breitengrad: 0, laengengrad: 0) }
        let u = spalte / Double(spalten - 1)
        let v = zeile / Double(zeilen - 1)
        let (nw, sw, so, no) = (ecken[0], ecken[1], ecken[2], ecken[3])
        func mische(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
            // a = NW, b = SW, c = SO, d = NO
            (1 - u) * (1 - v) * a + (1 - u) * v * b + u * v * c + u * (1 - v) * d
        }
        return Koordinate(breitengrad: mische(nw.breitengrad, sw.breitengrad, so.breitengrad, no.breitengrad),
                          laengengrad: mische(nw.laengengrad, sw.laengengrad, so.laengengrad, no.laengengrad))
    }

    /// Regen am Ort in mm je Stunde (aus dem 5-Minuten-Wert).
    public func regenAmOrt(_ aufnahme: Aufnahme) -> Double {
        let zeile = Int(ort.zeile.rounded())
        let spalte = Int(ort.spalte.rounded())
        guard aufnahme.werte.indices.contains(zeile), aufnahme.werte[zeile].indices.contains(spalte) else { return 0 }
        return Double(aufnahme.werte[zeile][spalte]) / 100 * 12
    }

    /// Ab wann es am Ort regnet (ab 0,1 mm/h), oder `nil`, wenn kein Regen kommt. Liegt der Beginn vor `jetzt`, regnet es schon.
    public func regenBeginn(ab jetzt: Date, schwelle: Double = 0.1) -> Date? {
        aufnahmen.filter { $0.zeit >= jetzt.addingTimeInterval(-300) }
            .first { regenAmOrt($0) >= schwelle }?.zeit
    }
}

public protocol Radaranbieter: Sendable {
    func radar(um koordinate: Koordinate, umkreisMeter: Int) async throws(WetterFehler) -> Radarbild
}

public struct BrightSkyRadarAnbieter: Radaranbieter {
    private let basis: URL
    private let abruf: Datenabruf

    public init(basis: URL = URL(string: "https://api.brightsky.dev/radar")!,
                abruf: @escaping Datenabruf = { try await URLSession.shared.data(for: $0) }) {
        self.basis = basis
        self.abruf = abruf
    }

    public func radar(um koordinate: Koordinate, umkreisMeter: Int) async throws(WetterFehler) -> Radarbild {
        let ort = koordinate.gerundet
        var teile = URLComponents(url: basis, resolvingAgainstBaseURL: false)!
        teile.queryItems = [
            URLQueryItem(name: "lat", value: String(ort.breitengrad)),
            URLQueryItem(name: "lon", value: String(ort.laengengrad)),
            URLQueryItem(name: "distance", value: String(umkreisMeter)),
            URLQueryItem(name: "format", value: "plain"),
        ]
        var anfrage = URLRequest(url: teile.url!)
        anfrage.timeoutInterval = 30
        // Bright Sky verlangt für „plain“ eine komprimierte Antwort; URLSession entpackt selbst.
        anfrage.setValue("gzip, br", forHTTPHeaderField: "Accept-Encoding")
        let daten = try await Netz.laden(anfrage, mit: abruf)
        do {
            return try Self.lesen(daten)
        } catch {
            throw .antwortUnlesbar
        }
    }

    static func lesen(_ daten: Data) throws -> Radarbild {
        struct Antwort: Decodable {
            struct Aufnahme: Decodable {
                let timestamp: String
                let precipitation_5: [[Int]]
            }
            struct Geometrie: Decodable { let coordinates: [[Double]] }
            struct Lage: Decodable { let x: Double; let y: Double }
            let radar: [Aufnahme]
            let geometry: Geometrie
            let latlon_position: Lage
        }
        let antwort = try JSONDecoder().decode(Antwort.self, from: daten)
        let leser = ISO8601DateFormatter()
        let aufnahmen = try antwort.radar.map { a in
            guard let zeit = leser.date(from: a.timestamp) else { throw WetterFehler.antwortUnlesbar }
            return Radarbild.Aufnahme(zeit: zeit, werte: a.precipitation_5)
        }.sorted { $0.zeit < $1.zeit }
        let ecken = antwort.geometry.coordinates.prefix(4).map { Koordinate(breitengrad: $0[1], laengengrad: $0[0]) }
        guard ecken.count == 4, !aufnahmen.isEmpty else { throw WetterFehler.antwortUnlesbar }
        return Radarbild(aufnahmen: aufnahmen, ecken: Array(ecken), ort: (antwort.latlon_position.x, antwort.latlon_position.y))
    }
}

/// Adresse einer Kachel der DWD-Warnkarte (WMS des DWD-Geoservers, Web-Mercator, 256 × 256 Pixel).
public enum DWDWarnkarte {
    public static let ebene = "dwd:Warnungen_Gemeinden_vereinigt"
    public static let quelle = "Quelle: Deutscher Wetterdienst (Warnkarte)"

    /// Kachel x/y/z im üblichen Kachelschema in eine GetMap-Anfrage übersetzen.
    public static func kachel(x: Int, y: Int, z: Int, basis: String = "https://maps.dwd.de/geoserver/dwd/wms") -> URL {
        let welt = 20_037_508.342789244
        let groesse = 2 * welt / Double(1 << z)
        let links = -welt + Double(x) * groesse
        let oben = welt - Double(y) * groesse
        var teile = URLComponents(string: basis)!
        teile.queryItems = [
            URLQueryItem(name: "service", value: "WMS"),
            URLQueryItem(name: "version", value: "1.3.0"),
            URLQueryItem(name: "request", value: "GetMap"),
            URLQueryItem(name: "layers", value: ebene),
            URLQueryItem(name: "styles", value: ""),
            URLQueryItem(name: "crs", value: "EPSG:3857"),
            URLQueryItem(name: "bbox", value: [links, oben - groesse, links + groesse, oben].map { String(format: "%.3f", $0) }.joined(separator: ",")),
            URLQueryItem(name: "width", value: "256"),
            URLQueryItem(name: "height", value: "256"),
            URLQueryItem(name: "format", value: "image/png"),
            URLQueryItem(name: "transparent", value: "true"),
        ]
        return teile.url!
    }
}
