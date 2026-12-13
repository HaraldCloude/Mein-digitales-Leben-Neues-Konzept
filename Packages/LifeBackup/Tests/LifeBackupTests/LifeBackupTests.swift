// Tests für LifeBackup (Phase P11). Nur Testdaten; wenige Rechenschritte, damit die Tests schnell sind.

import Foundation
import Testing
@testable import LifeBackup

private let inhalt = Data(#"{"orte":[{"name":"Musterstadt"}]}"#.utf8)
private let jetzt = Date(timeIntervalSince1970: 1_797_186_600)

private func sicherung(_ passwort: String = "Testpasswort1") throws -> Data {
    try Sicherungsdatei.erstellen(inhalt: inhalt, appNummer: "A10", appName: "Mein Wetter", datenVersion: 1,
                                  passwort: passwort, jetzt: jetzt, runden: 1_000)
}

@Test func sichernUndWiederherstellen() throws {
    let gelesen = try Sicherungsdatei.lesen(try sicherung(), passwort: "Testpasswort1", appNummer: "A10", hoechsteDatenVersion: 1)
    #expect(gelesen.inhalt == inhalt)
    #expect(gelesen.erstelltAm == jetzt)
    #expect(gelesen.appName == "Mein Wetter")
}

@Test func inhaltIstNichtLesbar() throws {
    let datei = String(decoding: try sicherung(), as: UTF8.self)
    #expect(!datei.contains("Musterstadt"))
}

@Test func falschesPasswort() throws {
    #expect(throws: SicherungsFehler.falschesPasswortOderBeschaedigt) {
        try Sicherungsdatei.lesen(try sicherung(), passwort: "Falsches1234", appNummer: "A10", hoechsteDatenVersion: 1)
    }
}

@Test func veraenderterKopfFaelltAuf() throws {
    var text = String(decoding: try sicherung(), as: UTF8.self)
    text = text.replacingOccurrences(of: "\"datenVersion\":1", with: "\"datenVersion\":0")
    #expect(throws: SicherungsFehler.falschesPasswortOderBeschaedigt) {
        try Sicherungsdatei.lesen(Data(text.utf8), passwort: "Testpasswort1", appNummer: "A10", hoechsteDatenVersion: 1)
    }
}

@Test func andereAppUndZuNeuUndKeineSicherung() throws {
    let daten = try sicherung()
    #expect(throws: SicherungsFehler.andereApp("Mein Wetter")) {
        try Sicherungsdatei.lesen(daten, passwort: "Testpasswort1", appNummer: "A01", hoechsteDatenVersion: 1)
    }
    #expect(throws: SicherungsFehler.zuNeu) {
        try Sicherungsdatei.lesen(daten, passwort: "Testpasswort1", appNummer: "A10", hoechsteDatenVersion: 0)
    }
    #expect(throws: SicherungsFehler.keineSicherung) {
        try Sicherungsdatei.lesen(Data("hallo".utf8), passwort: "Testpasswort1", appNummer: "A10", hoechsteDatenVersion: 1)
    }
}

@Test func passwortMindestensAchtZeichen() {
    #expect(throws: SicherungsFehler.passwortZuKurz) { try sicherung("kurz") }
    #expect(Sicherungsdatei.passwortReicht("12345678"))
}

@Test func zweiSicherungenSindVerschieden() throws {
    #expect(try sicherung() != sicherung())     // zufälliges Salz
}

@Test func dateiname() {
    #expect(Sicherungsdatei.dateiname(appName: "Mein Wetter", jetzt: jetzt) == "Mein Wetter Sicherung 2026-12-13")
}
