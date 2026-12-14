// Tests für LifeSettings (Phase P11): Aufbau der Konfiguration.

import Foundation
import LifeConnect
import LifeNotify
import Testing
@testable import LifeSettings

@MainActor @Test func konfigurationOhneSicherungUndMitteilungen() {
    var geloescht = false
    let konfiguration = GrundblockKonfiguration(
        app: .meinLeben, datenquellen: [("Termine", "Apple Kalender")], freigaben: [],
        mitteilungen: nil, sicherung: nil, loeschenText: "Löscht alles.", loeschen: { geloescht = true })
    #expect(konfiguration.app.name == "Mein Leben")
    #expect(konfiguration.sicherung == nil)
    konfiguration.loeschen()
    #expect(geloescht)
}

@MainActor @Test func sicherungsAnbindungGibtDatenWeiter() throws {
    var zurueck: (Data, Int)?
    let anbindung = SicherungsAnbindung(datenVersion: 1, exportieren: { Data("[]".utf8) },
                                        wiederherstellen: { zurueck = ($0, $1) })
    let daten = try anbindung.exportieren()
    try anbindung.wiederherstellen(daten, 1)
    #expect(zurueck?.0 == Data("[]".utf8))
    #expect(zurueck?.1 == 1)
}

@MainActor @Test func versionTextVorhanden() {
    #expect(!UeberAbschnitt.version.isEmpty)
}
