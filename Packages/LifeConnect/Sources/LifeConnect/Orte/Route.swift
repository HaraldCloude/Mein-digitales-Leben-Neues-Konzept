// LifeConnect – Routen für das Routenwetter (Mein Wetter 2.0, Etappe W6, Konzept Bereich 6).
// Apple Karten berechnet die Route ohne Konto; Start, Ziel und Verkehrsmittel gehen an Apple (von Harald freigegeben).

import Foundation
import MapKit

public enum Verkehrsmittel: String, CaseIterable, Codable, Sendable, Identifiable {
    case auto, fahrrad, zuFuss

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .auto: "Auto"
        case .fahrrad: "Fahrrad"
        case .zuFuss: "Zu Fuß"
        }
    }

    public var symbol: String {
        switch self {
        case .auto: "car"
        case .fahrrad: "bicycle"
        case .zuFuss: "figure.walk"
        }
    }
}

public struct Route: Equatable, Sendable {
    public struct Punkt: Equatable, Sendable {
        public var koordinate: Koordinate
        /// Meter ab Start.
        public var strecke: Double
        /// Sekunden ab Start (aus der erwarteten Fahrzeit, gleichmäßig über die Strecke verteilt).
        public var sekunden: TimeInterval

        public init(koordinate: Koordinate, strecke: Double, sekunden: TimeInterval) {
            self.koordinate = koordinate
            self.strecke = strecke
            self.sekunden = sekunden
        }
    }

    /// Verlauf der Strecke (für die Karte).
    public var linie: [Koordinate]
    public var laenge: Double
    public var dauer: TimeInterval

    public init(linie: [Koordinate], laenge: Double, dauer: TimeInterval) {
        self.linie = linie
        self.laenge = laenge
        self.dauer = dauer
    }

    /// Entfernung zweier Punkte in Metern (Haversine).
    public static func abstand(_ a: Koordinate, _ b: Koordinate) -> Double {
        let r = 6_371_000.0
        let p1 = a.breitengrad * .pi / 180, p2 = b.breitengrad * .pi / 180
        let dp = p2 - p1, dl = (b.laengengrad - a.laengengrad) * .pi / 180
        let h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 2 * r * asin(min(1, sqrt(h)))
    }

    /// Punkte in gleichen Zeitabständen: Start, Ziel und dazwischen etwa alle `abstand` Sekunden, höchstens `hoechstens` Punkte.
    public func wegpunkte(abstand: TimeInterval, hoechstens: Int = 12) -> [Punkt] {
        guard let erster = linie.first, let letzter = linie.last else { return [] }
        guard linie.count > 1, dauer > 0 else { return [Punkt(koordinate: erster, strecke: 0, sekunden: 0)] }
        // Laufende Länge entlang der Linie.
        var bisher: [Double] = [0]
        for i in 1..<linie.count { bisher.append(bisher[i - 1] + Self.abstand(linie[i - 1], linie[i])) }
        let gesamt = max(bisher.last!, 1)
        let anzahl = min(max(Int((dauer / abstand).rounded(.up)), 1), hoechstens - 1)
        var punkte: [Punkt] = []
        var j = 0
        for k in 0...anzahl {
            let anteil = Double(k) / Double(anzahl)
            let ziel = anteil * gesamt
            while j < bisher.count - 2 && bisher[j + 1] < ziel { j += 1 }
            let a = linie[j], b = linie[min(j + 1, linie.count - 1)]
            let teil = bisher[j + 1] > bisher[j] ? (ziel - bisher[j]) / (bisher[j + 1] - bisher[j]) : 0
            let lage = k == anzahl ? letzter : Koordinate(breitengrad: a.breitengrad + (b.breitengrad - a.breitengrad) * teil,
                                                         laengengrad: a.laengengrad + (b.laengengrad - a.laengengrad) * teil)
            punkte.append(Punkt(koordinate: lage, strecke: anteil * laenge, sekunden: anteil * dauer))
        }
        return punkte
    }
}

public enum RoutenFehler: Error, Equatable, Sendable {
    case keineRoute
    case keineVerbindung
}

public protocol Routenanbieter: Sendable {
    func route(von: Koordinate, nach: Koordinate, mit: Verkehrsmittel) async throws(RoutenFehler) -> Route
}

public struct AppleRoutenanbieter: Routenanbieter {
    public init() {}

    public func route(von: Koordinate, nach: Koordinate, mit verkehrsmittel: Verkehrsmittel) async throws(RoutenFehler) -> Route {
        let anfrage = MKDirections.Request()
        anfrage.source = MKMapItem(location: CLLocation(latitude: von.breitengrad, longitude: von.laengengrad), address: nil)
        anfrage.destination = MKMapItem(location: CLLocation(latitude: nach.breitengrad, longitude: nach.laengengrad), address: nil)
        anfrage.transportType = switch verkehrsmittel {
        case .auto: .automobile
        case .fahrrad: .cycling
        case .zuFuss: .walking
        }
        let antwort: MKDirections.Response
        do {
            antwort = try await MKDirections(request: anfrage).calculate()
        } catch let fehler as URLError where fehler.code == .notConnectedToInternet {
            throw .keineVerbindung
        } catch let fehler as NSError where fehler.domain == MKError.errorDomain
                    && fehler.code == Int(MKError.Code.serverFailure.rawValue) {
            throw .keineVerbindung
        } catch {
            throw .keineRoute
        }
        guard let route = antwort.routes.first else { throw .keineRoute }
        let linie = route.polyline
        var punkte = [CLLocationCoordinate2D](repeating: .init(), count: linie.pointCount)
        linie.getCoordinates(&punkte, range: NSRange(location: 0, length: linie.pointCount))
        return Route(linie: punkte.map { Koordinate(breitengrad: $0.latitude, laengengrad: $0.longitude) },
                     laenge: route.distance, dauer: route.expectedTravelTime)
    }
}
