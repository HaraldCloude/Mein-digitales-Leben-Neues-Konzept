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
