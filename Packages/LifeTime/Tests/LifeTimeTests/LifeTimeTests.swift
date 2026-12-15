// Tests für LifeTime (Phase P11). Feste Zeitzone Europe/Berlin, feste Zeitpunkte.

import Foundation
import Testing
@testable import LifeTime

private let zeit: Zeitangaben = {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return Zeitangaben(kalender: k)
}()

/// Sonntag, 13.12.2026, 19:30 Uhr in Berlin.
private let jetzt = Date(timeIntervalSince1970: 1_797_186_600)

@Test func standGeradeEbenUndMinuten() {
    #expect(zeit.stand(jetzt.addingTimeInterval(-20), jetzt: jetzt) == "Stand: gerade eben")
    #expect(zeit.stand(jetzt.addingTimeInterval(-10 * 60), jetzt: jetzt) == "Stand: vor 10 Min.")
}

@Test func standHeuteUhrzeitSonstDatum() {
    #expect(zeit.stand(jetzt.addingTimeInterval(-2 * 3600), jetzt: jetzt) == "Stand: 17:30")
    #expect(zeit.stand(jetzt.addingTimeInterval(-24 * 3600), jetzt: jetzt) == "Stand: 12.12., 19:30")
}

@Test func tagesnamen() {
    #expect(zeit.tag(jetzt, jetzt: jetzt) == "Heute")
    #expect(zeit.tag(jetzt.addingTimeInterval(86_400), jetzt: jetzt) == "Morgen")
    #expect(zeit.tag(jetzt.addingTimeInterval(2 * 86_400), jetzt: jetzt) == "Dienstag")
    #expect(zeit.tag(jetzt.addingTimeInterval(7 * 86_400), jetzt: jetzt) == "So. 20.12.")
}

@Test func gueltigkeit() {
    let bis = jetzt.addingTimeInterval(14.5 * 3600)          // Mo. 14.12., 10:00
    #expect(zeit.gueltigBis(bis, jetzt: jetzt) == "bis Mo. 14.12., 10:00")
    #expect(zeit.gueltigBis(jetzt.addingTimeInterval(3600), jetzt: jetzt) == "bis 20:30")
    #expect(zeit.zeitraum(von: jetzt.addingTimeInterval(-1.5 * 3600), bis: bis, jetzt: jetzt) == "18:00 bis Mo. 14.12., 10:00")
    #expect(zeit.zeitraum(von: nil, bis: nil, jetzt: jetzt) == nil)
}

@Test func faelligkeit() {
    #expect(zeit.faelligkeit(jetzt.addingTimeInterval(-86_400), jetzt: jetzt) == .ueberfaellig)
    #expect(zeit.faelligkeit(jetzt.addingTimeInterval(3600), jetzt: jetzt) == .heute)
    #expect(zeit.faelligkeit(jetzt.addingTimeInterval(86_400), jetzt: jetzt) == .spaeter)
    #expect(Zeitangaben.Faelligkeit.heute.text == "heute fällig")
}

@Test func aelterAlsDreissigTage() {
    #expect(zeit.aelterAls(tagen: 30, jetzt.addingTimeInterval(-31 * 86_400), jetzt: jetzt))
    #expect(!zeit.aelterAls(tagen: 30, jetzt.addingTimeInterval(-29 * 86_400), jetzt: jetzt))
}

@Test func wochentagDatumUndKalenderwoche() {
    #expect(zeit.wochentag(jetzt) == "Sonntag")
    #expect(zeit.datumLang(jetzt) == "13. Dezember 2026")
    #expect(zeit.kalenderwoche(jetzt) == 50)                                     // Sonntag gehört zur alten Woche
    #expect(zeit.kalenderwoche(jetzt.addingTimeInterval(86_400)) == 51)          // Montag, 14.12.2026
    #expect(zeit.kalenderwoche(jetzt.addingTimeInterval(19 * 86_400)) == 53)     // 1.1.2027 liegt noch in KW 53
    #expect(zeit.kalenderwoche(jetzt.addingTimeInterval(22 * 86_400)) == 1)      // Montag, 4.1.2027
}
