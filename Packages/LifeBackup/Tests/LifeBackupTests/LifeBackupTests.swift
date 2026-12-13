import Testing
@testable import LifeBackup

/// Grundgerüst-Test aus Phase P8: prüft nur, dass das Paket gebaut und geladen wird.
@Test func paketWirdGeladen() {
    #expect(LifeBackupPaket.name == "LifeBackup")
}
