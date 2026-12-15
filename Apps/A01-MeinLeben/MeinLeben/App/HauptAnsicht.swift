// Mein Leben – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import LifeConnect
import LifeDesign
import LifeSettings
import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation
    let kalender: any Kalenderleser
    let ablage: any Austauschablage
    let sperre: AppSperre
    let heute: HeuteEinstellungen
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    switch bereich {
                    case .heute: HeuteAnsicht(kalender: kalender, ablage: ablage, einstellungen: heute)
                    case .planen: PlanenAnsicht(jetzt: navigation.jetzt, ablage: ablage)
                    case .apps: AppsAnsicht()
                    case .einstellungen: EinstellungenAnsicht(kalender: kalender, sperre: sperre, heute: heute)
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        // iPad: Seitenleiste von Anfang an zeigen (NAVIGATION.md 1, D016).
        .lifeSeitenleiste()
        .tint(.indigo)
        .environment(navigation)
        .onChange(of: phase, initial: true) { if phase == .active { navigation.jetzt = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            navigation.jetzt = Date()
        }
    }
}
