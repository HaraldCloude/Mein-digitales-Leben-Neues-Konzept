// Tests für LifeDesign (Phase P11).

import SwiftUI
import Testing
@testable import LifeDesign

@Test func erkennungsfarbenAusDesignMd() {
    #expect(LifeTheme.meinLeben.farbe == .indigo)
    #expect(LifeTheme.meinLeben.symbol == "house.fill")
    #expect(LifeTheme.meinWetter.farbe == .blue)
    #expect(LifeTheme.meinWetter.symbol == "cloud.sun.fill")
    #expect(LifeTheme.fuer("A02").farbe == .green)
}

@Test func offeneAppsGrauMitPlatzhalter() {
    for nummer in ["A11", "A16", "X99"] {
        #expect(LifeTheme.fuer(nummer).farbe == .gray)
        #expect(LifeTheme.fuer(nummer).symbol == "square.dashed")
    }
}

@Test func hinweiseHabenImmerEinSymbol() {
    #expect(LifeNotice.Art.allCases.allSatisfy { !$0.symbol.isEmpty })
    #expect(LifeNotice.Art.warnung.farbe == .orange)
    #expect(LifeNotice.Art.fehler.farbe == .red)
    #expect(LifeNotice.Art.erledigt.farbe == .green)
}

// MARK: - Kontrast (Phase P13, O15)

@Test func kontrastVonSchwarzAufWeissIst21() {
    let weiss = Color.Resolved(red: 1, green: 1, blue: 1), schwarz = Color.Resolved(red: 0, green: 0, blue: 0)
    #expect(abs(LifeKontrast.verhaeltnis(weiss, schwarz) - 21) < 0.01)
}

@Test(arguments: [ColorScheme.light, .dark])
func alleErkennungsfarbenAlsSchriftLesbar(_ schema: ColorScheme) {
    var umgebung = EnvironmentValues()
    umgebung.colorScheme = schema
    for nummer in (1...16).map({ String(format: "A%02d", $0) }) {
        let farbe = LifeTheme.fuer(nummer).farbe.resolve(in: umgebung)
        let text = LifeKontrast.textfarbe(farbe, schema: schema)
        let wert = LifeKontrast.verhaeltnis(text, LifeKontrast.kartenflaeche(schema))
        #expect(wert >= LifeKontrast.mindestens, "\(nummer) \(schema): \(wert)")
    }
}

@Test func lesbareFarbeBleibtUnveraendertWennSieSchonReicht() {
    let schwarz = Color.Resolved(red: 0, green: 0, blue: 0)
    #expect(LifeKontrast.textfarbe(schwarz, schema: .light) == schwarz)
}

/// Nur so weit abdunkeln oder aufhellen wie nötig: Grün bleibt grün und wird nicht fast schwarz.
@Test(arguments: [ColorScheme.light, .dark])
func lesbareFarbeNurSoWeitWieNoetig(_ schema: ColorScheme) {
    let flaeche = LifeKontrast.kartenflaeche(schema)
    let soll: Float = schema == .dark ? 28.0 / 255 : 242.0 / 255      // #1C1C1E bzw. #F2F2F7
    #expect(abs(flaeche.red - soll) < 0.01)
    var umgebung = EnvironmentValues()
    umgebung.colorScheme = schema
    for nummer in (1...16).map({ String(format: "A%02d", $0) }) {
        let farbe = LifeTheme.fuer(nummer).farbe.resolve(in: umgebung)
        guard LifeKontrast.verhaeltnis(farbe, flaeche) < LifeKontrast.mindestens else { continue }
        let wert = LifeKontrast.verhaeltnis(LifeKontrast.textfarbe(farbe, schema: schema), flaeche)
        #expect(wert < 5.5, "\(nummer) \(schema): \(wert)")
    }
}
