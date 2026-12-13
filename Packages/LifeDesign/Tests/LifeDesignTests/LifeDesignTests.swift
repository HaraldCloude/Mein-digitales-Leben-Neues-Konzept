import Testing
@testable import LifeDesign

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeDesignPaket.name == "LifeDesign")
}
