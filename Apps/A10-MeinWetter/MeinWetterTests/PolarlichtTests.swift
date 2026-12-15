// Logik-Tests für die Polarlicht-Aussicht (Mein Wetter, Etappe W13).

import Foundation
import LifeConnect
import Testing
@testable import MeinWetter

private let tromso = Koordinate(breitengrad: 69.65, laengengrad: 18.96)
private let reykjavik = Koordinate(breitengrad: 64.15, laengengrad: -21.94)
private let fairbanks = Koordinate(breitengrad: 64.84, laengengrad: -147.72)

private func zeit(_ text: String) -> Date { try! Date(text, strategy: .iso8601) }

private func kp(ab beginn: String, _ werte: [Double]) -> [KpWert] {
    werte.enumerated().map { KpWert(beginn: zeit(beginn).addingTimeInterval(Double($0.offset) * KpWert.dauer), kp: $0.element) }
}

private func wolken(ab beginn: String, stunden: Int, _ wert: (Int) -> Int) -> [Wetterstunde] {
    (0..<stunden).map {
        Wetterstunde(zeit: zeit(beginn).addingTimeInterval(Double($0) * 3600), temperatur: -5, symbol: .klarNacht,
                     regenwahrscheinlichkeit: nil, details: Wetterdetails(bewoelkung: wert($0)))
    }
}

@Test func polarlichtNurNoerdlichDesSechzigstenBreitengrads() {
    #expect(Polarlichtrechnung.istVerfuegbar(tromso))
    #expect(!Polarlichtrechnung.istVerfuegbar(Koordinate(breitengrad: 60, laengengrad: 10)))
    #expect(!Polarlichtrechnung.istVerfuegbar(Koordinate(breitengrad: 50.9, laengengrad: 11)))
    #expect(!Polarlichtrechnung.istVerfuegbar(Koordinate(breitengrad: -70, laengengrad: 11)))
}

@Test func magnetischeBreite() {
    #expect(abs(Polarlichtrechnung.magnetischeBreite(tromso) - 67.5) < 1)
    #expect(abs(Polarlichtrechnung.magnetischeBreite(fairbanks) - 65.5) < 1)
    #expect(abs(Polarlichtrechnung.magnetischeBreite(Koordinate(breitengrad: 80.8, laengengrad: -72.8)) - 90) < 0.1)
}

@Test func aktivitaetNachKp() {
    #expect(Polarlichtrechnung.aktivitaet(kp: 1, magnetischeBreite: 67) == .gut)
    #expect(Polarlichtrechnung.aktivitaet(kp: 1, magnetischeBreite: 62) == .mittel)
    #expect(Polarlichtrechnung.aktivitaet(kp: 1, magnetischeBreite: 58) == .gering)
    #expect(Polarlichtrechnung.aktivitaet(kp: 5, magnetischeBreite: 58) == .gut)
    #expect(Polarlichtrechnung.aktivitaet(kp: 1, magnetischeBreite: 85) == .mittel)
}

@Test func sonnenhoehePasstZuBekanntenWerten() {
    // Tagundnachtgleiche am Äquator, Mittag: fast senkrecht. Sommersonnenwende in Tromsø: Mitternachtssonne.
    #expect(Polarlichtrechnung.sonnenhoehe(zeit("2026-03-20T12:07:00Z"), ort: Koordinate(breitengrad: 0, laengengrad: 0)) > 89)
    #expect(abs(Polarlichtrechnung.sonnenhoehe(zeit("2026-06-21T22:46:00Z"), ort: tromso) - 3.1) < 0.3)
    #expect(abs(Polarlichtrechnung.sonnenhoehe(zeit("2026-12-21T10:42:00Z"), ort: tromso) - (-3.1)) < 0.3)
}

@Test func klareNachtMitAktivitaetIstGut() throws {
    let naechte = Polarlichtrechnung.naechte(ort: tromso, kp: kp(ab: "2026-12-15T12:00:00Z", Array(repeating: 3, count: 24)),
                                             stunden: wolken(ab: "2026-12-15T12:00:00Z", stunden: 72) { _ in 10 },
                                             jetzt: zeit("2026-12-15T13:10:00Z"))
    #expect(naechte.count == 3)
    #expect(naechte.allSatisfy { $0.aussicht == .gut && $0.bewoelkung == 10 && $0.kp == 3 && $0.durchgehend })
    let erste = try #require(naechte[0].besteZeit)
    #expect(erste.start >= zeit("2026-12-15T13:00:00Z") && erste.end <= zeit("2026-12-16T09:00:00Z"))
}

@Test func besteZeitLiegtInDerWolkenluecke() throws {
    // Wolkenlos nur von 20 bis 23 Uhr UTC.
    let naechte = Polarlichtrechnung.naechte(1, ort: tromso, kp: kp(ab: "2026-12-15T12:00:00Z", Array(repeating: 3, count: 8)),
                                             stunden: wolken(ab: "2026-12-15T12:00:00Z", stunden: 24) { (8..<11).contains($0) ? 5 : 95 },
                                             jetzt: zeit("2026-12-15T13:10:00Z"))
    #expect(naechte[0].aussicht == .gut)
    #expect(!naechte[0].durchgehend)
    #expect(naechte[0].besteZeit == DateInterval(start: zeit("2026-12-15T20:00:00Z"), end: zeit("2026-12-15T23:00:00Z")))
}

@Test func wolkenVerschlechternDieAussicht() {
    #expect(Polarlichtrechnung.mitWolken(.gut, bewoelkung: nil) == .gut)
    #expect(Polarlichtrechnung.mitWolken(.gut, bewoelkung: 75) == .mittel)
    #expect(Polarlichtrechnung.mitWolken(.gering, bewoelkung: 75) == .gering)
    #expect(Polarlichtrechnung.mitWolken(.gut, bewoelkung: 90) == .gering)
}

@Test func gruendeFuerGeringeAussicht() {
    let jetzt = zeit("2026-12-15T13:10:00Z"), ruhig = kp(ab: "2026-12-15T12:00:00Z", Array(repeating: 0, count: 8))
    let helsinki = Koordinate(breitengrad: 60.3, laengengrad: 25)
    let klar = wolken(ab: "2026-12-15T12:00:00Z", stunden: 24) { _ in 0 }, bedeckt = wolken(ab: "2026-12-15T12:00:00Z", stunden: 24) { _ in 100 }
    #expect(Polarlichtrechnung.naechte(1, ort: helsinki, kp: ruhig, stunden: klar, jetzt: jetzt)[0].grund == .ruhig)
    #expect(Polarlichtrechnung.naechte(1, ort: tromso, kp: ruhig, stunden: bedeckt, jetzt: jetzt)[0].grund == .bedeckt)
    // Mitternachtssonne
    let sommer = Polarlichtrechnung.naechte(ort: tromso, kp: kp(ab: "2026-06-20T12:00:00Z", Array(repeating: 7, count: 24)), stunden: [],
                                            jetzt: zeit("2026-06-20T13:00:00Z"))
    #expect(sommer.allSatisfy { $0.aussicht == .gering && $0.grund == .hell })
}

@Test func laufendeNachtNachMitternachtUndWechselAmMorgen() {
    let werte = kp(ab: "2026-12-15T12:00:00Z", Array(repeating: 3, count: 24))
    // Reykjavík, 3 Uhr nachts: noch die laufende Nacht, nur Stunden ab jetzt.
    let nachts = Polarlichtrechnung.naechte(ort: reykjavik, kp: werte, stunden: [], jetzt: zeit("2026-12-16T03:20:00Z"))
    #expect(nachts[0].besteZeit?.start == zeit("2026-12-16T03:00:00Z"))
    #expect(nachts[0].bewoelkung == nil)
    // Vormittags ist es hell: Es zählt schon die kommende Nacht.
    let morgens = Polarlichtrechnung.naechte(ort: reykjavik, kp: werte, stunden: [], jetzt: zeit("2026-12-16T11:50:00Z"))
    #expect(morgens[0].besteZeit!.start > zeit("2026-12-16T16:00:00Z"))
}

@Test func ohneVorhersageKeineAussicht() {
    let naechte = Polarlichtrechnung.naechte(ort: fairbanks, kp: kp(ab: "2026-12-15T12:00:00Z", Array(repeating: 2, count: 8)), stunden: [],
                                             jetzt: zeit("2026-12-15T23:00:00Z"))
    #expect(naechte[0].aussicht == .gut)
    #expect(naechte[2].aussicht == nil && naechte[2].grund == nil)
}

@Test func kurzfristSiehtAuchNachNorden() {
    let karte = Polarlichtkarte(gueltigUm: .now, punkte: [(19, 72, 30)])
    #expect(Polarlichtrechnung.staerke(karte, ort: tromso) == 30)
    #expect(Polarlichtrechnung.staerke(karte, ort: Koordinate(breitengrad: 65, laengengrad: 19)) == 0)
    #expect(Polarlichtrechnung.kurzfrist(staerke: 30) == .gut)
    #expect(Polarlichtrechnung.kurzfrist(staerke: 4) == .gering)
}

@MainActor @Test func veraltetePolarlichtkarteWirdNichtGezeigt() async throws {
    var jetzt = Date()
    let dienst = UmweltDienst(pollen: BeispielPollen(), luft: BeispielLuft(),
                              quellen: QuellenEinstellungen(speicher: UserDefaults(suiteName: "P-\(UUID())")!), jetzt: { jetzt })
    #expect(try await dienst.polarlichtkarte() != nil)
    jetzt.addTimeInterval(3 * 3600)
    #expect(try await dienst.polarlichtkarte() == nil)
}
