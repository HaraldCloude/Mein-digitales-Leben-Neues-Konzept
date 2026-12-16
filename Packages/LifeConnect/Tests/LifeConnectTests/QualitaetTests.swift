// Ergänzende Tests aus Phase P13 (Lücken in der Testabdeckung).

import Foundation
import Testing
@testable import LifeConnect

// MARK: Datenschutz: Standort wird gerundet (D025)

@Test func standortWirdAufEtwaEinenKilometerGerundet() {
    let genau = Koordinate(breitengrad: 50.979_43, laengengrad: 11.329_87)
    let gerundet = genau.gerundet
    #expect(gerundet.breitengrad == 50.98)
    #expect(gerundet.laengengrad == 11.33)
    // Höchstens eine halbe Hundertstel-Stelle Abweichung (≈ 550 m in Nord-Süd-Richtung).
    #expect(abs(gerundet.breitengrad - genau.breitengrad) <= 0.005)
    #expect(abs(gerundet.laengengrad - genau.laengengrad) <= 0.005)
}

@Test func negativeKoordinatenWerdenEbensoGerundet() {
    let g = Koordinate(breitengrad: -33.868_82, laengengrad: -151.209_29).gerundet
    #expect(g.breitengrad == -33.87)
    #expect(g.laengengrad == -151.21)
}

// MARK: Freigaben

@Test func freigabenHabenDeutscheTexte() {
    #expect(Freigabe.nichtGefragt.text == "noch nicht gefragt")
    #expect(Freigabe.erteilt.text == "erteilt")
    #expect(Freigabe.abgelehnt.text == "nicht erteilt")
    #expect(FreigabeArt.standort.name == "Standort")
    #expect(FreigabeArt.kalender.name == "Kalender")
    #expect(FreigabeArt.kamera.name == "Kamera")
}

@Test func freigabenFuehrenZurPassendenSystemeinstellung() {
    for art in FreigabeArt.allCases {
        #expect(art.macEinstellungen?.scheme == "x-apple.systempreferences")
        #expect(!art.symbol.isEmpty)
        #expect(art.id == art.rawValue)
    }
    #expect(FreigabeArt.standort.macEinstellungen?.absoluteString.contains("LocationServices") == true)
    #expect(FreigabeArt.kalender.macEinstellungen?.absoluteString.contains("Calendars") == true)
}

// MARK: Termine

@Test func termineMitGleichemBeginnNachTitel() {
    let t = Date(timeIntervalSince1970: 1_800_000_000)
    let b = Termin(kennung: "1", titel: "B", beginn: t, ende: t, ganztaegig: false)
    let a = Termin(kennung: "2", titel: "A", beginn: t, ende: t, ganztaegig: false)
    #expect(Termin.sortiert([b, a]).map(\.titel) == ["A", "B"])
    #expect(a.id != b.id)
}
