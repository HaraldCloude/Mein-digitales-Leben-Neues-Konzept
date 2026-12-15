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

@Test(arguments: ["einmalig", "tage:3", "wochen:2", "wochentage:2,5", "jaehrlich"])
func speichernUndLesen(_ text: String) { #expect(Wiederholung(rawValue: text)?.rawValue == text) }

@Test(arguments: ["", "tage", "tage:0", "wochen:-1", "wochentage:", "wochentage:9", "monat:1"])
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
