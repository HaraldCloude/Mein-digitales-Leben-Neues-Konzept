// Mein Leben – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    switch bereich {
                    case .heute: HeuteAnsicht()
                    case .apps: AppsAnsicht()
                    case .einstellungen: EinstellungenAnsicht()
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(.indigo)
    }
}
