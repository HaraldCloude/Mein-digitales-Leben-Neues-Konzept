// Mein Leben – Start der App.
// Empfängt Sprungziele (meinleben://…). Bei Oberflächen-Tests erfundene Termine statt Apple Kalender.

import LifeConnect
import SwiftUI

@main
struct MeinLebenApp: App {
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    @State private var navigation = Navigation()
    private let kalender: any Kalenderleser = istOberflaechenTest ? BeispielKalender() : AppleKalender()

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, kalender: kalender)
                .onOpenURL { navigation.oeffne($0) }
        }
    }
}
