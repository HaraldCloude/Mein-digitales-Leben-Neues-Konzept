// Mein Wetter – Start der App.
// Steckt die Dienste zusammen und empfängt Sprungziele (meinwetter://…).

import SwiftData
import SwiftUI

@main
struct MeinWetterApp: App {
    /// Bei Oberflächen-Tests: Beispieldaten statt Internet, Speicher nur im Arbeitsspeicher.
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    private let speicher: ModelContainer
    private let dienste: AppDienste
    @State private var navigation = Navigation()

    init() {
        speicher = Speicher.erstellen(nurImArbeitsspeicher: Self.istOberflaechenTest)
        dienste = Self.istOberflaechenTest ? .beispiel() : .echt()
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, dienste: dienste)
                .onOpenURL { navigation.oeffne($0) }
        }
        .modelContainer(speicher)
    }
}
