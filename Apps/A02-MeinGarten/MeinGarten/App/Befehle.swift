// Mein Garten – Menüleiste und Tastenkürzel (NAVIGATION.md 1): ⌘1 … für die Bereiche, ⌘, für die Einstellungen.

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
        }
        CommandGroup(replacing: .appSettings) {
            Button("Einstellungen …") { navigation.bereich = .einstellungen }
                .keyboardShortcut(",", modifiers: .command)
        }
    }
}
