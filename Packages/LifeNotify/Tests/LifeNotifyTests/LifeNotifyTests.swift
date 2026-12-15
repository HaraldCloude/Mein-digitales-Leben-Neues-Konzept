// Tests für LifeNotify (Phase P11). Eigener, leerer Einstellungsspeicher je Test.

import Foundation
import LifeTime
import Testing
@testable import LifeNotify

private func neueEinstellungen() -> MitteilungsEinstellungen {
    let name = "LifeNotifyTests-\(UUID().uuidString)"
    let speicher = UserDefaults(suiteName: name)!
    speicher.removePersistentDomain(forName: name)
    return MitteilungsEinstellungen(speicher: speicher)
}

private let jetzt = Date(timeIntervalSince1970: 1_797_186_600)
private let tag: TimeInterval = 86_400

@Test func jedeKennungNurEinmal() {
    let e = neueEinstellungen()
    #expect(e.neu(["frost", "glaette"]) == ["frost", "glaette"])
    #expect(e.neu(["frost", "sturm"]) == ["sturm"])
    #expect(e.neu(["frost", "glaette", "sturm"]).isEmpty)
}

@Test func standardmaessigEingeschaltet() {
    let e = neueEinstellungen()
    #expect(e.eingeschaltet)
    e.eingeschaltet = false
    #expect(!e.eingeschaltet)
}

@Test func sicherungsErinnerungNachDreissigTagenUndNurEinmal() {
    let e = neueEinstellungen()
    #expect(e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: jetzt - 29 * tag, sprungziel: nil, jetzt: jetzt) == nil)
    let erinnerung = e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: jetzt - 31 * tag, sprungziel: nil, jetzt: jetzt)
    #expect(erinnerung?.text == "Deine letzte Sicherung ist älter als 30 Tage.")
    #expect(e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: jetzt - 31 * tag, sprungziel: nil, jetzt: jetzt + tag) == nil)
    #expect(e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: jetzt - 31 * tag, sprungziel: nil, jetzt: jetzt + 31 * tag) != nil)
}

@Test func ohneSicherungZaehltDerErsteStart() {
    let e = neueEinstellungen()
    _ = e.ersterStart(jetzt: jetzt)
    #expect(e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: nil, sprungziel: nil, jetzt: jetzt + 10 * tag) == nil)
    #expect(e.sicherungsErinnerung(appName: "Mein Wetter", letzteSicherung: nil, sprungziel: nil, jetzt: jetzt + 31 * tag)?.text
            == "Du hast Mein Wetter noch nie gesichert.")
}

@Test func testDienstSendetNurMitErlaubnis() async {
    let aus = TestMitteilungen(erlaubnis: .abgelehnt)
    await aus.senden(LokaleMitteilung(kennung: "a", appName: "Mein Wetter", titel: "Frost", text: ""))
    #expect(await aus.gesendet.isEmpty)
    let an = TestMitteilungen()
    await an.senden(LokaleMitteilung(kennung: "a", appName: "Mein Wetter", titel: "Frost", text: ""))
    #expect(await an.gesendet.count == 1)
}

@Test func planenErsetztDieGruppe() async {
    let dienst = TestMitteilungen()
    func eintrag(_ kennung: String) -> GeplanteMitteilung {
        GeplanteMitteilung(mitteilung: LokaleMitteilung(kennung: kennung, appName: "Mein Garten", titel: "Gießen", text: ""),
                           zeitpunkt: DateComponents(year: 2027, month: 1, day: 1, hour: 8, minute: 0))
    }
    await dienst.planen([eintrag("a"), eintrag("b")], gruppe: "arbeiten")
    await dienst.planen([eintrag("c")], gruppe: "arbeiten")
    await dienst.planen([eintrag("x")], gruppe: "anderes")
    #expect(await dienst.geplant["arbeiten"] == [eintrag("c")])
    #expect(await dienst.geplant["anderes"]?.count == 1)
}
