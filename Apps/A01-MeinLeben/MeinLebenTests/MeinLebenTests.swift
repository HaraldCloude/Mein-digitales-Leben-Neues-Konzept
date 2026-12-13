// Logik-Tests für Mein Leben (Swift Testing) – Grundgerüst aus Phase P8.

import Testing
@testable import MeinLeben

@Test func anzeigenameStimmt() {
    #expect(AppInfo.anzeigename == "Mein Leben")
}
