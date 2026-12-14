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

// MARK: - Reisewetter (Etappe W6)

@Test func reisewetterWirdGelesen() throws {
    let tage = try OpenMeteoReiseAnbieter.lesen(try beispiel("openmeteo-reise"), art: .vorhersage)
    #expect(tage.map(\.tag) == ["2026-12-20", "2026-12-21", "2026-12-22"])
    #expect(tage[1].symbol == .regen && tage[1].regen == 3.2 && tage[1].regenwahrscheinlichkeit == 80)
    #expect(tage[2].symbol == .klarTag)
    #expect(OpenMeteoReiseAnbieter.symbol(wmo: 95) == .gewitter)
    #expect(OpenMeteoReiseAnbieter.symbol(wmo: 73) == .schnee)
}

/// Antwortet je nach Adresse mit Vorhersage oder Archiv für genau die angefragten Tage.
private actor Reiseabrufe {
    var urls: [URL] = []
    func merke(_ url: URL) { urls.append(url) }
}

@Test func reisewetterTeiltInVorhersageUndDurchschnitt() async throws {
    let gesendet = Reiseabrufe()
    let utc: Calendar = {
        var k = Calendar(identifier: .gregorian)
        k.timeZone = TimeZone(identifier: "UTC")!
        return k
    }()
    let heute = utc.date(from: DateComponents(year: 2026, month: 12, day: 14))!
    let anbieter = OpenMeteoReiseAnbieter(abruf: { anfrage in
        let url = anfrage.url!
        await gesendet.merke(url)
        let q = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
        let start = q.first { $0.name == "start_date" }!.value!
        let ende = q.first { $0.name == "end_date" }!.value!
        var tage: [String] = []
        var d = OpenMeteoReiseAnbieter.datum(start, kalender: utc)!
        let e = OpenMeteoReiseAnbieter.datum(ende, kalender: utc)!
        while d <= e { tage.append(OpenMeteoReiseAnbieter.tagText(d, kalender: utc)); d = utc.date(byAdding: .day, value: 1, to: d)! }
        func jahr(_ t: String) -> Double { Double(Int(t.prefix(4))! - 2020) }   // je Jahr andere Werte, damit das Mittel prüfbar ist
        let json: [String: Any] = ["daily": ["time": tage, "temperature_2m_max": tage.map { 10 + jahr($0) },
                                             "temperature_2m_min": tage.map { jahr($0) }, "precipitation_sum": tage.map { _ in 1.0 }]]
        let daten = try JSONSerialization.data(withJSONObject: json)
        return (daten, HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }, jetzt: { heute })
    // 27.12.2026 bis 2.1.2027: 3 Tage Vorhersage (27.–29.12.), 4 Tage Durchschnitt.
    let von = utc.date(from: DateComponents(year: 2026, month: 12, day: 27))!
    let bis = utc.date(from: DateComponents(year: 2027, month: 1, day: 2))!
    let tage = try await anbieter.reisewetter(fuer: Koordinate(breitengrad: 41.39, laengengrad: 2.17), von: von, bis: bis, kalender: utc)
    #expect(tage.count == 7)
    #expect(tage.prefix(3).allSatisfy { $0.art == .vorhersage })
    #expect(tage[3].tag == "2026-12-30" && tage[3].art == .durchschnitt(jahre: 3))
    // Vorjahre 2025, 2024, 2023 → Höchstwerte 15, 14, 13 → Mittel 14.
    #expect(tage[3].hoechst == 14)
    // Der 1.1.2027 kommt aus 2026, 2025, 2024 → 16, 15, 14 → 15.
    #expect(tage.first { $0.tag == "2027-01-01" }?.hoechst == 15)
    let urls = await gesendet.urls
    #expect(urls.count == 4)                       // 1 × Vorhersage, 3 × Archiv
    #expect(urls.filter { $0.host() == "archive-api.open-meteo.com" }.count == 3)
}

// MARK: - Orte ohne DWD-Station (Etappe W6)

@Test func openMeteoWetterWirdGelesen() throws {
    let v = try OpenMeteoWetterAnbieter.lesen(try beispiel("openmeteo-wetter"), abgerufenAm: Date())
    #expect(v.stunden.count == 24)
    #expect(v.stunden.allSatisfy { $0.temperatur != nil })
    #expect(v.quelle.contains("Open-Meteo"))
    // Mittags in der Sahara: Tagsymbol, volle Sonne, Strahlung in kWh/m².
    let mittag = v.stunden[12]
    #expect(mittag.symbol != .klarNacht && mittag.symbol != .teilsBewoelktNacht)
    #expect(mittag.details?.sonnenschein == 60)
    #expect((mittag.details?.einstrahlung ?? 0) < 2)
    #expect(OpenMeteoWetterAnbieter.symbol(wmo: 0, tag: false) == .klarNacht)
}

private struct FesterAnbieter: Wetteranbieter {
    let fehler: WetterFehler?
    let quelle: String
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        if let fehler { throw fehler }
        return Wettervorhersage(abgerufenAm: ab, aktuell: AktuellesWetter(zeit: ab, temperatur: 1, symbol: .bewoelkt),
                                stunden: [], quelle: quelle)
    }
}

@Test func ersatzNurBeiFehlenderStation() async throws {
    let ort = Koordinate(breitengrad: 23, laengengrad: 10)
    let ohneStation = WeltweiterWetteranbieter(haupt: FesterAnbieter(fehler: .dienstNichtErreichbar(status: 404), quelle: "DWD"),
                                               ersatz: FesterAnbieter(fehler: nil, quelle: "OM"))
    #expect(try await ohneStation.vorhersage(fuer: ort, ab: Date(), tage: 1).quelle == "OM")
    let mitStation = WeltweiterWetteranbieter(haupt: FesterAnbieter(fehler: nil, quelle: "DWD"), ersatz: FesterAnbieter(fehler: nil, quelle: "OM"))
    #expect(try await mitStation.vorhersage(fuer: ort, ab: Date(), tage: 1).quelle == "DWD")
    // Andere Fehler (z. B. kein Internet) bleiben Fehler; ausgeschalteter Ersatz auch.
    let offline = WeltweiterWetteranbieter(haupt: FesterAnbieter(fehler: .keineVerbindung, quelle: "DWD"), ersatz: FesterAnbieter(fehler: nil, quelle: "OM"))
    await #expect(throws: WetterFehler.keineVerbindung) { try await offline.vorhersage(fuer: ort, ab: Date(), tage: 1) }
    let aus = WeltweiterWetteranbieter(haupt: FesterAnbieter(fehler: .dienstNichtErreichbar(status: 404), quelle: "DWD"),
                                       ersatz: FesterAnbieter(fehler: nil, quelle: "OM"), ersatzErlaubt: { false })
    await #expect(throws: WetterFehler.dienstNichtErreichbar(status: 404)) { try await aus.vorhersage(fuer: ort, ab: Date(), tage: 1) }
}

// MARK: - Route (Etappe W6)

@Test func wegpunkteGleichmaessigUeberDieStrecke() {
    // Gerade Linie Frankfurt → etwa Würzburg, 2 Stunden.
    let a = Koordinate(breitengrad: 50.1, laengengrad: 8.7)
    let b = Koordinate(breitengrad: 49.8, laengengrad: 9.9)
    let mitte = Koordinate(breitengrad: 49.95, laengengrad: 9.3)
    let route = Route(linie: [a, mitte, b], laenge: 100_000, dauer: 7200)
    let punkte = route.wegpunkte(abstand: 1800)
    #expect(punkte.count == 5)                               // Start, 30, 60, 90 Minuten, Ziel
    #expect(punkte.first?.koordinate == a && punkte.last?.koordinate == b)
    #expect(punkte.map(\.sekunden) == [0, 1800, 3600, 5400, 7200])
    #expect(punkte[2].strecke == 50_000)
    #expect(abs(punkte[2].koordinate.breitengrad - 49.95) < 0.01)
    // Lange Strecke: höchstens 12 Punkte.
    #expect(Route(linie: [a, b], laenge: 900_000, dauer: 36_000).wegpunkte(abstand: 1800).count == 12)
    #expect(abs(Route.abstand(a, b) - 91_000) < 3_000)
}

// MARK: - Neue Inhalte der Austauschablage (Etappe W7)

@Test func neueInhalteWerdenGespeichertUndAufgeraeumt() throws {
    let jetzt = Date(timeIntervalSince1970: 1_800_000_000)
    var m = Meldungen(app: .meinWetter, geschriebenAm: jetzt)
    m.garten = [GartenKurzinfo(ort: "Garten", giessenLiter: 10, begruendung: "trocken", frost: nil, stand: jetzt),
                GartenKurzinfo(ort: "Alt", giessenLiter: 0, begruendung: "", frost: nil, stand: jetzt.addingTimeInterval(-2 * 86_400))]
    m.trainingsfenster = [Trainingsfenster(sportart: "Radfahren", ort: "Zuhause", beginn: jetzt, ende: jetzt.addingTimeInterval(7200)),
                          Trainingsfenster(sportart: "Wandern", ort: "Zuhause", beginn: jetzt.addingTimeInterval(-7200), ende: jetzt.addingTimeInterval(-60))]
    m.reise = ReiseKurzinfo(ziel: "Barcelona", von: jetzt, bis: jetzt.addingTimeInterval(86_400),
                            tage: [.init(tag: "2027-01-15", hoechst: 15, tiefst: 8, regen: 0.2, istVorhersage: true)], stand: jetzt)
    let ordner = FileManager.default.temporaryDirectory.appending(path: "Ablage-\(UUID())")
    let ablage = OrdnerAblage(ordner: ordner)
    try ablage.schreiben(m.aufgeraeumt(jetzt: jetzt))
    let gelesen = try #require(ablage.lesenAlle().first)
    #expect(gelesen.garten?.map(\.ort) == ["Garten"])
    #expect(gelesen.trainingsfenster?.map(\.sportart) == ["Radfahren"])
    #expect(gelesen.reise?.tage.first?.hoechst == 15)
    #expect(m.aufgeraeumt(jetzt: jetzt.addingTimeInterval(3 * 86_400)).reise == nil)
    // Alte Datei ohne die neuen Felder bleibt lesbar.
    let alt = #"{"version":1,"appNummer":"A10","geschriebenAm":"2026-12-01T10:00:00Z","aufgaben":[],"mitteilungen":[]}"#
    try Data(alt.utf8).write(to: ordner.appending(path: "A10.json"))
    #expect(ablage.lesenAlle().first?.garten == nil)
    try? FileManager.default.removeItem(at: ordner)
}
