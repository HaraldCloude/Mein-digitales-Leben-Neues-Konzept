// Mein Wetter – Start der App (Phase P9).
// Steckt die Dienste zusammen und empfängt Sprungziele (meinwetter://…).

import LifeConnect
import SwiftData
import SwiftUI

@main
struct MeinWetterApp: App {
    /// Bei Oberflächen-Tests: Beispieldaten statt Internet, Speicher nur im Arbeitsspeicher.
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    private let zwischenspeicher: ModelContainer
    private let anbieter: any Wetteranbieter
    @State private var navigation = Navigation()

    init() {
        zwischenspeicher = Zwischenspeicher.erstellen(nurImArbeitsspeicher: Self.istOberflaechenTest)
        anbieter = Self.istOberflaechenTest ? BeispielAnbieter() : BrightSkyAnbieter()
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, anbieter: anbieter)
                .onOpenURL { navigation.oeffne($0) }
        }
        .modelContainer(zwischenspeicher)
    }
}
