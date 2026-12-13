import Testing
@testable import LifeTime

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeTimePaket.name == "LifeTime")
}
