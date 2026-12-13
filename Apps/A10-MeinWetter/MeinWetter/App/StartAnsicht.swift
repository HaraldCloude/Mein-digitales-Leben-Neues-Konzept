// Mein Wetter – Startansicht des Grundgerüsts (Phase P8).

import SwiftUI

/// Enthält die Angaben, die das Grundgerüst anzeigt.
enum AppInfo {
    /// Name der App, so wie er auf dem Bildschirm steht.
    static let anzeigename = "Mein Wetter"
}

/// Zeigt im Grundgerüst nur den Namen der App.
struct StartAnsicht: View {
    var body: some View {
        Text(AppInfo.anzeigename)
            .font(.largeTitle)
            .accessibilityIdentifier("app-name")
            .padding()
    }
}

#Preview {
    StartAnsicht()
}
