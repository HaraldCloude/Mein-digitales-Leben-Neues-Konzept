// Mein Wetter – Menüleiste und Tastenkürzel (NAVIGATION.md 1, Phase P12).
// Mac: Menü „Darstellung“ mit den Bereichen (⌘1–⌘4) und „Aktualisieren“ (⌘R), ⌘, öffnet die Einstellungen.
// Gilt auch auf dem iPad mit Tastatur (Liste der Kürzel bei gedrückter ⌘-Taste).

import SwiftUI

struct Befehle: Commands {
    let navigation: Navigation

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            ForEach(Bereich.allCases) { bereich in
                Button(bereich.titel) { navigation.bereich = bereich }
                    .keyboardShortcut(bereich.taste, modifiers: .command)
            }
            Divider()
            Button("Aktualisieren") { navigation.aktualisierung += 1 }
                .keyboardShortcut("r", modifiers: .command)
            Divider()
        }
        CommandGroup(replacing: .appSettings) {
            Button("Einstellungen …") { navigation.bereich = .einstellungen }
                .keyboardShortcut(",", modifiers: .command)
        }
    }
}
