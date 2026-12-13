// Mein Leben – Start der App (Phase P9).
// Empfängt Sprungziele (meinleben://…).

import SwiftUI

@main
struct MeinLebenApp: App {
    @State private var navigation = Navigation()

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation)
                .onOpenURL { navigation.oeffne($0) }
        }
    }
}
