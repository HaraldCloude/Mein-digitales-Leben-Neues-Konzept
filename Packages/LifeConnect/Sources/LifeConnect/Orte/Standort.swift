// LifeConnect – aktueller Standort (PACKAGES.md 4.1, D025).
// Der Standort wird auf etwa 1 km gerundet und nie gespeichert.

import CoreLocation
import Foundation

extension Koordinate {
    /// Auf zwei Nachkommastellen gerundet (etwa 1 km).
    public var gerundet: Koordinate {
        Koordinate(breitengrad: (breitengrad * 100).rounded() / 100,
                   laengengrad: (laengengrad * 100).rounded() / 100)
    }
}

@MainActor
public protocol Standortanbieter: AnyObject {
    var freigabe: Freigabe { get }
    /// Fragt nach der Freigabe, falls noch nicht gefragt. Liefert den neuen Stand.
    func freigabeAnfragen() async -> Freigabe
    /// Gerundeter aktueller Standort; `nil`, wenn nicht ermittelbar oder nicht freigegeben.
    func aktuellerStandort() async -> Koordinate?
}

/// Standort über Core Location, „nur während der Nutzung“.
@MainActor
public final class AppleStandort: NSObject, Standortanbieter, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var freigabeWarten: [CheckedContinuation<Freigabe, Never>] = []
    private var standortWarten: [CheckedContinuation<Koordinate?, Never>] = []

    public override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public var freigabe: Freigabe {
        switch manager.authorizationStatus {
        case .notDetermined: .nichtGefragt
        case .authorizedAlways, .authorizedWhenInUse: .erteilt
        default: .abgelehnt
        }
    }

    public func freigabeAnfragen() async -> Freigabe {
        guard freigabe == .nichtGefragt else { return freigabe }
        return await withCheckedContinuation { fortsetzung in
            freigabeWarten.append(fortsetzung)
            manager.requestWhenInUseAuthorization()
        }
    }

    public func aktuellerStandort() async -> Koordinate? {
        guard freigabe == .erteilt else { return nil }
        return await withCheckedContinuation { fortsetzung in
            standortWarten.append(fortsetzung)
            if standortWarten.count == 1 { manager.requestLocation() }
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            guard freigabe != .nichtGefragt else { return }
            let stand = freigabe
            freigabeWarten.forEach { $0.resume(returning: stand) }
            freigabeWarten.removeAll()
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let lage = locations.last.map { Koordinate(breitengrad: $0.coordinate.latitude, laengengrad: $0.coordinate.longitude).gerundet }
        MainActor.assumeIsolated { beenden(mit: lage) }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        MainActor.assumeIsolated { beenden(mit: nil) }
    }

    private func beenden(mit lage: Koordinate?) {
        standortWarten.forEach { $0.resume(returning: lage) }
        standortWarten.removeAll()
    }
}

/// Für Vorschauen und Oberflächen-Tests: keine Freigabe, kein Standort.
@MainActor
public final class KeinStandort: Standortanbieter {
    public init() {}
    public var freigabe: Freigabe { .abgelehnt }
    public func freigabeAnfragen() async -> Freigabe { .abgelehnt }
    public func aktuellerStandort() async -> Koordinate? { nil }
}
