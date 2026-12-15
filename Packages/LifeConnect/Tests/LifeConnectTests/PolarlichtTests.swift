// Tests für die Polarlicht-Vorhersage (NOAA), Mein Wetter, Etappe W13.
// Laufen ohne Internet. Beispieldaten: echte Abrufe vom 15.12.2026, die Karte auf Nordeuropa gekürzt.

import Foundation
import Testing
@testable import LifeConnect

private func beispiel(_ name: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beispieldaten")))
}

private func antwort(_ daten: Data, _ anfrage: URLRequest) -> (Data, URLResponse) {
    (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
}

@Test func kpVorhersageWirdGelesen() async throws {
    let daten = try beispiel("noaa-kp")
    let anbieter = NOAAPolarlichtAnbieter { anfrage in
        // Es geht kein Ort hinaus.
        #expect(anfrage.url?.absoluteString == "https://services.swpc.noaa.gov/products/noaa-planetary-k-index-forecast.json")
        return antwort(daten, anfrage)
    }
    let werte = try await anbieter.kpVorhersage()
    #expect(werte.count == 81)
    let hoch = try #require(werte.first { $0.beginn == (try? Date("2026-12-17T00:00:00Z", strategy: .iso8601)) })
    #expect(hoch.kp == 4)
    #expect(werte == werte.sorted { $0.beginn < $1.beginn })
}

@Test func polarlichtkarteWirdGelesen() async throws {
    let daten = try beispiel("noaa-ovation")
    let anbieter = NOAAPolarlichtAnbieter { anfrage in
        #expect(anfrage.url?.absoluteString == "https://services.swpc.noaa.gov/json/ovation_aurora_latest.json")
        return antwort(daten, anfrage)
    }
    let karte = try await anbieter.kurzfrist()
    #expect(karte.gueltigUm == (try Date("2026-12-15T21:24:00Z", strategy: .iso8601)))
    #expect(karte.wert(an: Koordinate(breitengrad: 69.65, laengengrad: 18.96)) == 29)     // Tromsø
    #expect(karte.wert(an: Koordinate(breitengrad: 52, laengengrad: 13)) == 0)
}

@Test func polarlichtkarteRechnetWestlicheLaengen() {
    let karte = Polarlichtkarte(gueltigUm: .now, punkte: [(338, 64, 12), (0, 90, 5), (400, 10, 9)])
    #expect(karte.wert(an: Koordinate(breitengrad: 64.1, laengengrad: -21.9)) == 12)      // Reykjavík
    #expect(karte.wert(an: Koordinate(breitengrad: 90, laengengrad: -0.2)) == 5)
}

@Test func unlesbareAntwortGibtFehler() async {
    let anbieter = NOAAPolarlichtAnbieter { antwort(Data("[]".utf8), $0) }
    await #expect(throws: WetterFehler.antwortUnlesbar) { try await anbieter.kpVorhersage() }
    await #expect(throws: WetterFehler.antwortUnlesbar) { try await anbieter.kurzfrist() }
}
