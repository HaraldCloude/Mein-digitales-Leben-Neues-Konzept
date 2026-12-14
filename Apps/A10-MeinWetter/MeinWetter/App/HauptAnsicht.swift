// Mein Wetter – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import LifeDesign
import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation
    let dienste: AppDienste

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    inhalt(fuer: bereich)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .lifeSeitenleiste()
        .tint(.blue)
        .environment(navigation)
    }

    @ViewBuilder
    private func inhalt(fuer bereich: Bereich) -> some View {
        switch bereich {
        case .wetter: WetterAnsicht(navigation: navigation, dienste: dienste)
        case .orte: OrteAnsicht(dienste: dienste)
        case .warnungen: WarnungenAnsicht(dienste: dienste)
        case .einstellungen: EinstellungenAnsicht(dienste: dienste)
        }
    }
}
