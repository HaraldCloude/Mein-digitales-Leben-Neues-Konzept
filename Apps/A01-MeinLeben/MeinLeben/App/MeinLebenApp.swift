// Mein Leben – Start der App.
// Empfängt Sprungziele (meinleben://…). Bei Oberflächen-Tests erfundene Termine statt Apple Kalender.

import LifeConnect
import SwiftUI

@main
struct MeinLebenApp: App {
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    @State private var navigation = Navigation()
    private let kalender: any Kalenderleser = istOberflaechenTest ? BeispielKalender() : AppleKalender()
    private let ablage: any Austauschablage = istOberflaechenTest ? OrdnerAblage(ordner: nil) : OrdnerAblage.appGruppe()

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, kalender: kalender, ablage: ablage)
                .onOpenURL { navigation.oeffne($0) }
        }
        .commands { Befehle(navigation: navigation) }
        #if os(macOS)
        // Mac: neues Fenster mittig auf dem Hauptbildschirm, groß genug für zwei Spalten (Phase P12).
        .defaultWindowPlacement { _, kontext in
            let flaeche = kontext.defaultDisplay.visibleRect
            let groesse = CGSize(width: min(1100, flaeche.width - 80), height: min(760, flaeche.height - 80))
            return WindowPlacement(CGPoint(x: flaeche.midX - groesse.width / 2, y: flaeche.midY - groesse.height / 2),
                                   size: groesse)
        }
        #endif
    }
}
