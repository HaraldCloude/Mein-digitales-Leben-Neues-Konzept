import Testing
@testable import LifeSettings

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeSettingsPaket.name == "LifeSettings")
}
