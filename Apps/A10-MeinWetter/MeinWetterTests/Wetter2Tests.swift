// Logik-Tests für Mein Wetter 2.0, Etappe W1: berechnete Werte, Kacheln, Rolle eines Ortes.
// Laufen ohne Internet mit erfundenen Daten.

import Foundation
import LifeAI
import LifeConnect
import LifeBackup
import LifeNotify
import SwiftData
import Testing
@testable import MeinWetter
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

private var kalender: Calendar {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return k
}

/// 13.12.2026, 0 Uhr in Berlin.
private let beginn = Date(timeIntervalSince1970: 1_797_116_400)

private func stunde(_ h: Int, regen: Int? = nil, _ details: Wetterdetails) -> Wetterstunde {
    Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: 5, symbol: .bewoelkt,
                 regenwahrscheinlichkeit: regen, details: details)
}

private func symbolVorhanden(_ name: String) -> Bool {
    #if canImport(UIKit)
    UIImage(systemName: name) != nil
    #else
    NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil
    #endif
}

// MARK: - Gefühlte Temperatur

@Test func gefuehltOhneWindUndBeiMildemWetterGleichDerTemperatur() {
    #expect(Wetterrechnung.gefuehlteTemperatur(temperatur: 5, wind: 3, luftfeuchte: 80) == 5)
    #expect(Wetterrechnung.gefuehlteTemperatur(temperatur: 18, wind: 30, luftfeuchte: 50) == 18)
    #expect(Wetterrechnung.gefuehlteTemperatur(temperatur: nil, wind: 30, luftfeuchte: 50) == nil)
}

@Test func windchillMachtKaelterNachTabelle() throws {
    // Vergleichswert der Windchill-Tabelle: 0 °C bei 20 km/h ≈ −5,2 °C.
    let wert = try #require(Wetterrechnung.gefuehlteTemperatur(temperatur: 0, wind: 20, luftfeuchte: 80))
    #expect(abs(wert - -5.2) < 0.1)
}

@Test func hitzeindexMachtWaermerNachTabelle() throws {
    // Vergleichswert: 32 °C bei 60 % Feuchte ≈ 38 °C (Hitzeindex-Tabelle des US-Wetterdienstes: 90 °F/60 % → 100 °F).
    let wert = try #require(Wetterrechnung.gefuehlteTemperatur(temperatur: 32.2, wind: 5, luftfeuchte: 60))
    #expect(abs(wert - 37.8) < 0.6)
}

// MARK: - Wind, Luftdruck, nächste Stunde, Sonne

@Test func windrichtungAlsHimmelsrichtung() {
    #expect(Wetterrechnung.windrichtung(0) == "N")
    #expect(Wetterrechnung.windrichtung(250) == "W")
    #expect(Wetterrechnung.windrichtung(225) == "SW")
    #expect(Wetterrechnung.windrichtung(359) == "N")
    #expect(Wetterrechnung.windrichtung(-45) == "NW")
    #expect(Wetterrechnung.windrichtungGesprochen(135) == "Südost")
    #expect(Wetterrechnung.windrichtung(nil) == nil)
}

@Test func drucktendenzNachDreiStunden() {
    let jetzt = beginn.addingTimeInterval(10 * 3600 + 20 * 60)   // 10:20 Uhr
    let steigt = [stunde(10, Wetterdetails(luftdruck: 1010)), stunde(13, Wetterdetails(luftdruck: 1012))]
    let faellt = [stunde(10, Wetterdetails(luftdruck: 1010)), stunde(13, Wetterdetails(luftdruck: 1008.5))]
    let bleibt = [stunde(10, Wetterdetails(luftdruck: 1010)), stunde(13, Wetterdetails(luftdruck: 1010.4))]
    #expect(Wetterrechnung.drucktendenz(stunden: steigt, jetzt: jetzt, kalender: kalender) == .steigend)
    #expect(Wetterrechnung.drucktendenz(stunden: faellt, jetzt: jetzt, kalender: kalender) == .fallend)
    #expect(Wetterrechnung.drucktendenz(stunden: bleibt, jetzt: jetzt, kalender: kalender) == .gleichbleibend)
    #expect(Wetterrechnung.drucktendenz(stunden: [], jetzt: jetzt, kalender: kalender) == nil)
}

@Test func naechsteStundeMitUndOhneRegen() throws {
    let jetzt = beginn.addingTimeInterval(10 * 3600 + 20 * 60)   // 10:20 Uhr → nächste Stunde 11 Uhr
    let stunden = [stunde(10, regen: 90, Wetterdetails(niederschlag: 2)),
                   stunde(11, regen: 60, Wetterdetails(niederschlag: 0.4))]
    let naechste = try #require(Wetterrechnung.naechsteStunde(stunden: stunden, jetzt: jetzt, kalender: kalender))
    #expect(naechste.regnet)
    #expect(naechste.text == "Regen erwartet: 0,4 mm, 60 %")

    let trocken = Wetterrechnung.NaechsteStunde(menge: 0, wahrscheinlichkeit: 10)
    #expect(!trocken.regnet)
    #expect(trocken.text == "Kein Regen erwartet")
}

@Test func tagessummenFuerSonneRegenUndBoeen() {
    let stunden = [stunde(11, Wetterdetails(niederschlag: 0.5, boeen: 30, sonnenschein: 60)),
                   stunde(12, Wetterdetails(niederschlag: 1.0, boeen: 45, sonnenschein: 30)),
                   stunde(25, Wetterdetails(niederschlag: 9, boeen: 80, sonnenschein: 60))]   // schon morgen
    #expect(Wetterrechnung.sonnenstunden(stunden: stunden, am: beginn, kalender: kalender) == 1.5)
    #expect(Wetterrechnung.niederschlagssumme(stunden: stunden, am: beginn, kalender: kalender) == 1.5)
    #expect(Wetterrechnung.staerksteBoee(stunden: stunden, am: beginn, kalender: kalender) == 45)
    #expect(Wetterrechnung.sonnenstunden(stunden: [], am: beginn, kalender: kalender) == nil)
}

@Test func anzeigeDerNeuenWerte() {
    #expect(Anzeige.millimeter(0.4) == "0,4 mm")
    #expect(Anzeige.kmh(12.4) == "12 km/h")
    #expect(Anzeige.hektopascal(1012.6) == "1013 hPa")
    #expect(Anzeige.sicht(800) == "800 m")
    #expect(Anzeige.sicht(24_400) == "24 km")
    #expect(Anzeige.stunden(2.5) == "2,5 Std.")
    #expect(Anzeige.stunden(3) == "3 Std.")
    #expect(Anzeige.prozent(nil) == "–")
}

// MARK: - Kacheln

@Test func kachelnStandardAlleSichtbar() {
    #expect(KachelAuswahl.standard.sichtbar == WetterKachel.allCases)
}

@Test func kachelnAusblendenVerschiebenUndSpeicherform() {
    var auswahl = KachelAuswahl.standard
    auswahl.setze(.wind, sichtbar: false)
    auswahl.verschiebe(von: IndexSet(integer: WetterKachel.allCases.firstIndex(of: .tage)!), nach: 0)
    #expect(auswahl.sichtbar.first == .tage)
    #expect(!auswahl.sichtbar.contains(.wind))
    #expect(auswahl.text.hasPrefix("tage,"))
    #expect(auswahl.text.contains("-wind"))
    #expect(KachelAuswahl(text: auswahl.text) == auswahl)
}

@Test func kachelnUnbekannteUndNeueKacheln() {
    // „gewitter“ gibt es nicht; fehlende Kacheln kommen sichtbar ans Ende.
    let auswahl = KachelAuswahl(text: "gewitter,-sonne,tage,tage")
    #expect(auswahl.reihenfolge.first == .sonne)
    #expect(auswahl.reihenfolge[1] == .tage)
    #expect(auswahl.reihenfolge.count == WetterKachel.allCases.count)
    #expect(!auswahl.istSichtbar(.sonne))
    #expect(auswahl.istSichtbar(.wind))
}

@MainActor @Test func kachelEinstellungenWerdenGespeichert() {
    let speicher = UserDefaults(suiteName: "Kacheln-\(UUID().uuidString)")!
    let einstellungen = KachelEinstellungen(speicher: speicher)
    einstellungen.auswahl.setze(.luft, sichtbar: false)
    #expect(!KachelEinstellungen(speicher: speicher).auswahl.istSichtbar(.luft))
    einstellungen.zuruecksetzen()
    #expect(KachelEinstellungen(speicher: speicher).auswahl == .standard)
}

@Test func jedeKachelUndRolleHatEinSymbol() {
    #expect(WetterKachel.allCases.allSatisfy { symbolVorhanden($0.symbol) })
    #expect(OrtRolle.allCases.allSatisfy { symbolVorhanden($0.symbol) && symbolVorhanden($0.symbolGefuellt) })
}

// MARK: - Rolle eines Ortes

@MainActor @Test func rolleSetzenUndMitSichern() throws {
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let orte = OrteDienst(kontext: kontext)
    let garten = orte.hinzufuegen(Ortstreffer(name: "Musterdorf", zusatz: nil, koordinate: Koordinate(breitengrad: 51.2, laengengrad: 9.3)))
    #expect(garten.ortRolle == nil)
    orte.setzeRolle(.garten, fuer: garten)
    #expect(garten.rolle == "garten")

    let daten = try OrteSicherung.exportieren(kontext)
    DatenLoeschen.alles(in: kontext)
    try OrteSicherung.wiederherstellen(daten, datenVersion: OrteSicherung.datenVersion, in: kontext)
    #expect(orte.orteZumWischen().first?.ortRolle == .garten)
}

@MainActor @Test func alteSicherungOhneRolleBleibtLesbar() throws {
    let alt = Data("""
    {"orte":[{"name":"Musterstadt","breitengrad":50.1,"laengengrad":8.7,"istWohnort":true,"reihenfolge":0,
              "ohneWarngebiet":false,"angelegtAm":"2026-12-13T10:00:00Z"}]}
    """.utf8)
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    try OrteSicherung.wiederherstellen(alt, datenVersion: 1, in: kontext)
    let ort = try #require(OrteDienst(kontext: kontext).orteZumWischen().first)
    #expect(ort.name == "Musterstadt")
    #expect(ort.ortRolle == nil)
}

// MARK: - Aufbereitung im ViewModel

@MainActor @Test func viewModelNimmtMessungSonstLaufendeStunde() async throws {
    let jetzt = beginn.addingTimeInterval(10 * 3600 + 20 * 60)
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let ort = OrteDienst(kontext: kontext).hinzufuegen(Ortstreffer(name: "Musterstadt", zusatz: nil,
                                                                   koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)))
    let vorhersage = Wettervorhersage(
        abgerufenAm: jetzt,
        aktuell: AktuellesWetter(zeit: jetzt, temperatur: 0, symbol: .bewoelkt),   // Messung ohne weitere Werte
        stunden: [stunde(10, Wetterdetails(windgeschwindigkeit: 20, luftfeuchte: 80))],
        quelle: "Test")
    let dienst = WetterDienst(anbieter: FesterAnbieter(vorhersage: vorhersage), warnAnbieter: BeispielAnbieter(),
                              kontext: kontext, jetzt: { jetzt }, kalender: kalender)
    let viewModel = WetterViewModel(dienst: dienst, abfrage: Ortsabfrage(ort), kalender: kalender, jetzt: { jetzt })
    await viewModel.aktualisieren(erzwingen: true)
    #expect(viewModel.jetztDetails?.windgeschwindigkeit == 20)
    let gefuehlt = try #require(viewModel.gefuehlteTemperatur)
    #expect(gefuehlt < -4)
}

private struct FesterAnbieter: Wetteranbieter {
    let vorhersage: Wettervorhersage
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage { vorhersage }
}

// MARK: - Sonne und Mond (Etappe W2)

private let berlin = Koordinate(breitengrad: 52.52, laengengrad: 13.405)

private func zeit(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }

@Test func sonnenzeitenBerlinImSommerUndWinter() throws {
    // Vergleichswerte (timeanddate.com, Berlin): 21.6.2026 Aufgang 04:43, Untergang 21:33 MESZ;
    // 14.12.2026 Aufgang 08:10, Untergang 15:52 MEZ. Erlaubt: ±3 Minuten.
    let sommer = Astronomie.sonne(am: zeit("2026-06-21T10:00:00Z"), koordinate: berlin, kalender: kalender)
    #expect(abs(try #require(sommer.aufgang).timeIntervalSince(zeit("2026-06-21T02:43:00Z"))) < 180)
    #expect(abs(try #require(sommer.untergang).timeIntervalSince(zeit("2026-06-21T19:33:00Z"))) < 180)

    let winter = Astronomie.sonne(am: zeit("2026-12-14T10:00:00Z"), koordinate: berlin, kalender: kalender)
    #expect(abs(try #require(winter.aufgang).timeIntervalSince(zeit("2026-12-14T07:10:00Z"))) < 180)
    #expect(abs(try #require(winter.untergang).timeIntervalSince(zeit("2026-12-14T14:52:00Z"))) < 180)
    #expect(try #require(winter.daemmerungBeginn) < winter.aufgang!)
    #expect(try #require(winter.daemmerungEnde) > winter.untergang!)
    #expect(try #require(sommer.tageslaenge) > 16 * 3600)
}

@Test func polarnachtOhneSonnenaufgang() {
    let tromsoe = Koordinate(breitengrad: 69.65, laengengrad: 18.96)
    let tag = Astronomie.sonne(am: zeit("2026-12-21T10:00:00Z"), koordinate: tromsoe, kalender: kalender)
    #expect(tag.aufgang == nil)
    #expect(tag.tageslaenge == nil)
}

@Test func mondphasenAnBekanntenTagen() {
    // Vollmond 25.1.2024 17:54 UTC, Neumond 11.1.2024 11:57 UTC.
    let voll = Astronomie.mond(am: zeit("2024-01-25T18:00:00Z"))
    #expect(voll.phase == .vollmond)
    #expect(voll.beleuchtung > 0.98)
    let neu = Astronomie.mond(am: zeit("2024-01-11T12:00:00Z"))
    #expect(neu.phase == .neumond)
    #expect(neu.beleuchtung < 0.02)
    #expect(abs(neu.naechsterVollmond.timeIntervalSince(zeit("2024-01-25T17:54:00Z"))) < 18 * 3600)
    #expect(Astronomie.Mondphase.allCases.allSatisfy { symbolVorhanden($0.symbol) })
}

@Test func anzeigeVonUhrzeitUndDauer() {
    var k = kalender
    k.locale = Locale(identifier: "de_DE")
    #expect(Anzeige.dauer(7 * 3600 + 42 * 60) == "7 Std. 42 Min.")
    #expect(Anzeige.dauer(nil) == "–")
    #expect(Anzeige.uhrzeit(nil) == "–")
}

// MARK: - Pollenflug und Luftqualität (Etappe W2)

private final class ZaehlenderPollen: Pollenanbieter, @unchecked Sendable {
    var abrufe = 0
    var fehler: WetterFehler?
    func pollenflug() async throws(WetterFehler) -> Pollenflug {
        abrufe += 1
        if let fehler { throw fehler }
        return try await BeispielPollen().pollenflug()
    }
}

@MainActor @Test func pollenWerdenZwischengespeichertUndBleibenOhneInternet() async throws {
    var jetzt = beginn
    let anbieter = ZaehlenderPollen()
    let dienst = UmweltDienst(pollen: anbieter, luft: BeispielLuft(),
                              quellen: QuellenEinstellungen(speicher: UserDefaults(suiteName: "Q-\(UUID())")!), jetzt: { jetzt })
    _ = try await dienst.pollenflug()
    _ = try await dienst.pollenflug()
    #expect(anbieter.abrufe == 1)
    jetzt = beginn.addingTimeInterval(4 * 3600)
    anbieter.fehler = .keineVerbindung
    let flug = try await dienst.pollenflug()          // alter Stand statt Fehler
    #expect(anbieter.abrufe == 2)
    #expect(flug.regionen.count == 3)
}

@MainActor @Test func ausgeschalteteQuelleWirdNichtAbgefragt() async {
    let anbieter = ZaehlenderPollen()
    let quellen = QuellenEinstellungen(speicher: UserDefaults(suiteName: "Q-\(UUID())")!)
    quellen.pollenAn = false
    quellen.luftAn = false
    quellen.polarlichtAn = false
    quellen.modelleAn = false
    quellen.radarAn = false
    quellen.weltweitAn = false
    let dienst = UmweltDienst(pollen: anbieter, luft: BeispielLuft(), quellen: quellen)
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) { try await dienst.pollenflug() }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) {
        try await dienst.luftqualitaet(fuer: Koordinate(breitengrad: 50, laengengrad: 8), kalender: kalender)
    }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) {
        try await dienst.modellvergleich(fuer: Koordinate(breitengrad: 50, laengengrad: 8))
    }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) {
        try await dienst.regenradar(um: Koordinate(breitengrad: 50, laengengrad: 8))
    }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) {
        try await dienst.reisewetter(fuer: Koordinate(breitengrad: 41, laengengrad: 2), von: beginn, bis: beginn, kalender: kalender)
    }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) { try await dienst.kpVorhersage() }
    await #expect(throws: UmweltDienst.Fehler.abgeschaltet) { try await dienst.polarlichtkarte() }
    #expect(anbieter.abrufe == 0)
}

@Test func pollenregionWahl() async throws {
    let flug = try await BeispielPollen().pollenflug()
    // Hessen hat zwei Teilregionen: erst Auswahl, nach der Wahl die Region.
    guard case .auswahl(let moegliche) = UmweltDienst.region(in: flug, warngebiet: 806_412_000, gewaehlt: nil) else {
        Issue.record("Auswahl erwartet"); return
    }
    #expect(moegliche.map(\.id) == [91, 92])
    #expect(UmweltDienst.region(in: flug, warngebiet: 806_412_000, gewaehlt: 92) == .region(moegliche[1]))
    // Berlin: nur eine Region.
    guard case .region(let berlin) = UmweltDienst.region(in: flug, warngebiet: 711_000_101, gewaehlt: nil) else {
        Issue.record("Region erwartet"); return
    }
    #expect(berlin.id == 50)
    #expect(UmweltDienst.region(in: flug, warngebiet: nil, gewaehlt: nil) == .nichtInDeutschland)
}

@MainActor @Test func pollenregionWirdGemerktUndGesichert() throws {
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let orte = OrteDienst(kontext: kontext)
    let ort = orte.hinzufuegen(Ortstreffer(name: "Musterstadt", zusatz: nil, koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)))
    orte.setzePollenregion(92, fuerKennung: ort.kennung)
    let daten = try OrteSicherung.exportieren(kontext)
    DatenLoeschen.alles(in: kontext)
    try OrteSicherung.wiederherstellen(daten, datenVersion: OrteSicherung.datenVersion, in: kontext)
    #expect(orte.orteZumWischen().first?.pollenregion == 92)
}

@Test func anzeigeLuftUndUV() {
    #expect(Anzeige.mikrogramm(14.4) == "14 µg/m³")
    #expect(Anzeige.uv(3.2) == "3 (mäßig)")
    #expect(Anzeige.uv(nil) == "–")
}

// MARK: - Garten (Etappe W3)

@Test func verdunstungWieImFAOBeispiel() {
    // FAO-56, Beispiel 8: 20° Süd, 3. September → Ra 32,2 MJ/m².
    #expect(abs(Gartenrechnung.strahlungObenAuf(breite: -20, tagImJahr: 246) - 32.2) < 0.2)
    // FAO-56, Beispiel 18: Brüssel, 6. Juli → ET₀ 3,9 mm.
    let et0 = Gartenrechnung.verdunstung(tmax: 21.5, tmin: 12.3, ea: 1.409, rs: 22.07, u2: 2.078,
                                         breite: 50.8, tagImJahr: 187, druck: 100.1)
    #expect(abs(et0 - 3.9) < 0.15)
    // Ohne Einstrahlung: Hargreaves liefert einen Wert in derselben Größenordnung.
    let geschaetzt = Gartenrechnung.verdunstungNachHargreaves(tmax: 21.5, tmin: 12.3, breite: 50.8, tagImJahr: 187)
    #expect((2.5...5.5).contains(geschaetzt))
}

/// Fünf Sommertage ab drei Tagen vor `beginn`: warm, sonnig, Regen je Stunde wie angegeben.
private func sommertage(regenJeStunde: Double) -> [Wetterstunde] {
    (-72..<48).map { h in
        let uhrzeit = ((h % 24) + 24) % 24
        let tag = (6...19).contains(uhrzeit)
        return Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: tag ? 27 : 15,
                            symbol: .klarTag, regenwahrscheinlichkeit: regenJeStunde > 0 ? 80 : 0,
                            details: Wetterdetails(niederschlag: regenJeStunde, windgeschwindigkeit: 10, taupunkt: 10,
                                                   luftdruck: 1015, einstrahlung: tag ? 0.55 : 0))
    }
}

@Test func giessempfehlungNachWasserbilanz() throws {
    let trocken = try #require(Gartenrechnung.giessempfehlung(stunden: sommertage(regenJeStunde: 0), heute: beginn,
                                                              breite: 52.5, kalender: kalender))
    #expect(trocken.regenVorher == 0)
    #expect(trocken.verdunstungVorher > 5)
    #expect(trocken.menge >= 10 && trocken.menge <= 25 && trocken.menge % 5 == 0)
    #expect(trocken.text == "Heute gießen: etwa \(trocken.menge) l/m²")

    let nass = try #require(Gartenrechnung.giessempfehlung(stunden: sommertage(regenJeStunde: 0.5), heute: beginn,
                                                           breite: 52.5, kalender: kalender))
    #expect(nass.menge == 0)
    #expect(nass.text == "Heute nicht gießen")
    #expect(nass.begruendung == "Es kommt genug Regen.")

    // Ohne die vergangenen Tage gibt es keine Empfehlung.
    let nurZukunft = sommertage(regenJeStunde: 0).filter { $0.zeit >= beginn }
    #expect(Gartenrechnung.giessempfehlung(stunden: nurZukunft, heute: beginn, breite: 52.5, kalender: kalender) == nil)
}

@Test func frostUndBodenfrost() {
    let abends = beginn.addingTimeInterval(18 * 3600)
    func nacht(_ t: Double, taupunkt: Double) -> [Wetterstunde] {
        (18..<36).map { Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval($0) * 3600), temperatur: $0 == 30 ? t : t + 3,
                                     symbol: .klarNacht, regenwahrscheinlichkeit: 0, details: Wetterdetails(taupunkt: taupunkt)) }
    }
    #expect(Gartenrechnung.frost(stunden: nacht(-3, taupunkt: -5), jetzt: abends, kalender: kalender) == .frost(tiefstwert: -3))
    #expect(Gartenrechnung.frost(stunden: nacht(2, taupunkt: -1), jetzt: abends, kalender: kalender) == .bodenfrost(tiefstwert: 2))
    #expect(Gartenrechnung.frost(stunden: nacht(2, taupunkt: 1), jetzt: abends, kalender: kalender) == .keiner)
    #expect(Gartenrechnung.Frost.frost(tiefstwert: -3).text == "Frost bis -3°")
}

@Test func gartenKachelNurBeiRolleGarten() {
    #expect(WetterKachel.allCases.contains(.garten))
    #expect(KachelAuswahl.standard.sichtbar.contains(.garten))
    #expect(KachelAuswahl.standard.sichtbar.contains(.sport))
}

// MARK: - Sport (Etappe W3)

/// Drei Tage ab `beginn` (13.12., Berlin): mild, Wind wie angegeben.
private func sporttage(wind: Double, temperatur: Double = 8) -> [Wetterstunde] {
    (0..<72).map { Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval($0) * 3600), temperatur: temperatur,
                                symbol: .bewoelkt, regenwahrscheinlichkeit: 10,
                                details: Wetterdetails(niederschlag: 0, windgeschwindigkeit: wind, boeen: wind + 10)) }
}


@Test func sportfensterBeiGutemWetterNurTagsueber() {
    let ergebnis = Sportrechnung.suche(stunden: sporttage(wind: 10), grenzen: Sportart.radfahren.standard,
                                       jetzt: beginn, koordinate: berlin, kalender: kalender)
    #expect(ergebnis.fenster.count == 3)
    #expect(ergebnis.fenster == ergebnis.fenster.sorted { $0.beginn < $1.beginn })
    for f in ergebnis.fenster {
        #expect(f.ende.timeIntervalSince(f.beginn) == 2 * 3600)
        let start = kalender.component(.hour, from: f.beginn)
        #expect(start >= 8 && kalender.component(.hour, from: f.ende) <= 17)   // Sonne im Dezember: etwa 8:15 bis 15:55
    }
    // Ohne Überschneidung.
    for (a, b) in zip(ergebnis.fenster, ergebnis.fenster.dropFirst()) { #expect(a.ende <= b.beginn) }
}

@Test func keinSportfensterBeiSturmMitGrund() {
    let ergebnis = Sportrechnung.suche(stunden: sporttage(wind: 50), grenzen: Sportart.wandern.standard,
                                       jetzt: beginn, koordinate: berlin, kalender: kalender)
    #expect(ergebnis.fenster.isEmpty)
    #expect(ergebnis.hauptgrund == .wind)
    let kalt = Sportrechnung.suche(stunden: sporttage(wind: 5, temperatur: -5), grenzen: Sportart.radfahren.standard,
                                   jetzt: beginn, koordinate: berlin, kalender: kalender)
    #expect(kalt.hauptgrund == .kalt)
}

@MainActor @Test func sportGrenzwerteWerdenGespeichert() {
    let speicher = UserDefaults(suiteName: "Sport-\(UUID())")!
    let sport = SportEinstellungen(speicher: speicher)
    var werte = sport.werte(.radfahren)
    werte.windMax = 15
    sport.setze(werte, fuer: .radfahren)
    #expect(SportEinstellungen(speicher: speicher).werte(.radfahren).windMax == 15)
    #expect(SportEinstellungen(speicher: speicher).werte(.wandern) == Sportart.wandern.standard)
    sport.zuruecksetzen(.radfahren)
    #expect(SportEinstellungen(speicher: speicher).werte(.radfahren) == Sportart.radfahren.standard)
    #expect(Sportart.allCases.allSatisfy { symbolVorhanden($0.symbol) })
}

// MARK: - Eigene Schwellen (Etappe W3)

@Test func schwellenPruefen() throws {
    var stunden: [Wetterstunde] = []
    for h in 0..<48 {
        let temperatur: Double = h == 30 ? -3.4 : (h == 14 ? 12 : 2)
        let details = Wetterdetails(niederschlag: h < 24 ? 1.0 : 0.0, boeen: h == 20 ? 75.0 : 30.0)
        stunden.append(Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: temperatur,
                                    symbol: .bewoelkt, regenwahrscheinlichkeit: 50, details: details))
    }
    let frost = try #require(Schwellenpruefung.pruefen(Schwelle(art: .frost, wert: -2), stunden: stunden, jetzt: beginn, kalender: kalender))
    #expect(frost.wert == -3.4)
    #expect(frost.tag == kalender.startOfDay(for: beginn.addingTimeInterval(30 * 3600)))
    #expect(frost.wertText == "-3°")
    #expect(Schwellenpruefung.pruefen(Schwelle(art: .frost, wert: -5), stunden: stunden, jetzt: beginn, kalender: kalender) == nil)
    #expect(Schwellenpruefung.pruefen(Schwelle(art: .hitze, wert: 10), stunden: stunden, jetzt: beginn, kalender: kalender)?.wert == 12)
    #expect(Schwellenpruefung.pruefen(Schwelle(art: .boeen, wert: 60), stunden: stunden, jetzt: beginn, kalender: kalender)?.wert == 75)
    let regen = try #require(Schwellenpruefung.pruefen(Schwelle(art: .regen, wert: 20), stunden: stunden, jetzt: beginn, kalender: kalender))
    #expect(regen.wert == 24)
    #expect(regen.tag == beginn)
    // Eine Mitteilung je Schwelle und Tag: gleiche Kennung bei gleichem Tag.
    let spaeter = try #require(Schwellenpruefung.pruefen(Schwelle(id: frost.schwelle.id, art: .frost, wert: -2), stunden: stunden,
                                                          jetzt: beginn.addingTimeInterval(3600), kalender: kalender))
    #expect(spaeter.id == frost.id)
    #expect(SchwellenArt.allCases.allSatisfy { symbolVorhanden($0.symbol) })
}

@MainActor @Test func schwellenWerdenGespeichert() {
    let speicher = UserDefaults(suiteName: "Schwellen-\(UUID())")!
    let schwellen = SchwellenEinstellungen(speicher: speicher)
    let ort = UUID()
    schwellen.hinzufuegen(Schwelle(art: .frost, wert: -2, ort: ort))
    schwellen.hinzufuegen(Schwelle(art: .boeen, wert: 70))
    #expect(SchwellenEinstellungen(speicher: speicher).liste.count == 2)
    #expect(schwellen.fuer(ort: ort).count == 2)
    #expect(schwellen.fuer(ort: UUID()).count == 1)
    schwellen.entfernen([schwellen.liste[0].id])
    #expect(SchwellenEinstellungen(speicher: speicher).liste.map(\.art) == [.boeen])
}

// MARK: - Archiv, Statistik, Export, Sicherung (Etappe W4)

private func tag(_ versatz: Int) -> Date { kalender.date(byAdding: .day, value: versatz, to: beginn)! }

private func wert(_ versatz: Int, hoch: Double, tief: Double, regen: Double) -> Tageswert {
    Tageswert(tag: tag(versatz), hoechst: hoch, tiefst: tief, mittel: (hoch + tief) / 2, regen: regen, sonne: 2, boee: 30, stunden: 24)
}

@Test func tageswertAusStunden() {
    var stunden: [Wetterstunde] = []
    for h in 0..<24 {
        let regen: Double = h < 4 ? 0.5 : 0
        let sonne: Double = h == 12 ? 30 : 0
        let details = Wetterdetails(niederschlag: regen, boeen: Double(h), sonnenschein: sonne)
        stunden.append(Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: Double(h) - 5,
                                    symbol: .bewoelkt, regenwahrscheinlichkeit: nil, details: details))
    }
    let w = ArchivDienst.tageswert(stunden, tag: beginn)
    #expect(w.hoechst == 18 && w.tiefst == -5)
    #expect(w.mittel == 6.5)
    #expect(w.regen == 2)
    #expect(w.sonne == 0.5)
    #expect(w.boee == 23)
    #expect(w.stunden == 24)
}

@MainActor @Test func fehlendeAbschnitteHoechstens31TageNeuesteZuerst() {
    let von = tag(-100)
    let bis = tag(0)
    let alle = ArchivDienst.fehlendeAbschnitte(vorhanden: [], von: von, bis: bis, kalender: kalender)
    #expect(alle.count == 4)                                 // 100 Tage: 31 + 31 + 31 + 7
    #expect(alle.first?.upperBound == bis)
    #expect(alle.last?.lowerBound == von)
    #expect(alle.allSatisfy { kalender.dateComponents([.day], from: $0.lowerBound, to: $0.upperBound).day! <= 31 })
    // Alles vorhanden: nur die letzten 3 Tage werden nachgeholt.
    let vorhanden = Set((-100 ..< 0).map(tag))
    let nachholen = ArchivDienst.fehlendeAbschnitte(vorhanden: vorhanden, von: von, bis: bis, kalender: kalender)
    #expect(nachholen == [tag(-3) ..< bis])
}

private final class ZaehlenderArchivanbieter: Archivanbieter, @unchecked Sendable {
    var abrufe: [Range<Date>] = []
    func messwerte(fuer koordinate: Koordinate, von: Date, bis: Date) async throws(WetterFehler) -> [Wetterstunde] {
        abrufe.append(von..<bis)
        return try await BeispielAnbieter().messwerte(fuer: koordinate, von: von, bis: bis)
    }
}

@MainActor @Test func archivWirdGefuelltUndDannNurErgaenzt() async throws {
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let ort = OrteDienst(kontext: kontext).hinzufuegen(Ortstreffer(name: "Musterstadt", zusatz: nil,
                                                                   koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)))
    let anbieter = ZaehlenderArchivanbieter()
    let jetzt = beginn.addingTimeInterval(10 * 3600)                // 13.12.2026
    let dienst = ArchivDienst(anbieter: anbieter, jetzt: { jetzt })
    try await dienst.ergaenzen(ort, kontext: kontext, kalender: kalender)
    let tage = ArchivDienst.tage(ort.kennung, kontext: kontext)
    // 1.1.2025 bis 12.12.2026 = 365 + 346 Tage.
    #expect(tage.count == 711)
    #expect(tage.first?.tag == kalender.date(from: DateComponents(year: 2025, month: 1, day: 1)))
    #expect(tage.last?.tag == tag(-1))
    #expect(anbieter.abrufe.count == 23)
    anbieter.abrufe = []
    try await dienst.ergaenzen(ort, kontext: kontext, kalender: kalender)
    #expect(anbieter.abrufe == [tag(-3) ..< tag(0)])
    #expect(ArchivDienst.tage(ort.kennung, kontext: kontext).count == 711)
    // Ort löschen löscht sein Archiv.
    OrteDienst(kontext: kontext).entfernen(ort)
    #expect(ArchivDienst.tage(ort.kennung, kontext: kontext).isEmpty)
}

@Test func statistikKenntageUndTrockenphase() {
    let werte = [
        wert(0, hoch: -1, tief: -6, regen: 0),      // Eis- und Frosttag, trocken
        wert(1, hoch: 3, tief: -2, regen: 0.5),     // Frosttag, trocken
        wert(2, hoch: 26, tief: 12, regen: 0),      // Sommertag, trocken
        wert(3, hoch: 31, tief: 18, regen: 4),      // heißer Tag, Regentag
        wert(5, hoch: 20, tief: 10, regen: 0),      // nach einer Lücke: neue Folge
    ]
    let s = Archivstatistik(werte, kalender: kalender)
    #expect(s.tage == 5)
    #expect(s.frosttage == 2 && s.eistage == 1)
    #expect(s.sommertage == 2 && s.heisseTage == 1)
    #expect(s.regentage == 1)
    #expect(s.regen == 4.5)
    #expect(s.laengsteTrockenphase == 3)
    #expect(s.hoechst == 31 && s.tiefst == -6)
    #expect(s.mittelHoechst == 15.8)
}

@Test func vorjahrNurDerGleicheZeitraum() {
    let diesesJahr = [wert(0, hoch: 5, tief: 0, regen: 1), wert(1, hoch: 6, tief: 1, regen: 2)]
    let vorjahrTage = (-2...3).map { v in
        Tageswert(tag: kalender.date(byAdding: .year, value: -1, to: tag(v))!, hoechst: 1, tiefst: -1, mittel: 0,
                  regen: 1, sonne: 1, boee: 10, stunden: 24)
    }
    let vorjahr = Archivstatistik.vorjahr(von: diesesJahr, alle: diesesJahr + vorjahrTage, kalender: kalender)
    #expect(vorjahr.count == 2)
    #expect(Archivstatistik.monat(diesesJahr + vorjahrTage, jahr: 2025, monat: 12, kalender: kalender).count == 6)
}

@MainActor @Test func exportAlsCSVUndJSON() throws {
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let ort = OrteDienst(kontext: kontext).hinzufuegen(Ortstreffer(name: "Muster; Stadt", zusatz: nil,
                                                                   koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)))
    kontext.insert(Archivtag(ort: ort.kennung, werte: wert(0, hoch: 4.25, tief: -1.5, regen: 0.3)))
    try kontext.save()
    let zeilen = Export.archivCSV(kontext, kalender: kalender).components(separatedBy: "\r\n")
    #expect(zeilen[0].hasPrefix("Ort;Datum;Höchst °C;Tiefst °C"))
    #expect(zeilen[1] == "\"Muster; Stadt\";2026-12-13;4,2;-1,5;1,4;0,3;2,0;30;24" || zeilen[1] == "\"Muster; Stadt\";2026-12-13;4,3;-1,5;1,4;0,3;2,0;30;24")
    let json = String(decoding: try Export.orteJSON(kontext), as: UTF8.self)
    #expect(json.contains("\"name\" : \"Muster; Stadt\""))
    #expect(!json.contains("archiv"))
}

@MainActor @Test func sicherungMitEinstellungenUndArchiv() throws {
    let kontext = ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
    let orte = OrteDienst(kontext: kontext)
    _ = orte.hinzufuegen(Ortstreffer(name: "Musterstadt", zusatz: nil, koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7)))
    let garten = orte.hinzufuegen(Ortstreffer(name: "Musterdorf", zusatz: nil, koordinate: Koordinate(breitengrad: 51.2, laengengrad: 9.3)))
    kontext.insert(Archivtag(ort: garten.kennung, werte: wert(-1, hoch: 5, tief: 0, regen: 1)))
    try kontext.save()

    let speicher = UserDefaults(suiteName: "W4-\(UUID())")!
    let dienste = AppDienste(wetter: BeispielAnbieter(), warnungen: BeispielAnbieter(), ortssuche: BeispielOrtssuche(),
                             standort: KeinStandort(), ablage: OrdnerAblage(ordner: nil), mitteilungen: TestMitteilungen(),
                             einstellungen: MitteilungsEinstellungen(speicher: speicher),
                             kacheln: KachelEinstellungen(speicher: speicher),
                             sport: SportEinstellungen(speicher: speicher), schwellen: SchwellenEinstellungen(speicher: speicher))
    dienste.schwellen.hinzufuegen(Schwelle(art: .frost, wert: -3, ort: garten.kennung))
    dienste.schwellen.hinzufuegen(Schwelle(art: .boeen, wert: 70, ort: nil))
    var rad = Sportart.radfahren.standard
    rad.windMax = 15
    dienste.sport.setze(rad, fuer: .radfahren)
    dienste.kacheln.auswahl.setze(.wind, sichtbar: false)
    let daten = try OrteSicherung.exportieren(kontext, dienste: dienste)

    // Alles verändern, dann wiederherstellen.
    dienste.schwellen.ersetzen([])
    dienste.sport.zuruecksetzen(.radfahren)
    dienste.kacheln.zuruecksetzen()
    try OrteSicherung.wiederherstellen(daten, datenVersion: OrteSicherung.datenVersion, in: kontext, dienste: dienste)

    let neueOrte = orte.orte()
    #expect(neueOrte.map(\.name) == ["Musterstadt", "Musterdorf"])
    let neuerGarten = try #require(neueOrte.last)
    #expect(neuerGarten.kennung != garten.kennung)
    #expect(ArchivDienst.tage(neuerGarten.kennung, kontext: kontext).count == 1)
    #expect(dienste.schwellen.liste.count == 2)
    #expect(dienste.schwellen.liste.first?.ort == neuerGarten.kennung)
    #expect(dienste.schwellen.liste.last?.ort == nil)
    #expect(dienste.sport.werte(.radfahren).windMax == 15)
    #expect(!dienste.kacheln.auswahl.istSichtbar(.wind))

    // Sicherung aus Version 1.0 (nur Orte) bleibt lesbar und lässt die Einstellungen in Ruhe.
    let alt = #"{"orte":[{"name":"Altstadt","breitengrad":52,"laengengrad":13,"istWohnort":true,"reihenfolge":0,"ohneWarngebiet":false,"angelegtAm":"2026-12-01T10:00:00Z"}]}"#
    try OrteSicherung.wiederherstellen(Data(alt.utf8), datenVersion: 1, in: kontext, dienste: dienste)
    #expect(orte.orte().map(\.name) == ["Altstadt"])
    #expect(dienste.schwellen.liste.count == 2)
}

// MARK: - Modellvergleich (Etappe W5)

private final class ZaehlendeModelle: Modellanbieter, @unchecked Sendable {
    var abrufe = 0
    var fehler: WetterFehler?
    func vergleich(fuer koordinate: Koordinate, tage: Int) async throws(WetterFehler) -> Modellvergleich {
        abrufe += 1
        if let fehler { throw fehler }
        return try await BeispielModelle().vergleich(fuer: koordinate, tage: tage)
    }
}

@MainActor @Test func modellvergleichWirdZwischengespeichert() async throws {
    var jetzt = beginn
    let anbieter = ZaehlendeModelle()
    let dienst = UmweltDienst(pollen: BeispielPollen(), luft: BeispielLuft(), modelle: anbieter,
                              quellen: QuellenEinstellungen(speicher: UserDefaults(suiteName: "Q-\(UUID())")!), jetzt: { jetzt })
    let ort = Koordinate(breitengrad: 50.1, laengengrad: 8.7)
    let erster = try await dienst.modellvergleich(fuer: ort)
    _ = try await dienst.modellvergleich(fuer: ort)
    #expect(anbieter.abrufe == 1)
    #expect(erster.modelle.count == 4)
    jetzt = beginn.addingTimeInterval(4 * 3600)
    anbieter.fehler = .keineVerbindung
    _ = try await dienst.modellvergleich(fuer: ort)          // alter Stand statt Fehler
    #expect(anbieter.abrufe == 2)
}

@Test func einigkeitDerModelle() {
    #expect(UmweltDienst.Einigkeit(spannweite: 0.8) == .gross)
    #expect(UmweltDienst.Einigkeit(spannweite: 2.5) == .mittel)
    #expect(UmweltDienst.Einigkeit(spannweite: 5) == .gering)
}

// MARK: - Regenradar (Etappe W5)

private func radarbild(amOrt werte: [Int], ab start: Date) -> Radarbild {
    let aufnahmen = werte.enumerated().map { i, w in
        Radarbild.Aufnahme(zeit: start.addingTimeInterval(TimeInterval(i) * 300), werte: [[0, 0, 0], [0, w, 0], [0, 0, 0]])
    }
    let ecken = [Koordinate(breitengrad: 50.2, laengengrad: 8.6), Koordinate(breitengrad: 50.0, laengengrad: 8.6),
                 Koordinate(breitengrad: 50.0, laengengrad: 8.8), Koordinate(breitengrad: 50.2, laengengrad: 8.8)]
    return Radarbild(aufnahmen: aufnahmen, ecken: ecken, ort: (1, 1))
}

@MainActor @Test func radarZusammenfassung() {
    let jetzt = beginn
    let trocken = radarbild(amOrt: [0, 0, 0, 0], ab: jetzt.addingTimeInterval(-600))
    #expect(RadarKachel.zusammenfassung(trocken, jetzt: jetzt) == "Kein Regen in den nächsten zwei Stunden.")
    let nass = radarbild(amOrt: [0, 0, 20, 30], ab: jetzt.addingTimeInterval(-600))   // 20 → 2,4 mm/h: mäßig
    #expect(RadarKachel.zusammenfassung(nass, jetzt: jetzt) == "Es regnet gerade (mäßig).")
    let spaeter = radarbild(amOrt: [0, 0, 0, 0, 0, 0, 5], ab: jetzt)                   // in 30 Minuten
    #expect(RadarKachel.zusammenfassung(spaeter, jetzt: jetzt).hasPrefix("Regen ab etwa "))
}

@Test func regenstufen() {
    #expect(Regenstufe(mmJeStunde: 0.05) == nil)
    #expect(Regenstufe(mmJeStunde: 0.5) == .leicht)
    #expect(Regenstufe(mmJeStunde: 7) == .stark)
    #expect(Regenstufe(mmJeStunde: 40) == .extrem)
}

@MainActor @Test func beispielRadarZiehtHeran() async throws {
    let bild = try await BeispielRadar().radar(um: Koordinate(breitengrad: 50.1, laengengrad: 8.7), umkreisMeter: 40_000)
    #expect(bild.zeilen == 81 && bild.spalten == 81 && bild.aufnahmen.count == 25)
    #expect(bild.regenAmOrt(bild.aufnahmen[0]) == 0)
    #expect(bild.regenBeginn(ab: bild.aufnahmen[12].zeit) != nil)
}

// MARK: - Reisewetter (Etappe W6)

@MainActor @Test func reisezielWirdGespeichert() {
    let speicher = UserDefaults(suiteName: "Reise-\(UUID())")!
    let einstellungen = ReiseEinstellungen(speicher: speicher)
    #expect(einstellungen.reise == nil)
    einstellungen.reise = ReiseEinstellungen.Reise(name: "Barcelona", zusatz: "Spanien", breitengrad: 41.39, laengengrad: 2.17,
                                                   von: beginn, bis: beginn.addingTimeInterval(3 * 86_400))
    #expect(ReiseEinstellungen(speicher: speicher).reise?.name == "Barcelona")
    einstellungen.reise = nil
    #expect(ReiseEinstellungen(speicher: speicher).reise == nil)
}

@MainActor @Test func beispielReiseHatVorhersageUndDurchschnitt() async throws {
    let heute = kalender.startOfDay(for: Date())
    let tage = try await BeispielReise().reisewetter(fuer: Koordinate(breitengrad: 41.39, laengengrad: 2.17), von: heute,
                                                    bis: kalender.date(byAdding: .day, value: 19, to: heute)!, kalender: kalender)
    #expect(tage.count == 20)
    #expect(tage.filter { $0.art == .vorhersage }.count == 16)
    #expect(tage.last?.art == .durchschnitt(jahre: 3))
}

// MARK: - Routenwetter (Etappe W6)

@MainActor @Test func routenwetterAnHaltenZurAnkunft() async throws {
    let quellen = QuellenEinstellungen(speicher: UserDefaults(suiteName: "R-\(UUID())")!)
    let dienst = RoutenDienst(routen: BeispielRoute(), wetter: BeispielAnbieter(), quellen: quellen)
    let abfahrt = Date().addingTimeInterval(3600)
    let start = Koordinate(breitengrad: 50.1, laengengrad: 8.7)
    let ziel = Koordinate(breitengrad: 51.2, laengengrad: 9.3)          // gut 130 km
    let auto = try await dienst.routenwetter(von: start, nach: ziel, mit: .auto, abfahrt: abfahrt, kalender: kalender)
    #expect(auto.halte.count >= 3)
    #expect(auto.halte.first?.ankunft == abfahrt)
    #expect(auto.halte.last?.ankunft == abfahrt.addingTimeInterval(auto.route.dauer))
    #expect(auto.halte.allSatisfy { $0.stunde != nil })
    #expect(!auto.hinweise.isEmpty)
    // Mit dem Rad dauert es länger, die Punkte liegen eine Stunde auseinander.
    let rad = try await dienst.routenwetter(von: start, nach: ziel, mit: .fahrrad, abfahrt: abfahrt, kalender: kalender)
    #expect(rad.route.dauer > auto.route.dauer)
    #expect(abs(rad.halte[1].punkt.sekunden - 3600) < 180)          // gleichmäßig verteilt, etwa stündlich
    quellen.routeAn = false
    await #expect(throws: RoutenDienst.Fehler.abgeschaltet) {
        try await dienst.routenwetter(von: start, nach: ziel, mit: .auto, abfahrt: abfahrt, kalender: kalender)
    }
    quellen.routeAn = true
    await #expect(throws: RoutenDienst.Fehler.zuWeitInDerZukunft) {
        try await dienst.routenwetter(von: start, nach: ziel, mit: .auto, abfahrt: Date().addingTimeInterval(20 * 86_400), kalender: kalender)
    }
}

@Test func routenHinweise() {
    func stunde(_ t: Double, regen: Double, boee: Double = 20, p: Int = 0) -> Wetterstunde {
        Wetterstunde(zeit: beginn, temperatur: t, symbol: regen > 0 ? .regen : .bewoelkt, regenwahrscheinlichkeit: p,
                     details: Wetterdetails(niederschlag: regen, boeen: boee))
    }
    func wetter(_ stunden: [Wetterstunde]) -> Routenwetter {
        Routenwetter(route: Route(linie: [], laenge: 0, dauer: 0), halte: stunden.enumerated().map { i, s in
            Routenwetter.Halt(punkt: Route.Punkt(koordinate: Koordinate(breitengrad: 50, laengengrad: 8), strecke: 0,
                                                 sekunden: TimeInterval(i)), ankunft: beginn, stunde: s)
        })
    }
    #expect(wetter([stunde(5, regen: 0), stunde(6, regen: 0)]).hinweise == ["Unterwegs kein Regen, keine Glätte, kein Sturm erwartet."])
    let glatt = wetter([stunde(0.5, regen: 0.6), stunde(3, regen: 0, boee: 75)]).hinweise
    #expect(glatt.contains("Glätte möglich: Niederschlag bei Temperaturen um 0°."))
    #expect(glatt.contains("Starke Böen bis 75 km/h."))
    #expect(glatt.contains("Unterwegs zeitweise Regen."))
}

@Test func stundeZurAnkunft() {
    let stunden = (0..<5).map { Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval($0) * 3600), temperatur: Double($0),
                                              symbol: .bewoelkt, regenwahrscheinlichkeit: nil) }
    #expect(RoutenDienst.stunde(stunden, zu: beginn.addingTimeInterval(2 * 3600 + 600))?.temperatur == 2)
    #expect(RoutenDienst.stunde(stunden, zu: beginn.addingTimeInterval(10 * 3600)) == nil)
}

// MARK: - Kurzbefehle und Austausch (Etappe W7)

private func zweiTage() -> Wettervorhersage {
    let stunden: [Wetterstunde] = (0..<48).map { (h: Int) -> Wetterstunde in
        let ersterTag = h < 24
        let grad: Int = ersterTag ? 2 + h % 6 : 4 + h % 5
        let symbol: Wettersymbol = ersterTag ? .bewoelkt : .regen
        let regen: Int = ersterTag ? 10 : 70
        return Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: Double(grad),
                            symbol: symbol, regenwahrscheinlichkeit: regen)
    }
    return Wettervorhersage(abgerufenAm: beginn, aktuell: AktuellesWetter(zeit: beginn, temperatur: 4.6, symbol: .bewoelkt),
                            stunden: stunden, quelle: "Test")
}

@Test func kurzantwortenJetztUndMorgen() {
    let jetzt = beginn.addingTimeInterval(9 * 3600)
    let heute = Kurzantworten.jetzt(ort: "Musterstadt", vorhersage: zweiTage(), jetzt: jetzt, kalender: kalender)
    #expect(heute == "In Musterstadt sind es gerade 5 Grad, bewölkt. Heute höchstens 7 Grad, tiefstens 2 Grad, Regen bis 10 Prozent.")
    let morgen = Kurzantworten.morgen(ort: "Musterstadt", vorhersage: zweiTage(), jetzt: jetzt, kalender: kalender)
    #expect(morgen == "Morgen in Musterstadt: Regen, höchstens 8 Grad, tiefstens 4 Grad, Regen bis 70 Prozent.")
    let spaet = Kurzantworten.morgen(ort: "X", vorhersage: zweiTage(), jetzt: jetzt.addingTimeInterval(86_400), kalender: kalender)
    #expect(spaet.contains("noch keine Vorhersage"))
}

@Test func kurzantwortGiessen() {
    #expect(Kurzantworten.giessen([]).contains("Rolle Garten"))
    let nass = Gartenrechnung.Giessempfehlung(regenVorher: 10, verdunstungVorher: 2, regenErwartet: 5, verdunstungErwartet: 2, menge: 0)
    let trocken = Gartenrechnung.Giessempfehlung(regenVorher: 0, verdunstungVorher: 8, regenErwartet: 0, verdunstungErwartet: 5, menge: 15)
    #expect(Kurzantworten.giessen([("Garten", trocken)]) == "Ja, heute etwa 15 Liter je Quadratmeter gießen. Es verdunstet mehr Wasser, als Regen fällt.")
    let zwei = Kurzantworten.giessen([("Hof", nass), ("Datsche", nil)])
    #expect(zwei.hasPrefix("Hof: Nein, heute nicht gießen. Es kommt genug Regen."))
    #expect(zwei.contains("Datsche: Gerade keine Gießempfehlung möglich."))
}

@MainActor @Test func austauschFuerGartenSportReise() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "W7-\(UUID())")
    defer { try? FileManager.default.removeItem(at: ordner) }
    let ablage = OrdnerAblage(ordner: ordner)
    let jetzt = beginn.addingTimeInterval(8 * 3600)
    Austausch.meldeGarten(GartenKurzinfo(ort: "Hof", giessenLiter: 10, begruendung: "trocken", frost: nil, stand: jetzt), ablage: ablage, jetzt: jetzt)
    Austausch.meldeGarten(GartenKurzinfo(ort: "Hof", giessenLiter: 0, begruendung: "nass", frost: "Frost bis −1°", stand: jetzt), ablage: ablage, jetzt: jetzt)
    let sport = SportEinstellungen(speicher: UserDefaults(suiteName: "W7-\(UUID())")!)
    let warm = (0..<72).map { h in
        Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: 15, symbol: .klarTag, regenwahrscheinlichkeit: 0,
                     details: Wetterdetails(windgeschwindigkeit: 5, boeen: 10))
    }
    let fenster = Austausch.trainingsfenster(stunden: warm, ort: "Zuhause", koordinate: berlin, sport: sport, jetzt: jetzt, kalender: kalender)
    #expect(Set(fenster.map(\.sportart)) == ["Radfahren", "Wandern"])
    Austausch.meldeTrainingsfenster(fenster, ablage: ablage, jetzt: jetzt)
    let reise = Austausch.reiseKurzinfo(ziel: "Barcelona", von: jetzt, bis: jetzt.addingTimeInterval(86_400), tage: [
        Reisetag(tag: "2026-12-13", hoechst: 15, tiefst: 8, regen: 0, regenwahrscheinlichkeit: nil, symbol: nil, art: .durchschnitt(jahre: 3))
    ], jetzt: jetzt)
    Austausch.meldeReise(reise, ablage: ablage, jetzt: jetzt)
    let datei = try #require(ablage.lesenAlle().first)
    #expect(datei.garten?.count == 1)
    #expect(datei.garten?.first?.frost == "Frost bis −1°")
    #expect(datei.trainingsfenster?.isEmpty == false)
    #expect(datei.reise?.tage.first?.istVorhersage == false)
    // Ohne App-Gruppe wird nichts geschrieben.
    Austausch.meldeReise(reise, ablage: OrdnerAblage(ordner: nil), jetzt: jetzt)
}

// MARK: - KI-Assistent (Etappe W8)

@Test func wetterfrageEnthaeltNurDatenDerApp() {
    let jetzt = beginn.addingTimeInterval(9 * 3600)
    let warnung = Warnung(kennung: "w", art: "Frost", stufe: .gering, ueberschrift: "Amtliche WARNUNG vor FROST", text: "", gueltigVon: nil,
                          gueltigBis: jetzt.addingTimeInterval(3600))
    let trocken = Gartenrechnung.Giessempfehlung(regenVorher: 0, verdunstungVorher: 8, regenErwartet: 0, verdunstungErwartet: 5, menge: 15)
    let frage = Wetterfrage.erstellen(frage: " Kann ich morgen Rasen mähen? ", ort: "Musterstadt", vorhersage: zweiTage(), warnungen: [warnung],
                                      giessen: trocken, jetzt: jetzt, kalender: kalender)
    let zeilen = frage.inhalt.components(separatedBy: "\n")
    #expect(zeilen.first == "Ort: Musterstadt")
    #expect(zeilen.last == "Frage: Kann ich morgen Rasen mähen?")
    #expect(frage.inhalt.contains("Aktuell: 5°, bewölkt"))
    #expect(frage.inhalt.contains("Wetterwarnung: Amtliche WARNUNG vor FROST"))
    #expect(frage.inhalt.contains("Garten: Heute gießen: etwa 15 l/m²"))
    #expect(frage.inhalt.contains("Regen, 4° bis 8°, Regen 70 %"))
    // Vergangene Stunden von heute fehlen: 48 − 9 = 39 Stundenzeilen.
    #expect(zeilen.drop { !$0.hasPrefix("Stunden") }.filter { $0.contains("°") }.count == 39)
}

@Test func wetterfrageFasstSpaetereStundenZusammen() {
    let stunden = (0..<(7 * 24)).map { h in
        Wetterstunde(zeit: beginn.addingTimeInterval(TimeInterval(h) * 3600), temperatur: 10, symbol: .regen, regenwahrscheinlichkeit: 50,
                     details: Wetterdetails(niederschlag: 0.5, boeen: Double(h % 3) * 10))
    }
    let vorhersage = Wettervorhersage(abgerufenAm: beginn, aktuell: AktuellesWetter(zeit: beginn, temperatur: 10, symbol: .regen), stunden: stunden, quelle: "Test")
    let frage = Wetterfrage.erstellen(frage: "Regen?", ort: "X", vorhersage: vorhersage, warnungen: nil, giessen: nil, jetzt: beginn, kalender: kalender)
    let bloecke = frage.inhalt.components(separatedBy: "\n").filter { $0.hasPrefix("ab ") }
    #expect(bloecke.count == 40)
    #expect(bloecke.first?.contains("10°, Regen, Regen 50 %, 1,5 mm, Böen 20 km/h") == true)
    #expect(frage.inhalt.contains("Amtliche Warnungen:\nnicht verfügbar"))
    // Eine Frage bleibt bei beiden Diensten unter 25 Cent Höchstkosten.
    #expect(KIDienst.allCases.allSatisfy { frage.hoechstkosten($0) < 250_000 })
}

@Test func euroAnzeige() {
    #expect(Anzeige.euro(0) == "0,00 €")
    #expect(Anzeige.euro(5_000) == "unter 0,01 €")
    #expect(Anzeige.euro(1_234_567) == "1,23 €")
}
