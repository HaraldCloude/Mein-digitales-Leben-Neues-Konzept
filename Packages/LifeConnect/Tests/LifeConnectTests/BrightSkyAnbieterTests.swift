// Tests für die Bright-Sky-Anbindung (Phase P9).
// Laufen ohne Internet: Die Antworten kommen aus Tests/LifeConnectTests/Beispieldaten.
// Die Beispieldaten stammen aus einem echten Abruf für Berlin am 13.12.2026,
// Stationsnamen sind durch „Musterstation“ ersetzt.

import Foundation
import Testing
@testable import LifeConnect

private let berlin = Koordinate(breitengrad: 52.52, laengengrad: 13.405)
private let festeZeit = Date(timeIntervalSince1970: 1_797_177_600) // 13.12.2026, 17:00 Uhr MEZ

private func beispiel(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beispieldaten"))
    return try Data(contentsOf: url)
}

private func antwort(_ daten: Data, status: Int = 200, fuer anfrage: URLRequest) -> (Data, URLResponse) {
    (daten, HTTPURLResponse(url: anfrage.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
}

/// Anbieter, der statt ins Internet die Beispieldateien liefert.
private func anbieterMitBeispieldaten() throws -> BrightSkyAnbieter {
    let stunden = try beispiel("brightsky-weather")
    let aktuell = try beispiel("brightsky-current-weather")
    return BrightSkyAnbieter(abruf: { anfrage in
        let pfad = anfrage.url!.path()
        return antwort(pfad.hasSuffix("current_weather") ? aktuell : stunden, fuer: anfrage)
    }, jetzt: { festeZeit })
}

@Test func liestStundenUndAktuellesWetter() async throws {
    let anbieter = try anbieterMitBeispieldaten()
    let beginn = try #require(ISO8601DateFormatter().date(from: "2026-12-12T23:00:00Z"))
    let vorhersage = try await anbieter.vorhersage(fuer: berlin, ab: beginn, tage: 8)

    #expect(vorhersage.stunden.count == 192)           // 8 Tage × 24 Stunden
    #expect(vorhersage.stunden.first?.zeit == beginn)
    #expect(vorhersage.stunden == vorhersage.stunden.sorted { $0.zeit < $1.zeit })
    #expect(vorhersage.stunden.first?.temperatur == -1.0)
    #expect(vorhersage.aktuell.temperatur == 0.6)
    #expect(vorhersage.aktuell.symbol == .bewoelkt)
    #expect(vorhersage.abgerufenAm == festeZeit)
    #expect(vorhersage.quelle == "Daten: Deutscher Wetterdienst, über Bright Sky")
}

@Test func schneidetStundenNachDemZeitraumAb() async throws {
    let anbieter = try anbieterMitBeispieldaten()
    let beginn = try #require(ISO8601DateFormatter().date(from: "2026-12-12T23:00:00Z"))
    let vorhersage = try await anbieter.vorhersage(fuer: berlin, ab: beginn, tage: 7)
    #expect(vorhersage.stunden.count == 168)
}

@Test func sendetKoordinatenUndZeitraum() async throws {
    let gesendet = Gesendet()
    let aktuell = try beispiel("brightsky-current-weather")
    let stunden = try beispiel("brightsky-weather")
    let anbieter = BrightSkyAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return antwort(anfrage.url!.path().hasSuffix("current_weather") ? aktuell : stunden, fuer: anfrage)
    })
    let beginn = try #require(ISO8601DateFormatter().date(from: "2026-12-12T23:00:00Z"))
    _ = try await anbieter.vorhersage(fuer: berlin, ab: beginn, tage: 7)

    let urls = await gesendet.urls
    #expect(urls.count == 2)
    let wetter = try #require(urls.first { $0.path() == "/weather" })
    let teile = try #require(URLComponents(url: wetter, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(teile.contains(URLQueryItem(name: "lat", value: "52.52")))
    #expect(teile.contains(URLQueryItem(name: "lon", value: "13.405")))
    #expect(teile.contains(URLQueryItem(name: "date", value: "2026-12-13T00:00:00+01:00")))
    #expect(teile.contains(URLQueryItem(name: "last_date", value: "2026-12-20T00:00:00+01:00")))
    #expect(urls.allSatisfy { $0.host() == "api.brightsky.dev" })
    #expect(wetter.absoluteString.contains("date=2026-12-13T00:00:00%2B01:00"))
}

@Test func meldetFehlerDesDienstes() async throws {
    let anbieter = BrightSkyAnbieter(abruf: { antwort(Data(), status: 503, fuer: $0) })
    await #expect(throws: WetterFehler.dienstNichtErreichbar(status: 503)) {
        try await anbieter.vorhersage(fuer: berlin, ab: festeZeit, tage: 7)
    }
}

@Test func meldetFehlendeVerbindung() async throws {
    let anbieter = BrightSkyAnbieter(abruf: { _ in throw URLError(.notConnectedToInternet) })
    await #expect(throws: WetterFehler.keineVerbindung) {
        try await anbieter.vorhersage(fuer: berlin, ab: festeZeit, tage: 7)
    }
}

@Test func meldetUnlesbareAntwort() async throws {
    let anbieter = BrightSkyAnbieter(abruf: { antwort(Data("kein JSON".utf8), fuer: $0) })
    await #expect(throws: WetterFehler.antwortUnlesbar) {
        try await anbieter.vorhersage(fuer: berlin, ab: festeZeit, tage: 7)
    }
}

@Test func unbekanntesSymbolStoertNicht() throws {
    let daten = Data(#"["clear-day", "neues-symbol", null]"#.utf8)
    let symbole = try JSONDecoder().decode([Wettersymbol].self, from: daten)
    #expect(symbole == [.klarTag, .unbekannt, .unbekannt])
}

@Test func tagVarianteUndSchwere() {
    #expect(Wettersymbol.klarNacht.tagVariante == .klarTag)
    #expect(Wettersymbol.teilsBewoelktNacht.tagVariante == .teilsBewoelktTag)
    #expect(Wettersymbol.gewitter.schwere > Wettersymbol.regen.schwere)
    #expect(Wettersymbol.allCases.allSatisfy { !$0.bezeichnung.isEmpty })
}

private actor Gesendet {
    var urls: [URL] = []
    func merke(_ url: URL) { urls.append(url) }
}
