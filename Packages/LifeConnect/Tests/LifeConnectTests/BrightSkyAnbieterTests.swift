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

actor Gesendet {
    var urls: [URL] = []
    func merke(_ url: URL) { urls.append(url) }
}

// MARK: - Warnungen (Phase P10)

@Test func liestWarnungenUndWarngebiet() async throws {
    let daten = try beispiel("brightsky-alerts")
    let gesendet = Gesendet()
    let anbieter = BrightSkyAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return antwort(daten, fuer: anfrage)
    })
    let lage = try await anbieter.warnlage(fuer: .warngebiet(711000101))

    #expect(lage.warngebiet == 711000101)
    #expect(lage.warnungen.count == 2)
    #expect(lage.warnungen.map(\.art) == ["Frost", "Glätte"])
    #expect(lage.warnungen.allSatisfy { $0.stufe == .gering })
    #expect(lage.warnungen[0].ueberschrift == "Amtliche WARNUNG vor FROST")
    #expect(lage.warnungen[0].text.contains("Frost"))
    #expect(lage.warnungen[0].gueltigBis != nil)

    // Für gespeicherte Orte geht nur die Nummer des Warngebiets hinaus, keine Koordinaten (D042).
    let url = try #require(await gesendet.urls.first)
    let teile = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(teile == [URLQueryItem(name: "warn_cell_id", value: "711000101")])
}

@Test func ausserhalbDeutschlandsKeineWarnungen() async throws {
    let anbieter = BrightSkyAnbieter(abruf: { antwort(Data(#"{"detail":"not covered"}"#.utf8), status: 404, fuer: $0) })
    let lage = try await anbieter.warnlage(fuer: .koordinate(Koordinate(breitengrad: 40.4, laengengrad: -3.7)))
    #expect(lage.warngebiet == nil)
    #expect(lage.warnungen.isEmpty)
}

@Test func warnungenSchwersteZuerst() {
    let jetzt = Date()
    func w(_ k: String, _ s: Warnstufe, _ beginn: TimeInterval) -> Warnung {
        Warnung(kennung: k, art: k, stufe: s, ueberschrift: k, text: "", gueltigVon: jetzt + beginn, gueltigBis: nil)
    }
    let sortiert = Warnung.sortiert([w("a", .gering, 0), w("b", .schwer, 100), w("c", .schwer, 50), w("d", .maessig, 0)])
    #expect(sortiert.map(\.kennung) == ["c", "b", "d", "a"])
}

@Test func standortWirdAufEinenKilometerGerundet() {
    let genau = Koordinate(breitengrad: 52.516_789, laengengrad: 13.377_712)
    #expect(genau.gerundet == Koordinate(breitengrad: 52.52, laengengrad: 13.38))
}

@Test func termineGanztaegigZuerstDannNachBeginn() {
    let t0 = Date(timeIntervalSince1970: 0)
    let sortiert = Termin.sortiert([
        Termin(kennung: "2", titel: "Spät", beginn: t0 + 7200, ende: t0 + 9000, ganztaegig: false),
        Termin(kennung: "1", titel: "Früh", beginn: t0 + 3600, ende: t0 + 5400, ganztaegig: false),
        Termin(kennung: "3", titel: "Feiertag", beginn: t0, ende: t0 + 86400, ganztaegig: true),
    ])
    #expect(sortiert.map(\.titel) == ["Feiertag", "Früh", "Spät"])
}

// MARK: - Weitere Werte (Mein Wetter 2.0, Etappe W1)

@Test func liestWeitereWerteDerStundeUndDerMessung() async throws {
    let anbieter = try anbieterMitBeispieldaten()
    let beginn = try #require(ISO8601DateFormatter().date(from: "2026-12-12T23:00:00Z"))
    let vorhersage = try await anbieter.vorhersage(fuer: berlin, ab: beginn, tage: 7)

    let stunde = try #require(vorhersage.stunden.first?.details)
    #expect(stunde.niederschlag == 0.0)
    #expect(stunde.windgeschwindigkeit == 9.0)
    #expect(stunde.windrichtung == 260)
    #expect(stunde.boeen == 13.7)
    #expect(stunde.luftfeuchte == 89)
    #expect(stunde.taupunkt == -2.6)
    #expect(stunde.luftdruck == 1015.6)
    #expect(stunde.sicht == 47310)
    #expect(stunde.bewoelkung == 100)
    #expect(stunde.sonnenschein == 0)
    #expect(stunde.einstrahlung == 0)

    // Messung: Werte der letzten 10 bzw. 60 Minuten.
    let jetzt = try #require(vorhersage.aktuell.details)
    #expect(jetzt.windgeschwindigkeit == 11.9)
    #expect(jetzt.windrichtung == 70)
    #expect(jetzt.boeen == 14.8)
    #expect(jetzt.niederschlag == 0.0)
    #expect(jetzt.luftfeuchte == 99)
    #expect(jetzt.luftdruck == 1005.9)
    #expect(jetzt.sonnenschein == 0)
    #expect(jetzt.einstrahlung == 0)
}

@Test func zwischenspeicherAusVersion1BleibtLesbar() throws {
    // So sah eine gespeicherte Vorhersage in Version 1.0 aus: ohne „details“.
    let alt = """
    {"abgerufenAm":0,"quelle":"Q","aktuell":{"zeit":0,"temperatur":4,"symbol":"cloudy"},
     "stunden":[{"zeit":0,"temperatur":4,"symbol":"rain","regenwahrscheinlichkeit":70}]}
    """
    let vorhersage = try JSONDecoder().decode(Wettervorhersage.self, from: Data(alt.utf8))
    #expect(vorhersage.stunden.first?.details == nil)
    #expect(vorhersage.aktuell.details == nil)
    #expect(vorhersage.stunden.first?.symbol == .regen)
}

@Test func fehlendeWeitereWerteSindNil() async throws {
    let knapp = Data("""
    {"weather":[{"timestamp":"2026-12-13T00:00:00+01:00","temperature":1.0,"icon":"cloudy","wind_speed":null}]}
    """.utf8)
    let aktuell = Data("""
    {"weather":{"timestamp":"2026-12-13T00:00:00+01:00","temperature":1.0,"icon":"cloudy"}}
    """.utf8)
    let anbieter = BrightSkyAnbieter(abruf: { anfrage in
        antwort(anfrage.url!.path().hasSuffix("current_weather") ? aktuell : knapp, fuer: anfrage)
    })
    let beginn = try #require(ISO8601DateFormatter().date(from: "2026-12-12T23:00:00Z"))
    let vorhersage = try await anbieter.vorhersage(fuer: berlin, ab: beginn, tage: 1)
    #expect(vorhersage.stunden.first?.details == Wetterdetails())
}

// MARK: - Messwerte für das Archiv (Mein Wetter 2.0, W4)

@Test func messwerteNurWeatherUndNurDerZeitraum() async throws {
    let stunden = try beispiel("brightsky-weather")
    let gesendet = Gesendet()
    let anbieter = BrightSkyAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return antwort(stunden, fuer: anfrage)
    }, jetzt: { festeZeit })
    let von = try #require(ISO8601DateFormatter().date(from: "2026-12-13T23:00:00Z"))
    let bis = von.addingTimeInterval(24 * 3600)
    let werte = try await anbieter.messwerte(fuer: berlin, von: von, bis: bis)
    #expect(werte.count == 24)
    #expect(werte.first?.zeit == von)
    #expect(werte.allSatisfy { $0.zeit >= von && $0.zeit < bis })
    let urls = await gesendet.urls
    #expect(urls.count == 1)                                  // kein Abruf des aktuellen Wetters
    #expect(urls.first?.path().hasSuffix("/weather") == true)
}
