// Mein Wetter – Wetter entlang einer Route zur erwarteten Ankunftszeit (Mein Wetter 2.0, Etappe W6, Konzept Bereich 6).

import Foundation
import LifeConnect

struct Routenwetter: Equatable {
    struct Halt: Identifiable, Equatable {
        var punkt: Route.Punkt
        var ankunft: Date
        /// Wetter der Stunde, in die die Ankunft fällt; `nil`, wenn es dafür keine Vorhersage gibt.
        var stunde: Wetterstunde?
        var id: TimeInterval { punkt.sekunden }
    }

    var route: Route
    var halte: [Halt]

    /// Kurzer Hinweis für die ganze Strecke: Regen, Glätte, Sturm.
    var hinweise: [String] {
        var liste: [String] = []
        let stunden = halte.compactMap(\.stunde)
        if stunden.contains(where: { ($0.temperatur ?? 99) <= 1 && (($0.details?.niederschlag ?? 0) > 0 || [.schnee, .schneeregen].contains($0.symbol)) }) {
            liste.append("Glätte möglich: Niederschlag bei Temperaturen um 0°.")
        }
        if let boee = stunden.compactMap({ $0.details?.boeen }).max(), boee >= 60 {
            liste.append("Starke Böen bis \(Int(boee.rounded())) km/h.")
        }
        let regen = stunden.filter { ($0.regenwahrscheinlichkeit ?? 0) >= 50 || ($0.details?.niederschlag ?? 0) >= 0.5 }.count
        if regen > 0 {
            liste.append(regen == stunden.count ? "Auf der ganzen Strecke Regen." : "Unterwegs zeitweise Regen.")
        }
        return liste.isEmpty ? ["Unterwegs kein Regen, keine Glätte, kein Sturm erwartet."] : liste
    }
}

@MainActor
final class RoutenDienst {
    enum Fehler: Error, Equatable {
        case abgeschaltet
        case route(RoutenFehler)
        case wetter(WetterFehler)
        case zuWeitInDerZukunft
    }

    private let routen: any Routenanbieter
    private let wetter: any Wetteranbieter
    let quellen: QuellenEinstellungen

    init(routen: any Routenanbieter, wetter: any Wetteranbieter, quellen: QuellenEinstellungen) {
        self.routen = routen
        self.wetter = wetter
        self.quellen = quellen
    }

    /// Abstand der Wetterpunkte: Auto alle 30 Minuten, Rad und zu Fuß jede Stunde.
    nonisolated static func abstand(_ mittel: Verkehrsmittel) -> TimeInterval {
        mittel == .auto ? 1800 : 3600
    }

    func routenwetter(von: Koordinate, nach: Koordinate, mit mittel: Verkehrsmittel, abfahrt: Date,
                      kalender: Calendar) async throws(Fehler) -> Routenwetter {
        guard quellen.routeAn else { throw .abgeschaltet }
        guard abfahrt < Date().addingTimeInterval(9 * 86_400) else { throw .zuWeitInDerZukunft }
        let route: Route
        do { route = try await routen.route(von: von, nach: nach, mit: mittel) } catch { throw .route(error) }
        var halte: [Routenwetter.Halt] = []
        for punkt in route.wegpunkte(abstand: Self.abstand(mittel)) {
            let ankunft = abfahrt.addingTimeInterval(punkt.sekunden)
            let vorhersage: Wettervorhersage
            do {
                vorhersage = try await wetter.vorhersage(fuer: punkt.koordinate, ab: kalender.startOfDay(for: ankunft), tage: 1)
            } catch {
                throw .wetter(error)
            }
            halte.append(Routenwetter.Halt(punkt: punkt, ankunft: ankunft, stunde: Self.stunde(vorhersage.stunden, zu: ankunft)))
        }
        return Routenwetter(route: route, halte: halte)
    }

    /// Stunde, die die Ankunft enthält (Bright-Sky-Werte gelten für die Stunde bis zum Zeitstempel).
    nonisolated static func stunde(_ stunden: [Wetterstunde], zu zeit: Date) -> Wetterstunde? {
        stunden.min { abs($0.zeit.timeIntervalSince(zeit)) < abs($1.zeit.timeIntervalSince(zeit)) }
            .flatMap { abs($0.zeit.timeIntervalSince(zeit)) <= 3600 ? $0 : nil }
    }
}

/// Erfundene Route: gerade Linie, Geschwindigkeit je Verkehrsmittel.
struct BeispielRoute: Routenanbieter {
    func route(von: Koordinate, nach: Koordinate, mit mittel: Verkehrsmittel) async throws(RoutenFehler) -> Route {
        let laenge = Route.abstand(von, nach) * 1.25
        let tempo: Double = switch mittel {
        case .auto: 80
        case .fahrrad: 18
        case .zuFuss: 4.5
        }
        return Route(linie: [von, nach], laenge: laenge, dauer: laenge / 1000 / tempo * 3600)
    }
}
