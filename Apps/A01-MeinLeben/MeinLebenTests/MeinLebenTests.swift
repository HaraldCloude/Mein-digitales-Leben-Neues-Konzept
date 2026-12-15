// Logik-Tests für Mein Leben (Swift Testing), Phase P9.

import Foundation
import Testing
@testable import MeinLeben

@Test func katalogHatSechzehnAppsInReihenfolge() {
    let nummern = AppKatalog.alle.map(\.nummer)
    #expect(nummern == (1...16).map { String(format: "A%02d", $0) })
    #expect(Set(AppKatalog.alle.map(\.name)).count == 16)
}

@Test func gebautSindMeinLebenMeinGartenUndMeinWetter() {
    #expect(AppKatalog.alle.filter(\.istGebaut).map(\.nummer) == ["A01", "A02", "A10"])
}

@Test func heuteZeigtNurAndereVerfuegbareApps() {
    #expect(AppKatalog.verfuegbareFuerHeute.map(\.name) == ["Mein Garten", "Mein Wetter"])
}

@Test func adresseVonMeinWetter() throws {
    let wetter = try #require(AppKatalog.alle.first { $0.nummer == "A10" })
    #expect(wetter.adresse?.absoluteString == "meinwetter://wetter")
}

@Test func sprungziele() throws {
    #expect(Bereich.aus(try #require(URL(string: "meinleben://apps"))) == .apps)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://Einstellungen"))) == .einstellungen)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://irgendwas"))) == .heute)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://apps"))) == .heute)
}

// MARK: - Datum und Uhr

@Test func zeigerDerAnalogenUhr() {
    #expect(AnalogUhr.winkel(stunde: 15, minute: 0) == (90, 0))
    #expect(AnalogUhr.winkel(stunde: 0, minute: 30) == (15, 180))
    #expect(AnalogUhr.winkel(stunde: 23, minute: 59).stunde < 360)
}
