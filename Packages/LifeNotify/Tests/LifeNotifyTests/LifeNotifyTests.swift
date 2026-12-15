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

// MARK: - Ruhezeit, verdeckter Inhalt, Abstand der Sicherung (Etappe GD1)

private func uhr(_ stunde: Int, _ minute: Int = 0) -> DateComponents { DateComponents(hour: stunde, minute: minute) }
private let warnung = LokaleMitteilung(kennung: "w", appName: "Mein Wetter", titel: "Sturm – Musterstadt", text: "Orkanböen",
                                       sprungziel: URL(string: "meinwetter://warnungen"), wichtig: true)
private let hinweis = LokaleMitteilung(kennung: "h", appName: "Mein Garten", titel: "Gießen", text: "Hochbeet")

@Test func ruhezeitUeberMitternacht() {
    let z = Zustellung()
    #expect(!z.istRuhe(minuten: 21 * 60 + 59))
    #expect(z.istRuhe(minuten: 22 * 60))
    #expect(z.istRuhe(minuten: 0))
    #expect(z.istRuhe(minuten: 6 * 60 + 59))
    #expect(!z.istRuhe(minuten: 7 * 60))
}

@Test func ruhezeitAmTagAusUndGleicheZeiten() {
    var z = Zustellung()
    (z.ruheVon, z.ruheBis) = (13 * 60, 15 * 60)
    #expect(z.istRuhe(minuten: 14 * 60))
    #expect(!z.istRuhe(minuten: 23 * 60))
    z.ruheBis = z.ruheVon
    #expect(!z.istRuhe(minuten: 13 * 60))
    z = Zustellung()
    z.ruhezeitAn = false
    #expect(!z.istRuhe(minuten: 0))
}

@Test func inDerRuhezeitLeiseAberNichtsGehtVerloren() {
    let z = Zustellung()
    let nachts = z.anwenden(auf: hinweis, zeit: uhr(23))
    #expect(nachts.leise)
    #expect(nachts.titel == hinweis.titel && nachts.text == hinweis.text)
    #expect(!z.anwenden(auf: hinweis, zeit: uhr(8)).leise)
}

@Test func wichtigesNurNachFreigabeMitTon() {
    var z = Zustellung()
    #expect(z.anwenden(auf: warnung, zeit: uhr(2)).leise)
    z.wichtigesImmer = true
    #expect(!z.anwenden(auf: warnung, zeit: uhr(2)).leise)
    #expect(z.anwenden(auf: hinweis, zeit: uhr(2)).leise)
}

@Test func verborgenerInhaltVerraetNichts() {
    var z = Zustellung()
    z.inhaltVerbergen = true
    let neu = z.anwenden(auf: warnung, zeit: uhr(12))
    #expect(neu.titel == "Neue Mitteilung")
    #expect(!neu.text.contains("Orkan"))
    #expect(neu.sprungziel == warnung.sprungziel && neu.kennung == warnung.kennung)
}

@Test func zustellungWirdGespeichert() {
    let e = neueEinstellungen()
    #expect(e.zustellung == Zustellung())
    var z = e.zustellung
    z.ruheVon = 20 * 60
    z.inhaltVerbergen = true
    e.zustellung = z
    #expect(e.zustellung == z)
}

@Test func sicherungsErinnerungNachSiebenTagen() {
    let e = neueEinstellungen()
    #expect(e.sicherungsTage == 30)
    e.sicherungsTage = 7
    #expect(e.sicherungsErinnerung(appName: "Mein Garten", letzteSicherung: jetzt - 6 * tag, sprungziel: nil, jetzt: jetzt) == nil)
    #expect(e.sicherungsErinnerung(appName: "Mein Garten", letzteSicherung: jetzt - 8 * tag, sprungziel: nil, jetzt: jetzt)?.text
            == "Deine letzte Sicherung ist älter als 7 Tage.")
}
