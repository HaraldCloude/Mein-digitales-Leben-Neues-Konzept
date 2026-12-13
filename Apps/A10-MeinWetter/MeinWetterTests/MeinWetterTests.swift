// Logik-Tests für Mein Wetter (Swift Testing), Phase P9.
// Alle Tests laufen ohne Internet mit erfundenen Daten.

import Foundation
import LifeConnect
import SwiftData
import Testing
@testable import MeinWetter

// MARK: - Hilfen

private var berlinKalender: Calendar {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return k
}

/// 13.12.2026, 0 Uhr in Berlin.
private let tagesbeginn = Date(timeIntervalSince1970: 1_797_116_400)

private func stunde(_ h: Int, temperatur: Double?, _ symbol: Wettersymbol, regen: Int? = nil) -> Wetterstunde {
    Wetterstunde(zeit: tagesbeginn.addingTimeInterval(TimeInterval(h) * 3600),
                 temperatur: temperatur, symbol: symbol, regenwahrscheinlichkeit: regen)
}

private func vorhersage(abgerufen: Date, temperatur: Double = 4) -> Wettervorhersage {
    Wettervorhersage(abgerufenAm: abgerufen,
                     aktuell: AktuellesWetter(zeit: abgerufen, temperatur: temperatur, symbol: .bewoelkt),
                     stunden: [], quelle: "Test")
}

/// Anbieter mit festgelegter Antwort, zählt die Abrufe.
private final class TestAnbieter: Wetteranbieter, @unchecked Sendable {
    var antwort: Result<Wettervorhersage, WetterFehler>
    private(set) var abrufe = 0
    init(_ antwort: Result<Wettervorhersage, WetterFehler>) { self.antwort = antwort }
    func vorhersage(fuer koordinate: Koordinate, ab: Date, tage: Int) async throws(WetterFehler) -> Wettervorhersage {
        abrufe += 1
        return try antwort.get()
    }
}

@MainActor
private func neuerKontext() -> ModelContext {
    ModelContext(Zwischenspeicher.erstellen(nurImArbeitsspeicher: true))
}

// MARK: - Tageswerte

@Test func tageswerteHoechstUndTiefstUndRegen() {
    let stunden = [
        stunde(3, temperatur: -2, .klarNacht, regen: 0),
        stunde(10, temperatur: 5.4, .bewoelkt, regen: 30),
        stunde(14, temperatur: 7.6, .bewoelkt, regen: 60),
        stunde(23, temperatur: 1, .teilsBewoelktNacht, regen: nil),
    ]
    let tage = Tageswerte.berechne(aus: stunden, ab: tagesbeginn, tage: 7, kalender: berlinKalender)
    #expect(tage.count == 1)
    #expect(tage[0].hoechstwert == 7.6)
    #expect(tage[0].tiefstwert == -2)
    #expect(tage[0].regenwahrscheinlichkeit == 60)
    #expect(tage[0].datum == tagesbeginn)
}

@Test func tagessymbolIstHaeufigstesTagsueber() {
    // Nachts klar (zählt nicht), tagsüber 3× bewölkt, 2× Regen.
    let stunden = [stunde(2, temperatur: 0, .klarNacht), stunde(3, temperatur: 0, .klarNacht),
                   stunde(4, temperatur: 0, .klarNacht), stunde(5, temperatur: 0, .klarNacht),
                   stunde(8, temperatur: 3, .bewoelkt), stunde(9, temperatur: 3, .bewoelkt),
                   stunde(10, temperatur: 3, .bewoelkt), stunde(11, temperatur: 3, .regen),
                   stunde(12, temperatur: 3, .regen)]
    let tage = Tageswerte.berechne(aus: stunden, ab: tagesbeginn, tage: 1, kalender: berlinKalender)
    #expect(tage.first?.symbol == .bewoelkt)
}

@Test func tagessymbolBeiGleichstandDasSchwerere() {
    let symbol = Tageswerte.tagessymbol([stunde(8, temperatur: 1, .bewoelkt), stunde(9, temperatur: 1, .regen)])
    #expect(symbol == .regen)
}

@Test func tagessymbolNutztTagVariante() {
    let symbol = Tageswerte.tagessymbol([stunde(20, temperatur: 1, .teilsBewoelktNacht),
                                         stunde(21, temperatur: 1, .teilsBewoelktNacht)])
    #expect(symbol == .teilsBewoelktTag)
}

@Test func siebenTageAusStundenwerten() {
    let stunden = (0..<(8 * 24)).map { stunde($0, temperatur: Double($0 / 24), .bewoelkt) }
    let tage = Tageswerte.berechne(aus: stunden, ab: tagesbeginn.addingTimeInterval(15 * 3600), tage: 7, kalender: berlinKalender)
    #expect(tage.count == 7)
    #expect(tage.map(\.hoechstwert) == [0, 1, 2, 3, 4, 5, 6])
}

@Test func stundenAbJetztBisEndeMorgen() {
    let stunden = (0..<(3 * 24)).map { stunde($0, temperatur: 1, .bewoelkt) }
    let jetzt = tagesbeginn.addingTimeInterval(17.5 * 3600) // 17:30 Uhr
    let auswahl = Tageswerte.stundenHeuteUndMorgen(aus: stunden, jetzt: jetzt, kalender: berlinKalender)
    #expect(auswahl.count == 7 + 24)              // 17–23 Uhr heute und ganzer Tag morgen
    #expect(auswahl.first?.zeit == tagesbeginn.addingTimeInterval(17 * 3600))
}

// MARK: - Zwischenspeicher und Laden (Stand älter als 30 Minuten → neu laden)

@MainActor @Test func laedtUndSpeichert() async throws {
    let kontext = neuerKontext()
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    let dienst = WetterDienst(anbieter: anbieter, kontext: kontext, jetzt: { tagesbeginn }, kalender: berlinKalender)

    let anzeige = try await dienst.laden(erzwingen: false)
    #expect(anzeige.hinweis == nil)
    #expect(anbieter.abrufe == 1)
    #expect(dienst.gespeicherterStand()?.abgerufenAm == tagesbeginn)
}

@MainActor @Test func frischerStandWirdNichtNeuGeladen() async throws {
    let kontext = neuerKontext()
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    var jetzt = tagesbeginn
    let dienst = WetterDienst(anbieter: anbieter, kontext: kontext, jetzt: { jetzt }, kalender: berlinKalender)

    _ = try await dienst.laden(erzwingen: false)
    jetzt = tagesbeginn.addingTimeInterval(29 * 60)
    _ = try await dienst.laden(erzwingen: false)
    #expect(anbieter.abrufe == 1)

    _ = try await dienst.laden(erzwingen: true)    // Herunterziehen lädt immer
    #expect(anbieter.abrufe == 2)
}

@MainActor @Test func alterStandWirdNeuGeladenUndErsetzt() async throws {
    let kontext = neuerKontext()
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn, temperatur: 4)))
    var jetzt = tagesbeginn
    let dienst = WetterDienst(anbieter: anbieter, kontext: kontext, jetzt: { jetzt }, kalender: berlinKalender)
    _ = try await dienst.laden(erzwingen: false)

    jetzt = tagesbeginn.addingTimeInterval(31 * 60)
    anbieter.antwort = .success(vorhersage(abgerufen: jetzt, temperatur: 9))
    let anzeige = try await dienst.laden(erzwingen: false)

    #expect(anbieter.abrufe == 2)
    #expect(anzeige.vorhersage.aktuell.temperatur == 9)
    #expect(try kontext.fetch(FetchDescriptor<Wetterstand>()).count == 1)   // kein Verlauf
}

@MainActor @Test func ohneInternetLetzterStandMitHinweis() async throws {
    let kontext = neuerKontext()
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    var jetzt = tagesbeginn
    let dienst = WetterDienst(anbieter: anbieter, kontext: kontext, jetzt: { jetzt }, kalender: berlinKalender)
    _ = try await dienst.laden(erzwingen: false)

    jetzt = tagesbeginn.addingTimeInterval(3 * 3600)
    anbieter.antwort = .failure(.keineVerbindung)
    let anzeige = try await dienst.laden(erzwingen: false)

    #expect(anzeige.hinweis == .keineVerbindung)
    #expect(anzeige.vorhersage.abgerufenAm == tagesbeginn)
}

@MainActor @Test func ohneStandUndOhneInternetFehler() async {
    let dienst = WetterDienst(anbieter: TestAnbieter(.failure(.dienstNichtErreichbar(status: 503))),
                              kontext: neuerKontext(), jetzt: { tagesbeginn }, kalender: berlinKalender)
    await #expect(throws: WetterFehler.dienstNichtErreichbar(status: 503)) {
        try await dienst.laden(erzwingen: false)
    }
}

// MARK: - Anzeige und Sprungziele

@Test func temperaturAnzeige() {
    #expect(Anzeige.temperatur(4.4) == "4°")
    #expect(Anzeige.temperatur(-0.4) == "0°")
    #expect(Anzeige.temperatur(-1.6) == "-2°")
    #expect(Anzeige.temperatur(nil) == "–")
}

@Test func sprungziele() throws {
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://warnungen"))) == .warnungen)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://Orte"))) == .orte)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://unbekannt"))) == .wetter)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://"))) == .wetter)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://warnungen"))) == .wetter)
}

@Test func jedesSymbolHatEinSFSymbol() {
    #expect(Wettersymbol.allCases.allSatisfy { !$0.sfSymbol.isEmpty })
}
