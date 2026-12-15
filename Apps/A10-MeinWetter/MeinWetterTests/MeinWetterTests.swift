// Logik-Tests für Mein Wetter (Swift Testing), Phasen P9 und P10.
// Alle Tests laufen ohne Internet mit erfundenen Daten.

import Foundation
import LifeConnect
import LifeBackup
import LifeNotify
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

/// Warnungs-Anbieter mit festgelegter Antwort, merkt sich die Abfragen.
private final class TestWarnungen: Warnungsanbieter, @unchecked Sendable {
    var antwort: Result<Warnlage, WetterFehler>
    private(set) var abfragen: [Warnort] = []
    init(_ antwort: Result<Warnlage, WetterFehler>) { self.antwort = antwort }
    func warnlage(fuer ort: Warnort) async throws(WetterFehler) -> Warnlage {
        abfragen.append(ort)
        return try antwort.get()
    }
}

@MainActor
private func neuerKontext() -> ModelContext {
    ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true))
}

private let musterstadt = Ortstreffer(name: "Musterstadt", zusatz: "Beispielland",
                                      koordinate: Koordinate(breitengrad: 50.1, laengengrad: 8.7))
private let musterdorf = Ortstreffer(name: "Musterdorf", zusatz: nil,
                                     koordinate: Koordinate(breitengrad: 51.2, laengengrad: 9.3))
private let musterhausen = Ortstreffer(name: "Musterhausen", zusatz: nil,
                                       koordinate: Koordinate(breitengrad: 52.3, laengengrad: 10.4))

/// Legt einen Ort an und liefert einen Dienst samt Abfrage für ihn.
@MainActor
private func aufbau(_ anbieter: TestAnbieter, warnungen: TestWarnungen = TestWarnungen(.success(Warnlage(warngebiet: nil, warnungen: []))),
                    jetzt: @escaping () -> Date) -> (WetterDienst, Ortsabfrage, ModelContext) {
    let kontext = neuerKontext()
    let ort = OrteDienst(kontext: kontext).hinzufuegen(musterstadt)
    let dienst = WetterDienst(anbieter: anbieter, warnAnbieter: warnungen, kontext: kontext, jetzt: jetzt, kalender: berlinKalender)
    return (dienst, Ortsabfrage(ort), kontext)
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
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    let (dienst, abfrage, _) = aufbau(anbieter, jetzt: { tagesbeginn })

    let anzeige = try await dienst.wetter(abfrage, erzwingen: false)
    #expect(anzeige.hinweis == nil)
    #expect(anbieter.abrufe == 1)
    #expect(dienst.gespeichertesWetter(abfrage)?.abgerufenAm == tagesbeginn)
}

@MainActor @Test func frischerStandWirdNichtNeuGeladen() async throws {
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    var jetzt = tagesbeginn
    let (dienst, abfrage, _) = aufbau(anbieter, jetzt: { jetzt })

    _ = try await dienst.wetter(abfrage, erzwingen: false)
    jetzt = tagesbeginn.addingTimeInterval(29 * 60)
    _ = try await dienst.wetter(abfrage, erzwingen: false)
    #expect(anbieter.abrufe == 1)

    _ = try await dienst.wetter(abfrage, erzwingen: true)    // Herunterziehen lädt immer
    #expect(anbieter.abrufe == 2)
}

@MainActor @Test func alterStandWirdNeuGeladenUndErsetzt() async throws {
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn, temperatur: 4)))
    var jetzt = tagesbeginn
    let (dienst, abfrage, kontext) = aufbau(anbieter, jetzt: { jetzt })
    _ = try await dienst.wetter(abfrage, erzwingen: false)

    jetzt = tagesbeginn.addingTimeInterval(31 * 60)
    anbieter.antwort = .success(vorhersage(abgerufen: jetzt, temperatur: 9))
    let anzeige = try await dienst.wetter(abfrage, erzwingen: false)

    #expect(anbieter.abrufe == 2)
    #expect(anzeige.vorhersage.aktuell.temperatur == 9)
    #expect(try kontext.fetch(FetchDescriptor<Wetterstand>()).count == 1)   // kein Verlauf
}

@MainActor @Test func ohneInternetLetzterStandMitHinweis() async throws {
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    var jetzt = tagesbeginn
    let (dienst, abfrage, _) = aufbau(anbieter, jetzt: { jetzt })
    _ = try await dienst.wetter(abfrage, erzwingen: false)

    jetzt = tagesbeginn.addingTimeInterval(3 * 3600)
    anbieter.antwort = .failure(.keineVerbindung)
    let anzeige = try await dienst.wetter(abfrage, erzwingen: false)

    #expect(anzeige.hinweis == .keineVerbindung)
    #expect(anzeige.vorhersage.abgerufenAm == tagesbeginn)
}

@MainActor @Test func ohneStandUndOhneInternetFehler() async {
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.failure(.dienstNichtErreichbar(status: 503))), jetzt: { tagesbeginn })
    await #expect(throws: WetterFehler.dienstNichtErreichbar(status: 503)) {
        try await dienst.wetter(abfrage, erzwingen: false)
    }
}

@MainActor @Test func standortWirdNieGespeichert() async throws {
    let kontext = neuerKontext()
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    let dienst = WetterDienst(anbieter: anbieter, warnAnbieter: TestWarnungen(.success(Warnlage(warngebiet: 1, warnungen: []))),
                              kontext: kontext, jetzt: { tagesbeginn }, kalender: berlinKalender)
    let abfrage = Ortsabfrage(standort: Koordinate(breitengrad: 52.516_789, laengengrad: 13.377_712))

    #expect(abfrage.koordinate == Koordinate(breitengrad: 52.52, laengengrad: 13.38))   // gerundet
    _ = try await dienst.wetter(abfrage, erzwingen: false)
    _ = try await dienst.warnungen(abfrage, erzwingen: false)
    #expect(try kontext.fetch(FetchDescriptor<Wetterstand>()).isEmpty)
    #expect(try kontext.fetch(FetchDescriptor<Warnstand>()).isEmpty)
    #expect(try kontext.fetch(FetchDescriptor<Ort>()).isEmpty)
}

// MARK: - Orte

@MainActor @Test func ersterOrtWirdWohnort() {
    let dienst = OrteDienst(kontext: neuerKontext())
    let erster = dienst.hinzufuegen(musterstadt)
    let zweiter = dienst.hinzufuegen(musterdorf)
    #expect(erster.istWohnort)
    #expect(!zweiter.istWohnort)
    #expect(dienst.orte().map(\.name) == ["Musterstadt", "Musterdorf"])
}

@MainActor @Test func gleicherOrtNichtDoppelt() {
    let dienst = OrteDienst(kontext: neuerKontext())
    dienst.hinzufuegen(musterstadt)
    var fast = musterstadt
    fast.koordinate = Koordinate(breitengrad: 50.101, laengengrad: 8.699)   // gleiche gerundete Lage
    dienst.hinzufuegen(fast)
    #expect(dienst.orte().count == 1)
}

@MainActor @Test func wohnortWechselnUndWischReihenfolge() {
    let dienst = OrteDienst(kontext: neuerKontext())
    dienst.hinzufuegen(musterstadt)
    dienst.hinzufuegen(musterdorf)
    let drei = dienst.hinzufuegen(musterhausen)
    dienst.alsWohnort(drei)
    #expect(dienst.orte().filter(\.istWohnort).map(\.name) == ["Musterhausen"])
    #expect(dienst.orteZumWischen().map(\.name) == ["Musterhausen", "Musterstadt", "Musterdorf"])
}

@MainActor @Test func wohnortEntfernenMachtNaechstenZumWohnort() async throws {
    let kontext = neuerKontext()
    let dienst = OrteDienst(kontext: kontext)
    let erster = dienst.hinzufuegen(musterstadt)
    dienst.hinzufuegen(musterdorf)
    // Wetter für den ersten Ort speichern; es muss mit dem Ort verschwinden.
    let wetter = WetterDienst(anbieter: TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn))),
                              warnAnbieter: TestWarnungen(.success(Warnlage(warngebiet: 1, warnungen: []))),
                              kontext: kontext, jetzt: { tagesbeginn }, kalender: berlinKalender)
    _ = try await wetter.wetter(Ortsabfrage(erster), erzwingen: false)
    _ = try await wetter.warnungen(Ortsabfrage(erster), erzwingen: false)

    dienst.entfernen(erster)
    #expect(dienst.orte().map(\.name) == ["Musterdorf"])
    #expect(dienst.orte().first?.istWohnort == true)
    #expect(try kontext.fetch(FetchDescriptor<Wetterstand>()).isEmpty)
    #expect(try kontext.fetch(FetchDescriptor<Warnstand>()).isEmpty)
}

@MainActor @Test func reihenfolgeAendern() {
    let dienst = OrteDienst(kontext: neuerKontext())
    dienst.hinzufuegen(musterstadt)
    dienst.hinzufuegen(musterdorf)
    dienst.hinzufuegen(musterhausen)
    dienst.verschieben(von: IndexSet(integer: 2), nach: 0)
    #expect(dienst.orte().map(\.name) == ["Musterhausen", "Musterstadt", "Musterdorf"])
}

@MainActor @Test func alleDatenLoeschen() async throws {
    let anbieter = TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn)))
    let (dienst, abfrage, kontext) = aufbau(anbieter, jetzt: { tagesbeginn })
    _ = try await dienst.wetter(abfrage, erzwingen: false)
    DatenLoeschen.alles(in: kontext)
    #expect(try kontext.fetch(FetchDescriptor<Ort>()).isEmpty)
    #expect(try kontext.fetch(FetchDescriptor<Wetterstand>()).isEmpty)
}

// MARK: - Warnungen

private func warnung(_ kennung: String, _ stufe: Warnstufe, bis: Date?) -> Warnung {
    Warnung(kennung: kennung, art: kennung, stufe: stufe, ueberschrift: kennung, text: "", gueltigVon: nil, gueltigBis: bis)
}

@MainActor @Test func warngebietWirdEinmalErmitteltDannNurNummer() async throws {
    let warnungen = TestWarnungen(.success(Warnlage(warngebiet: 711000101, warnungen: [])))
    var jetzt = tagesbeginn
    let (dienst, abfrage, kontext) = aufbau(TestAnbieter(.failure(.keineVerbindung)), warnungen: warnungen, jetzt: { jetzt })

    _ = try await dienst.warnungen(abfrage, erzwingen: false)
    #expect(warnungen.abfragen == [.koordinate(musterstadt.koordinate.gerundet)])
    #expect(try kontext.fetch(FetchDescriptor<Ort>()).first?.warngebiet == 711000101)

    jetzt = tagesbeginn.addingTimeInterval(3600)
    _ = try await dienst.warnungen(abfrage, erzwingen: false)
    #expect(warnungen.abfragen.last == .warngebiet(711000101))   // keine Koordinaten mehr (D042)
}

@MainActor @Test func auslandOhneWarngebietFragtNichtErneut() async throws {
    let warnungen = TestWarnungen(.success(Warnlage(warngebiet: nil, warnungen: [])))
    var jetzt = tagesbeginn
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.failure(.keineVerbindung)), warnungen: warnungen, jetzt: { jetzt })
    _ = try await dienst.warnungen(abfrage, erzwingen: false)
    jetzt = tagesbeginn.addingTimeInterval(3600)
    let anzeige = try await dienst.warnungen(abfrage, erzwingen: true)
    #expect(anzeige.warnungen.isEmpty)
    #expect(warnungen.abfragen.count == 1)
}

@MainActor @Test func abgelaufeneWarnungenVerschwindenUndSchwersteZuerst() async throws {
    let lage = Warnlage(warngebiet: 1, warnungen: [
        warnung("abgelaufen", .extrem, bis: tagesbeginn.addingTimeInterval(-60)),
        warnung("frost", .gering, bis: nil),
        warnung("sturm", .schwer, bis: tagesbeginn.addingTimeInterval(3600)),
    ])
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.failure(.keineVerbindung)), warnungen: TestWarnungen(.success(lage)),
                                      jetzt: { tagesbeginn })
    let anzeige = try await dienst.warnungen(abfrage, erzwingen: false)
    #expect(anzeige.warnungen.map(\.kennung) == ["sturm", "frost"])
}

@MainActor @Test func warnungenOhneInternetLetzterStand() async throws {
    let warnungen = TestWarnungen(.success(Warnlage(warngebiet: 1, warnungen: [warnung("frost", .gering, bis: nil)])))
    var jetzt = tagesbeginn
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.failure(.keineVerbindung)), warnungen: warnungen, jetzt: { jetzt })
    _ = try await dienst.warnungen(abfrage, erzwingen: false)

    warnungen.antwort = .failure(.keineVerbindung)
    jetzt = tagesbeginn.addingTimeInterval(3 * 3600)
    let anzeige = try await dienst.warnungen(abfrage, erzwingen: false)
    #expect(anzeige.hinweis == .keineVerbindung)
    #expect(anzeige.warnungen.map(\.kennung) == ["frost"])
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

// MARK: - Austauschablage (Phase P11)

@MainActor @Test func wohnortMeldetKurzinfoOhneKoordinaten() async throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "Ablage-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let lage = Warnlage(warngebiet: 1, warnungen: [Warnung(kennung: "f", art: "Frost", stufe: .gering, ueberschrift: "Amtliche WARNUNG vor FROST",
                                                           text: "", gueltigVon: nil, gueltigBis: nil)])
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn, temperatur: 3))),
                                      warnungen: TestWarnungen(.success(lage)), jetzt: { tagesbeginn })
    let viewModel = WetterViewModel(dienst: dienst, abfrage: abfrage, kalender: berlinKalender, jetzt: { tagesbeginn })
    await viewModel.aktualisieren(erzwingen: false)

    let ablage = OrdnerAblage(ordner: ordner)
    Austausch.meldeWohnort(viewModel, ablage: ablage, jetzt: tagesbeginn)
    let gelesen = try #require(ablage.lesenAlle().first)
    #expect(gelesen.appNummer == "A10")
    #expect(gelesen.wetter?.ort == "Musterstadt")
    #expect(gelesen.wetter?.temperatur == 3)
    #expect(gelesen.wetter?.warnung == "Amtliche WARNUNG vor FROST")
    let datei = try String(contentsOf: ordner.appending(path: "A10.json"), encoding: .utf8)
    #expect(!datei.contains("50.1") && !datei.contains("8.7"))       // keine Koordinaten
}

@MainActor @Test func ohneAblageWirdNichtsGemeldet() async {
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn))), jetzt: { tagesbeginn })
    let viewModel = WetterViewModel(dienst: dienst, abfrage: abfrage, kalender: berlinKalender, jetzt: { tagesbeginn })
    await viewModel.aktualisieren(erzwingen: false)
    Austausch.meldeWohnort(viewModel, ablage: OrdnerAblage(ordner: nil))   // darf nicht abstürzen
    #expect(Austausch.kurzinfo(viewModel) != nil)
}

// MARK: - Warnungs-Mitteilungen (Phase P11)

@MainActor
private func melderAufbau(_ warnungen: TestWarnungen, mitteilungen: TestMitteilungen, ablage: any Austauschablage = OrdnerAblage(ordner: nil))
    -> (ModelContext, AppDienste) {
    let kontext = neuerKontext()
    OrteDienst(kontext: kontext).hinzufuegen(musterstadt)
    OrteDienst(kontext: kontext).hinzufuegen(musterdorf)
    let name = "MeinWetterTests-\(UUID().uuidString)"
    let dienste = AppDienste(wetter: TestAnbieter(.failure(.keineVerbindung)), warnungen: warnungen,
                             ortssuche: BeispielOrtssuche(), standort: KeinStandort(), ablage: ablage,
                             mitteilungen: mitteilungen, einstellungen: MitteilungsEinstellungen(speicher: UserDefaults(suiteName: name)!))
    return (kontext, dienste)
}

@MainActor @Test func neueWarnungWirdEinmalGemeldet() async {
    let lage = Warnlage(warngebiet: 1, warnungen: [warnung("frost", .gering, bis: nil)])
    let mitteilungen = TestMitteilungen()
    let (kontext, dienste) = melderAufbau(TestWarnungen(.success(lage)), mitteilungen: mitteilungen)

    // Gleiche Warnung an zwei Orten: eine Mitteilung.
    #expect(await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn) == 1)
    #expect(await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn.addingTimeInterval(3600)) == 0)
    let gesendet = await mitteilungen.gesendet
    #expect(gesendet.count == 1)
    #expect(gesendet.first?.sprungziel == URL(string: "meinwetter://warnungen"))
    #expect(gesendet.first?.appName == "Mein Wetter")
}

@MainActor @Test func nurUnwetterGeltenAlsWichtig() {
    // Nur diese dürfen auf Wunsch die Ruhezeit durchbrechen (GD1).
    func wichtig(_ stufe: Warnstufe) -> Bool {
        WarnungsMelder.mitteilung(warnung("sturm", stufe, bis: nil), ort: "Musterstadt", jetzt: tagesbeginn).wichtig
    }
    #expect(!wichtig(.gering) && !wichtig(.maessig))
    #expect(wichtig(.schwer) && wichtig(.extrem))
}

@MainActor @Test func ausgeschalteteMitteilungenMeldenNichts() async {
    let lage = Warnlage(warngebiet: 1, warnungen: [warnung("sturm", .schwer, bis: nil)])
    let mitteilungen = TestMitteilungen()
    let (kontext, dienste) = melderAufbau(TestWarnungen(.success(lage)), mitteilungen: mitteilungen)
    dienste.einstellungen.eingeschaltet = false
    #expect(await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn) == 0)
    #expect(await mitteilungen.gesendet.isEmpty)
}

@MainActor @Test func warnungenUndWetterTeilenSichDieAblage() async throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "Ablage-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let ablage = OrdnerAblage(ordner: ordner)
    let lage = Warnlage(warngebiet: 1, warnungen: [warnung("frost", .gering, bis: tagesbeginn.addingTimeInterval(86_400))])
    let (kontext, dienste) = melderAufbau(TestWarnungen(.success(lage)), mitteilungen: TestMitteilungen(), ablage: ablage)
    await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn)

    // Danach die Wetter-Kurzinfo: die Mitteilung muss erhalten bleiben.
    let (dienst, abfrage, _) = aufbau(TestAnbieter(.success(vorhersage(abgerufen: tagesbeginn))), jetzt: { tagesbeginn })
    let viewModel = WetterViewModel(dienst: dienst, abfrage: abfrage, kalender: berlinKalender, jetzt: { tagesbeginn })
    await viewModel.aktualisieren(erzwingen: false)
    Austausch.meldeWohnort(viewModel, ablage: ablage, jetzt: tagesbeginn)

    let eigene = try #require(ablage.lesenAlle().first)
    #expect(eigene.mitteilungen.map(\.id) == ["frost"])
    #expect(eigene.mitteilungen.first?.sprungziel?.adresse == URL(string: "meinwetter://warnungen"))
    #expect(eigene.wetter != nil)
}

// MARK: - Sicherung (Phase P11)

@MainActor @Test func orteSichernUndWiederherstellen() throws {
    let kontext = neuerKontext()
    let orte = OrteDienst(kontext: kontext)
    orte.hinzufuegen(musterstadt)
    orte.hinzufuegen(musterdorf)
    let datei = try Sicherungsdatei.erstellen(inhalt: try OrteSicherung.exportieren(kontext), appNummer: "A10",
                                              appName: "Mein Wetter", datenVersion: OrteSicherung.datenVersion,
                                              passwort: "Testpasswort1", runden: 1_000)

    DatenLoeschen.alles(in: kontext)
    #expect(orte.orteZumWischen().isEmpty)

    let gelesen = try Sicherungsdatei.lesen(datei, passwort: "Testpasswort1", appNummer: "A10", hoechsteDatenVersion: 1)
    try OrteSicherung.wiederherstellen(gelesen.inhalt, datenVersion: gelesen.datenVersion, in: kontext)
    let zurueck = orte.orteZumWischen()
    #expect(zurueck.map(\.name) == ["Musterstadt", "Musterdorf"])
    #expect(zurueck.filter(\.istWohnort).count == 1)
}

@MainActor @Test func sicherungsErinnerungKommtUeberDenDienst() async {
    let mitteilungen = TestMitteilungen()
    let name = "MeinWetterTests-\(UUID().uuidString)"
    let speicher = UserDefaults(suiteName: name)!
    let dienste = AppDienste(wetter: BeispielAnbieter(), warnungen: BeispielAnbieter(), ortssuche: BeispielOrtssuche(),
                             standort: KeinStandort(), ablage: OrdnerAblage(ordner: nil), mitteilungen: mitteilungen,
                             einstellungen: MitteilungsEinstellungen(speicher: speicher),
                             sicherungsStand: SicherungsStand(speicher: speicher))
    dienste.sicherungsStand.letzteSicherung = tagesbeginn.addingTimeInterval(-40 * 86_400)
    await WarnungsMelder.sicherungPruefen(dienste: dienste, jetzt: tagesbeginn)
    let gesendet = await mitteilungen.gesendet
    #expect(gesendet.first?.sprungziel == URL(string: "meinwetter://einstellungen"))
}

// MARK: - Eigene Schwellen (Mein Wetter 2.0, Etappe W3)

@MainActor @Test func eigeneSchwelleWirdEinmalJeOrtUndTagGemeldet() async throws {
    // Frost bis −4 °C in der Nacht, keine amtliche Warnung.
    let stunden = (0..<48).map {
        Wetterstunde(zeit: tagesbeginn.addingTimeInterval(TimeInterval($0) * 3600),
                     temperatur: $0 == 27 ? -4 : 3, symbol: .bewoelkt, regenwahrscheinlichkeit: 0)
    }
    let wetter = TestAnbieter(.success(Wettervorhersage(abgerufenAm: tagesbeginn,
                                                         aktuell: AktuellesWetter(zeit: tagesbeginn, temperatur: 3, symbol: .bewoelkt),
                                                         stunden: stunden, quelle: "Test")))
    let kontext = neuerKontext()
    let stadt = OrteDienst(kontext: kontext).hinzufuegen(musterstadt)
    OrteDienst(kontext: kontext).hinzufuegen(musterdorf)
    let speicher = UserDefaults(suiteName: "MeinWetterTests-\(UUID().uuidString)")!
    let mitteilungen = TestMitteilungen()
    let dienste = AppDienste(wetter: wetter, warnungen: TestWarnungen(.success(Warnlage(warngebiet: 1, warnungen: []))),
                             ortssuche: BeispielOrtssuche(), standort: KeinStandort(), ablage: OrdnerAblage(ordner: nil),
                             mitteilungen: mitteilungen, einstellungen: MitteilungsEinstellungen(speicher: speicher),
                             kacheln: KachelEinstellungen(speicher: speicher),
                             sport: SportEinstellungen(speicher: speicher), schwellen: SchwellenEinstellungen(speicher: speicher))
    dienste.schwellen.hinzufuegen(Schwelle(art: .frost, wert: -2, ort: stadt.kennung))   // nur Musterstadt
    dienste.schwellen.hinzufuegen(Schwelle(art: .hitze, wert: 30, ort: nil))             // nie erreicht

    #expect(await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn) == 1)
    #expect(await WarnungsMelder.pruefen(kontext: kontext, dienste: dienste, jetzt: tagesbeginn.addingTimeInterval(1800)) == 0)
    let gesendet = await mitteilungen.gesendet
    #expect(gesendet.count == 1)
    let mitteilung = try #require(gesendet.first)
    #expect(mitteilung.titel == "Frost unter -2° – Musterstadt")
    #expect(mitteilung.text.contains("-4°"))
    #expect(mitteilung.text.contains("keine amtliche Warnung"))
}

/// Mein Garten braucht die Angaben, auch wenn die Garten-Kachel nicht zu sehen war (Mein Garten, Etappe MG3).
@MainActor @Test func alleGartenOrteWerdenGemeldet() async throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "MG3-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let ablage = OrdnerAblage(ordner: ordner)
    let kontext = neuerKontext()
    let orte = OrteDienst(kontext: kontext)
    orte.hinzufuegen(musterstadt)
    let garten = orte.hinzufuegen(musterdorf)
    orte.setzeRolle(.garten, fuer: garten)
    func dienste(_ wetter: any Wetteranbieter) -> AppDienste {
        AppDienste(wetter: wetter, warnungen: BeispielAnbieter(), ortssuche: BeispielOrtssuche(), standort: KeinStandort(),
                   ablage: ablage, mitteilungen: TestMitteilungen(),
                   einstellungen: MitteilungsEinstellungen(speicher: UserDefaults(suiteName: "MG3-\(UUID().uuidString)")!))
    }
    func gemeldet() -> [GartenKurzinfo]? { ablage.lesenAlle().first?.garten }

    await Austausch.meldeAlleGaerten(kontext: kontext, dienste: dienste(BeispielAnbieter()))
    #expect(gemeldet()?.map(\.ort) == [garten.name])
    // Ohne Verbindung bleibt die letzte Angabe, ohne die Rolle fällt sie weg.
    await Austausch.meldeAlleGaerten(kontext: kontext, dienste: dienste(TestAnbieter(.failure(.keineVerbindung))))
    #expect(gemeldet()?.count == 1)
    orte.setzeRolle(nil, fuer: garten)
    await Austausch.meldeAlleGaerten(kontext: kontext, dienste: dienste(BeispielAnbieter()))
    #expect(gemeldet()?.isEmpty == true)
}
