// Tests für Wiederholungen (Mein Garten, Etappe MG2). Feste Zeitzone Europe/Berlin.

import Foundation
import Testing
@testable import LifeTime

private let zeit: Zeitangaben = {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return Zeitangaben(kalender: k)
}()

private func tag(_ text: String) -> Date {
    let t = text.split(separator: "-").compactMap { Int($0) }
    return zeit.kalender.date(from: DateComponents(year: t[0], month: t[1], day: t[2], hour: 12))!
}

@Test(arguments: ["einmalig", "tage:3", "wochen:2", "monate:3", "wochentage:2,5", "jaehrlich"])
func speichernUndLesen(_ text: String) { #expect(Wiederholung(rawValue: text)?.rawValue == text) }

@Test(arguments: ["", "tage", "tage:0", "wochen:-1", "wochentage:", "wochentage:9", "monat:1", "monate:0"])
func ungueltigeWiederholung(_ text: String) { #expect(Wiederholung(rawValue: text) == nil) }

@Test func texte() {
    #expect(Wiederholung.tage(3).text == "alle 3 Tage")
    #expect(Wiederholung.tage(1).text == "jeden Tag")
    #expect(Wiederholung.wochen(1).text == "jede Woche")
    #expect(Wiederholung.wochentage([1, 5, 2]).text == "Mo., Do., So.")
}

@Test func abstandZaehltAbDemAbhaken() {
    // Fällig am 10., erst am 12. erledigt: nächster Termin am 15.
    #expect(zeit.naechsterTermin(.tage(3), faellig: tag("2026-12-10"), erledigt: tag("2026-12-12")) == tag("2026-12-15"))
    #expect(zeit.naechsterTermin(.wochen(2), faellig: tag("2026-12-10"), erledigt: tag("2026-12-09")) == tag("2026-12-23"))
    #expect(zeit.naechsterTermin(.einmalig, faellig: tag("2026-12-10"), erledigt: tag("2026-12-10")) == nil)
}

@Test func ueberDieZeitumstellung() {
    #expect(zeit.naechsterTermin(.tage(1), faellig: tag("2026-03-28"), erledigt: tag("2026-03-28")) == tag("2026-03-29"))
    #expect(zeit.naechsterTermin(.tage(1), faellig: tag("2026-10-24"), erledigt: tag("2026-10-24")) == tag("2026-10-25"))
}

@Test func festeWochentageBleiben() {
    let moUndDo = Wiederholung.wochentage([2, 5])                       // 14.12.2026 ist ein Montag
    #expect(zeit.ersterTermin(moUndDo, ab: tag("2026-12-14")) == tag("2026-12-14"))
    #expect(zeit.ersterTermin(moUndDo, ab: tag("2026-12-15")) == tag("2026-12-17"))
    #expect(zeit.naechsterTermin(moUndDo, faellig: tag("2026-12-14"), erledigt: tag("2026-12-14")) == tag("2026-12-17"))
    #expect(zeit.naechsterTermin(moUndDo, faellig: tag("2026-12-14"), erledigt: tag("2026-12-13")) == tag("2026-12-17"))
    #expect(zeit.naechsterTermin(moUndDo, faellig: tag("2026-12-14"), erledigt: tag("2026-12-16")) == tag("2026-12-17"))
    #expect(zeit.naechsterTermin(.wochentage([2]), faellig: tag("2026-12-14"), erledigt: tag("2026-12-14")) == tag("2026-12-21"))
}

@Test func jaehrlichBleibtAmDatum() {
    #expect(zeit.naechsterTermin(.jaehrlich, faellig: tag("2026-03-01"), erledigt: tag("2026-03-20")) == tag("2027-03-01"))
    #expect(zeit.naechsterTermin(.jaehrlich, faellig: tag("2026-03-01"), erledigt: tag("2026-02-20")) == tag("2027-03-01"))
    #expect(zeit.naechsterTermin(.jaehrlich, faellig: tag("2024-03-01"), erledigt: tag("2026-03-20")) == tag("2027-03-01"))
}

// MARK: - Fester Takt (Mein Leben, Etappe ML2)

@Test func festerTaktBleibtBeimAnker() {
    func naechster(_ w: Wiederholung, _ anker: String, _ faellig: String, _ erledigt: String) -> Date? {
        zeit.naechsterKalendertermin(w, anker: tag(anker), faellig: tag(faellig), erledigt: tag(erledigt))
    }
    // Wöchentlich montags, erst am Mittwoch erledigt: wieder Montag. Drei Wochen versäumt: ein Termin, kein Nachholen.
    #expect(naechster(.wochen(1), "2026-12-14", "2026-12-14", "2026-12-16") == tag("2026-12-21"))
    #expect(naechster(.wochen(1), "2026-11-23", "2026-11-23", "2026-12-15") == tag("2026-12-21"))
    // Vor der Zeit erledigt: der fällige Termin zählt.
    #expect(naechster(.tage(2), "2026-12-14", "2026-12-16", "2026-12-15") == tag("2026-12-18"))
    #expect(naechster(.einmalig, "2026-12-14", "2026-12-14", "2026-12-14") == nil)
    #expect(naechster(.wochentage([2]), "2026-12-14", "2026-12-14", "2026-12-14") == tag("2026-12-21"))
    #expect(naechster(.tage(1), "2026-03-01", "2026-03-28", "2026-03-28") == tag("2026-03-29"))   // Zeitumstellung
}

@Test func monatsendeUndSchaltjahr() {
    func naechster(_ w: Wiederholung, _ anker: String, _ faellig: String) -> Date? {
        zeit.naechsterKalendertermin(w, anker: tag(anker), faellig: tag(faellig), erledigt: tag(faellig))
    }
    #expect(naechster(.monate(1), "2026-01-31", "2026-01-31") == tag("2026-02-28"))
    #expect(naechster(.monate(1), "2026-01-31", "2026-02-28") == tag("2026-03-31"))
    #expect(naechster(.monate(3), "2026-01-31", "2026-01-31") == tag("2026-04-30"))
    #expect(naechster(.jaehrlich, "2028-02-29", "2028-02-29") == tag("2029-02-28"))
    #expect(naechster(.jaehrlich, "2028-02-29", "2031-02-28") == tag("2032-02-29"))
    #expect(zeit.naechsterTermin(.monate(1), faellig: tag("2026-01-31"), erledigt: tag("2026-01-31")) == tag("2026-02-28"))
    #expect(Wiederholung.monate(1).text == "jeden Monat")
    #expect(Wiederholung.monate(3).text == "alle 3 Monate")
}

@Test func versaeumteTermineZaehlen() {
    func anzahl(_ w: Wiederholung, _ faellig: String) -> Int {
        zeit.versaeumteTermine(w, anker: tag(faellig), faellig: tag(faellig), jetzt: tag("2026-12-15"))
    }
    #expect(anzahl(.tage(1), "2026-12-12") == 3)
    #expect(anzahl(.wochen(1), "2026-12-14") == 0)
    #expect(anzahl(.einmalig, "2026-12-01") == 0)
    #expect(anzahl(.tage(1), "2020-01-01") == 99)
}
