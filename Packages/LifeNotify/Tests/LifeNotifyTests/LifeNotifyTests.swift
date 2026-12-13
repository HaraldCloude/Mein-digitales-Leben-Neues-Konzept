import Testing
@testable import LifeNotify

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeNotifyPaket.name == "LifeNotify")
}
