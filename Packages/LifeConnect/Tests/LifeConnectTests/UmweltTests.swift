// Tests für Pollenflug (DWD) und Luftqualität (Open-Meteo), Mein Wetter 2.0, Etappe W2.
// Laufen ohne Internet. Beispieldaten: echte Abrufe vom 14.12.2026; in der Luftqualität sind die
// aktuellen Messwerte für den Test geändert (der echte Abruf lieferte überall 0).

import Foundation
import Testing
@testable import LifeConnect

private func beispiel(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beispieldaten"))
    return try Data(contentsOf: url)
}

private var gmt: Calendar {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "GMT")!
    return k
}

@Test func pollenflugWirdGelesen() throws {
    let flug = try DWDPollenAnbieter.lesen(try beispiel("dwd-pollen"))
    #expect(flug.regionen.count == 27)
    let berlin = try #require(flug.region(50))
    #expect(berlin.name == "Brandenburg und Berlin")
    #expect(berlin.werte.count == 8)
    #expect(berlin.werte.first?.art == "Hasel")                       // nach Blütezeit sortiert
    #expect(berlin.werte.contains { $0.art == "Gräser" })              // Umlaute ergänzt
    #expect(berlin.werte.allSatisfy { $0.heute != nil })
    #expect(flug.region(62)?.name == "Harz")
}

@Test func pollenregionAusWarngebiet() throws {
    let flug = try DWDPollenAnbieter.lesen(try beispiel("dwd-pollen"))
    #expect(Pollenflug.bundesland(warngebiet: 711000101) == 11)       // Berlin
    #expect(Pollenflug.bundesland(warngebiet: 803159016) == 3)        // Niedersachsen
    #expect(Pollenflug.bundesland(warngebiet: 12345) == nil)
    #expect(flug.regionen(bundesland: 11).map(\.id) == [50])
    #expect(flug.regionen(bundesland: 3).map(\.id) == [31, 32])
    #expect(flug.regionen(bundesland: 10).map(\.id) == [103])          // Saarland
    #expect(flug.regionen(bundesland: 7).map(\.id) == [101, 102])      // Rheinland-Pfalz ohne Saarland
    #expect(flug.regionen(bundesland: 99).isEmpty)
}

@Test func pollenbelastungStufen() {
    #expect(Pollenbelastung(rawValue: "1-2") == .geringBisMittel)
    #expect(Pollenbelastung.hoch > .mittel)
    #expect(Pollenbelastung.keine.stufe == 0 && Pollenbelastung.hoch.stufe == 6)
}

@Test func pollenAbrufSendetNichtsPersoenliches() async throws {
    let daten = try beispiel("dwd-pollen")
    let gesendet = Gesendet()
    let anbieter = DWDPollenAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    })
    _ = try await anbieter.pollenflug()
    let urls = await gesendet.urls
    #expect(urls == [DWDPollenAnbieter.adresse])
    #expect(urls.first?.query() == nil)
}

@Test func luftqualitaetWirdGelesen() throws {
    let abgerufen = try #require(ISO8601DateFormatter().date(from: "2026-12-14T16:30:00Z"))
    let luft = try OpenMeteoLuftAnbieter.lesen(try beispiel("openmeteo-luft"), abgerufenAm: abgerufen, kalender: gmt)
    #expect(luft.index == 27)
    #expect(luft.guete == .ordentlich)
    #expect(luft.feinstaub10 == 14.2)
    #expect(luft.stickstoffdioxid == 21.5)
    #expect(luft.uvHeute == 0.5)
    #expect(luft.uvMorgen != nil)
}

@Test func luftAbrufSendetNurGerundeteKoordinate() async throws {
    let daten = try beispiel("openmeteo-luft")
    let gesendet = Gesendet()
    let anbieter = OpenMeteoLuftAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    })
    _ = try await anbieter.luftqualitaet(fuer: Koordinate(breitengrad: 52.523456, laengengrad: 13.411111), kalender: gmt)
    let url = try #require(await gesendet.urls.first)
    let teile = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    let gerundet = Koordinate(breitengrad: 52.523456, laengengrad: 13.411111).gerundet
    #expect(teile.contains(URLQueryItem(name: "latitude", value: String(gerundet.breitengrad))))
    #expect(teile.contains(URLQueryItem(name: "longitude", value: String(gerundet.laengengrad))))
    #expect(url.host() == "air-quality-api.open-meteo.com")
}

@Test func stufenFuerLuftUndUV() {
    #expect(Luftguete(index: 0) == .gut)
    #expect(Luftguete(index: 45) == .maessig)
    #expect(Luftguete(index: 130) == .extremSchlecht)
    #expect(UVStufe(index: 2.4) == .niedrig)
    #expect(UVStufe(index: 6.6) == .hoch)
    #expect(UVStufe(index: 11) == .extrem)
}

@Test func umweltDienstFehlerOhneVerbindung() async {
    let anbieter = DWDPollenAnbieter(abruf: { _ in throw URLError(.notConnectedToInternet) })
    await #expect(throws: WetterFehler.keineVerbindung) { try await anbieter.pollenflug() }
}

// MARK: - Modellvergleich (Etappe W5)

@Test func modellvergleichWirdGelesen() throws {
    let v = try OpenMeteoModellAnbieter.lesen(try beispiel("openmeteo-modelle"), abgerufenAm: Date())
    #expect(Set(v.modelle.keys) == Set(Wettermodell.allCases))
    #expect(v.modelle[.icon]?.count == 48)
    #expect(v.modelle[.meteofrance]?.count == 40)            // reicht weniger weit, leere Stunden fallen weg
    let erste = try #require(v.modelle[.gfs]?.first)
    #expect(erste.zeit == ISO8601DateFormatter().date(from: "2026-12-14T00:00:00Z"))
    // Die Modelle liegen im Beispiel je 0,5 Grad auseinander: Spannweite 1,5 Grad, ab Stunde 40 nur noch 1,0.
    let spannweite = v.spannweite
    #expect(spannweite.count == 48)
    #expect(abs(spannweite[0].grad - 1.5) < 0.01)
    #expect(abs(spannweite[45].grad - 1.0) < 0.01)
    let mittel = try #require(v.mittlereSpannweite(von: erste.zeit, bis: erste.zeit.addingTimeInterval(24 * 3600)))
    #expect(abs(mittel - 1.5) < 0.01)
}

@Test func modellAbrufSendetNurGerundeteKoordinateUndAlleModelle() async throws {
    let daten = try beispiel("openmeteo-modelle")
    let gesendet = Gesendet()
    let anbieter = OpenMeteoModellAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        return (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    })
    _ = try await anbieter.vergleich(fuer: Koordinate(breitengrad: 52.523456, laengengrad: 13.411111), tage: 7)
    let url = try #require(await gesendet.urls.first)
    let teile = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    let gerundet = Koordinate(breitengrad: 52.523456, laengengrad: 13.411111).gerundet
    #expect(teile.contains(URLQueryItem(name: "latitude", value: String(gerundet.breitengrad))))
    #expect(teile.contains(URLQueryItem(name: "models", value: "icon_seamless,ecmwf_ifs025,gfs_seamless,meteofrance_seamless")))
    #expect(teile.contains(URLQueryItem(name: "forecast_days", value: "7")))
    #expect(url.host() == "api.open-meteo.com")
}

@Test func modellvergleichOhneModelleIstUnlesbar() {
    let leer = Data(#"{"hourly":{"time":["2026-12-14T00:00"]}}"#.utf8)
    #expect(throws: (any Error).self) { try OpenMeteoModellAnbieter.lesen(leer, abgerufenAm: Date()) }
}

// MARK: - Regenradar und Warnkarte (Etappe W5)

@Test func radarWirdGelesen() throws {
    let bild = try BrightSkyRadarAnbieter.lesen(try beispiel("brightsky-radar"))
    #expect(bild.aufnahmen.count == 3)
    #expect(bild.zeilen == 5 && bild.spalten == 5)
    #expect(bild.ecken.first == Koordinate(breitengrad: 50.2, laengengrad: 8.6))
    #expect(bild.ort.spalte == 2.1)
    // Mitte des Rasters liegt in der Mitte der Ecken.
    let mitte = bild.koordinate(spalte: 2, zeile: 2)
    #expect(abs(mitte.breitengrad - 50.1) < 1e-9 && abs(mitte.laengengrad - 8.7) < 1e-9)
    let suedost = bild.koordinate(spalte: 4, zeile: 4)
    #expect(abs(suedost.breitengrad - 50.0) < 1e-9 && abs(suedost.laengengrad - 8.8) < 1e-9)
    // Am Ort (2/2) regnet es erst in der dritten Aufnahme: 0,25 mm in 5 Minuten = 3 mm/h.
    #expect(bild.regenAmOrt(bild.aufnahmen[0]) == 0)
    #expect(abs(bild.regenAmOrt(bild.aufnahmen[2]) - 3) < 1e-9)
    #expect(bild.regenBeginn(ab: bild.aufnahmen[0].zeit) == bild.aufnahmen[2].zeit)
    #expect(bild.regenBeginn(ab: bild.aufnahmen[2].zeit.addingTimeInterval(600)) == nil)
}

@Test func radarAbrufSendetNurGerundeteKoordinate() async throws {
    let daten = try beispiel("brightsky-radar")
    let gesendet = Gesendet()
    let anbieter = BrightSkyRadarAnbieter(abruf: { anfrage in
        await gesendet.merke(anfrage.url!)
        #expect(anfrage.value(forHTTPHeaderField: "Accept-Encoding")?.contains("gzip") == true)
        return (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    })
    _ = try await anbieter.radar(um: Koordinate(breitengrad: 52.523456, laengengrad: 13.411111), umkreisMeter: 40_000)
    let url = try #require(await gesendet.urls.first)
    let teile = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    let gerundet = Koordinate(breitengrad: 52.523456, laengengrad: 13.411111).gerundet
    #expect(teile.contains(URLQueryItem(name: "lat", value: String(gerundet.breitengrad))))
    #expect(teile.contains(URLQueryItem(name: "lon", value: String(gerundet.laengengrad))))
    #expect(teile.contains(URLQueryItem(name: "distance", value: "40000")))
    #expect(url.host() == "api.brightsky.dev")
}

@Test func warnkartenKachel() throws {
    let url = DWDWarnkarte.kachel(x: 0, y: 0, z: 0)
    let teile = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(teile.contains(URLQueryItem(name: "bbox", value: "-20037508.343,-20037508.343,20037508.343,20037508.343")))
    #expect(teile.contains(URLQueryItem(name: "layers", value: "dwd:Warnungen_Gemeinden_vereinigt")))
    #expect(url.host() == "maps.dwd.de")
    // Kachel 1/1 bei Zoom 1 ist die südöstliche Viertel-Welt.
    let viertel = try #require(URLComponents(url: DWDWarnkarte.kachel(x: 1, y: 1, z: 1), resolvingAgainstBaseURL: false)?.queryItems)
    #expect(viertel.contains(URLQueryItem(name: "bbox", value: "0.000,-20037508.343,20037508.343,0.000")))
}
