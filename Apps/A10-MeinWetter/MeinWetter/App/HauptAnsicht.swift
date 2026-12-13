// Mein Wetter – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import LifeConnect
import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation
    let anbieter: any Wetteranbieter

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    inhalt(fuer: bereich)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(.blue)
    }

    @ViewBuilder
    private func inhalt(fuer bereich: Bereich) -> some View {
        switch bereich {
        case .wetter:
            WetterAnsicht(anbieter: anbieter)
        case .orte, .warnungen, .einstellungen:
            PlatzhalterAnsicht(bereich: bereich)
        }
    }
}
