// Logik-Tests für Mein Leben (Swift Testing), Phase P9.

import Foundation
import LifeConnect
import Testing
@testable import MeinLeben

@Test func katalogHatSechzehnAppsInReihenfolge() {
    let nummern = AppKatalog.alle.map(\.nummer)
    #expect(nummern == (1...16).map { String(format: "A%02d", $0) })
    #expect(Set(AppKatalog.alle.map(\.name)).count == 16)
}

@Test func gebautSindMeinLebenMeinGartenUndMeinWetter() {
    #expect(AppKatalog.alle.filter(\.istGebaut).map(\.nummer) == ["A01", "A02", "A10"])
}

@Test func heuteZeigtNurAndereVerfuegbareApps() {
    #expect(AppKatalog.verfuegbareFuerHeute.map(\.name) == ["Mein Garten", "Mein Wetter"])
}

@Test func adresseVonMeinWetter() throws {
    let wetter = try #require(AppKatalog.alle.first { $0.nummer == "A10" })
    #expect(wetter.adresse?.absoluteString == "meinwetter://wetter")
}

@Test func sprungziele() throws {
    #expect(Bereich.aus(try #require(URL(string: "meinleben://apps"))) == .apps)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://planen"))) == .planen)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://Einstellungen"))) == .einstellungen)
    #expect(Bereich.aus(try #require(URL(string: "meinleben://irgendwas"))) == .heute)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://apps"))) == .heute)
}

// MARK: - Datum und Uhr

@Test func zeigerDerAnalogenUhr() {
    #expect(AnalogUhr.winkel(stunde: 15, minute: 0) == (90, 0))
    #expect(AnalogUhr.winkel(stunde: 0, minute: 30) == (15, 180))
    #expect(AnalogUhr.winkel(stunde: 23, minute: 59).stunde < 360)
}

// MARK: - Tägliche Aufgaben

@Test func aufgabenNurFaelligeAllerApps() {
    let jetzt = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
    func aufgabe(_ titel: String, tage: Double, erledigt: Bool = false) -> Tagesaufgabe {
        Tagesaufgabe(id: titel, titel: titel, faelligAm: jetzt.addingTimeInterval(tage * 86_400), erledigt: erledigt)
    }
    var unbekannt = Meldungen(app: .meinWetter, geschriebenAm: jetzt, aufgaben: [aufgabe("fremd", tage: 0)])
    unbekannt.appNummer = "A99"
    let auswahl = FaelligeAufgabe.auswahl([
        Meldungen(app: .meinWetter, geschriebenAm: jetzt),
        Meldungen(app: .meinGarten, geschriebenAm: jetzt, aufgaben: [
            aufgabe("heute", tage: 0), aufgabe("alt", tage: -20), aufgabe("morgen", tage: 1), aufgabe("fertig", tage: 0, erledigt: true)]),
        unbekannt,
    ], jetzt: jetzt)
    #expect(auswahl.map(\.aufgabe.titel) == ["alt", "heute"])
    #expect(auswahl[0].untertitel(jetzt: jetzt).hasPrefix("Mein Garten · überfällig seit "))
    #expect(auswahl[1].untertitel(jetzt: jetzt) == "Mein Garten")
}

// MARK: - Karten und Profile (Etappe ML1)

@Test func kartenJeProfilUndSpeicherform() {
    for profil in HeuteProfil.allCases {
        let auswahl = KartenAuswahl(profil: profil)
        #expect(auswahl.sichtbar == profil.karten)
        #expect(Set(auswahl.reihenfolge) == Set(HeuteKarte.allCases))
        #expect(KartenAuswahl(text: auswahl.text) == auswahl)
    }
    // Unbekanntes und Doppeltes fällt weg, fehlende (neue) Karten kommen ausgeblendet ans Ende.
    let gelesen = KartenAuswahl(text: "apps,gibtsnicht,-wetter,apps")
    #expect(gelesen.sichtbar == [.apps])
    #expect(gelesen.reihenfolge.prefix(2) == [.apps, .wetter])
    #expect(gelesen.reihenfolge.count == HeuteKarte.allCases.count)
}

@MainActor
@Test func profileBehaltenIhreKarten() throws {
    let name = "ProfilTest-\(UUID().uuidString)"
    let speicher = try #require(UserDefaults(suiteName: name))
    defer { speicher.removePersistentDomain(forName: name) }
    let einstellungen = HeuteEinstellungen(speicher: speicher)
    #expect(einstellungen.profil == .alltag)
    einstellungen.auswahl.setze(.wetter, sichtbar: false)
    einstellungen.auswahl.verschiebe(von: IndexSet(integer: 3), nach: 0)      // Nachrichten nach oben
    einstellungen.profil = .garten
    #expect(einstellungen.auswahl.sichtbar == HeuteProfil.garten.karten)

    let neu = HeuteEinstellungen(speicher: speicher)                          // wie nach einem Neustart
    #expect(neu.profil == .garten)
    neu.profil = .alltag
    #expect(neu.auswahl.sichtbar == [.nachrichten, .termine, .aufgaben, .apps])
    neu.profilZuruecksetzen()
    #expect(neu.auswahl.sichtbar == HeuteProfil.alltag.karten)
    neu.profil = .abend
    neu.allesZuruecksetzen()
    #expect(HeuteEinstellungen(speicher: speicher).profil == .alltag)
}

@Test func nachrichtenNurGueltigeNeuesteZuerst() {
    let jetzt = Date()
    func mitteilung(_ titel: String, vor stunden: Double, bis: Double?) -> Mitteilung {
        Mitteilung(id: titel, titel: titel, text: "", erstelltAm: jetzt.addingTimeInterval(-stunden * 3600),
                   gueltigBis: bis.map { jetzt.addingTimeInterval($0 * 3600) })
    }
    var unbekannt = Meldungen(app: .meinGarten, geschriebenAm: jetzt, mitteilungen: [mitteilung("fremd", vor: 0, bis: nil)])
    unbekannt.appNummer = "A99"
    let auswahl = AppNachricht.auswahl([
        Meldungen(app: .meinWetter, geschriebenAm: jetzt, mitteilungen: [
            mitteilung("alt", vor: 5, bis: 2), mitteilung("vorbei", vor: 5, bis: -1), mitteilung("neu", vor: 1, bis: nil)]),
        unbekannt,
    ], jetzt: jetzt)
    #expect(auswahl.map(\.mitteilung.titel) == ["neu", "alt"])
    #expect(auswahl[0].untertitel(jetzt: jetzt).hasPrefix("Mein Wetter · "))
}
