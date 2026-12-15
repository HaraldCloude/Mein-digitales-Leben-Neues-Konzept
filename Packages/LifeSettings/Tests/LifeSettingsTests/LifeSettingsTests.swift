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

// MARK: - Sperre (Etappe GD1)

@MainActor
private func zustand(an: Bool, _ ergebnisse: [EntsperrErgebnis] = []) -> SperrZustand {
    let speicher = UserDefaults(suiteName: "LifeSettingsTests-\(UUID().uuidString)")!
    let sperre = AppSperre(speicher: speicher, entsperrer: TestEntsperrer(ergebnisse))
    sperre.eingeschaltet = an
    return SperrZustand(sperre: sperre, appName: "Mein Garten")
}

@MainActor @Test func ohneSperreBleibtAllesOffen() async {
    let z = zustand(an: false)
    z.verdecken()
    z.sperren()
    #expect(!z.sichtbar)
}

@MainActor @Test func startetGesperrtUndFragtNurEinmalVonSelbst() async {
    let z = zustand(an: true, [.abgebrochen])
    #expect(z.gesperrt)
    await z.imVordergrund()
    #expect(z.gesperrt)
    await z.imVordergrund()          // nach „Abbrechen“ keine neue Abfrage, sonst käme sie endlos
    #expect(z.gesperrt)
    await z.entsperren()
    #expect(!z.gesperrt)
}

@MainActor @Test func verdecktInDerUebersichtSperrtErstImHintergrund() async {
    let z = zustand(an: true)
    await z.imVordergrund()
    z.verdecken()
    #expect(z.sichtbar && !z.gesperrt)
    await z.imVordergrund()
    #expect(!z.sichtbar)
    z.verdecken()
    z.sperren()
    #expect(z.gesperrt)
    await z.imVordergrund()
    #expect(!z.sichtbar)
}

@MainActor @Test func ohneGeraetecodeSperrtDieAppNiemandenAus() async {
    let z = zustand(an: true, [.ohneCode])
    await z.imVordergrund()
    #expect(!z.gesperrt)
}
