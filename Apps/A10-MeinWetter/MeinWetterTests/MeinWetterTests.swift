// Logik-Tests für Mein Wetter (Swift Testing) – Grundgerüst aus Phase P8.

import Testing
@testable import MeinWetter

@Test func anzeigenameStimmt() {
    #expect(AppInfo.anzeigename == "Mein Wetter")
}
