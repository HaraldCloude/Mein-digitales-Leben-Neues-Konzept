// Logik-Tests für Mein Wetter 2.0, Etappe W1: berechnete Werte, Kacheln, Rolle eines Ortes.
// Laufen ohne Internet mit erfundenen Daten.

import Foundation
import LifeConnect
import LifeBackup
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
    // „radar“ gibt es (noch) nicht; fehlende Kacheln kommen sichtbar ans Ende.
    let auswahl = KachelAuswahl(text: "radar,-sonne,tage,tage")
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
