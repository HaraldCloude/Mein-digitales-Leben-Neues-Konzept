// Mein Leben – Start der App.
// Empfängt Sprungziele (meinleben://…). Bei Oberflächen-Tests erfundene Termine statt Apple Kalender.

import LifeConnect
import LifeDesign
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
                .lifeTestfenster(Self.istOberflaechenTest)
                .onOpenURL { navigation.oeffne($0) }
        }
        .commands { Befehle(navigation: navigation) }
    }
}
