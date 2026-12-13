import Testing
@testable import LifeConnect

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeConnectPaket.name == "LifeConnect")
}
