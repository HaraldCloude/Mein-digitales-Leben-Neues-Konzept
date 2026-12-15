// Tests für den Kern von LifeConnect (Phase P11): App-Kennung, Sprungziele, Austauschablage.

import Foundation
import Testing
@testable import LifeConnect

@Test func sechzehnAppsZweiGebaut() {
    #expect(AppKennung.alle.count == 16)
    #expect(AppKennung.alle.map(\.nummer) == (1...16).map { String(format: "A%02d", $0) })
    #expect(AppKennung.alle.filter(\.istGebaut).map(\.name) == ["Mein Leben", "Mein Garten", "Mein Wetter"])
    #expect(AppKennung.meinWetter.adresse == URL(string: "meinwetter://wetter"))
}

@Test func sprungzielHinUndZurueck() throws {
    let ziel = Sprungziel(app: .meinWetter, bereich: "Warnungen")
    #expect(ziel.adresse == URL(string: "meinwetter://warnungen"))
    let gelesen = Sprungziel.aus(try #require(ziel.adresse), fuer: .meinWetter)
    #expect(gelesen == ziel)
    #expect(Sprungziel.aus(try #require(URL(string: "meinleben://heute")), fuer: .meinWetter) == nil)
    #expect(Sprungziel(app: AppKennung.mitNummer("A03")!, bereich: "x").adresse == nil)   // nicht gebaut
}

private func neuerOrdner() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "Austauschablage-\(UUID().uuidString)", directoryHint: .isDirectory)
}

@Test func ablageSchreibenUndLesen() throws {
    let ordner = neuerOrdner()
    defer { try? FileManager.default.removeItem(at: ordner) }
    let ablage = OrdnerAblage(ordner: ordner)
    let jetzt = Date(timeIntervalSince1970: 1_797_186_600)
    let wetter = WetterKurzinfo(ort: "Musterstadt", temperatur: 4, symbol: .bewoelkt, hoechstwert: 6, tiefstwert: -1,
                                warnung: "Amtliche WARNUNG vor FROST", stand: jetzt)
    try ablage.schreiben(Meldungen(app: .meinWetter, geschriebenAm: jetzt, wetter: wetter))
    try ablage.schreiben(Meldungen(app: .meinWetter, geschriebenAm: jetzt, wetter: wetter))   // ersetzt, nicht doppelt

    let alle = ablage.lesenAlle()
    #expect(alle.count == 1)
    #expect(alle.first?.wetter == wetter)
    #expect(alle.first?.version == 1)
}

@Test func ablageUeberspringtZuNeueUndKaputteDateien() throws {
    let ordner = neuerOrdner()
    defer { try? FileManager.default.removeItem(at: ordner) }
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    try Data("kaputt".utf8).write(to: ordner.appending(path: "A02.json"))
    try Data(#"{"version":99,"appNummer":"A03","geschriebenAm":"2026-12-13T18:00:00Z","aufgaben":[],"mitteilungen":[]}"#.utf8)
        .write(to: ordner.appending(path: "A03.json"))
    #expect(OrdnerAblage(ordner: ordner).lesenAlle().isEmpty)
}

@Test func ohneAppGruppeNichtVerfuegbar() {
    let ablage = OrdnerAblage(ordner: nil)
    #expect(!ablage.istVerfuegbar)
    #expect(throws: AblageFehler.nichtVerfuegbar) {
        try ablage.schreiben(Meldungen(app: .meinWetter, geschriebenAm: Date()))
    }
    #expect(ablage.lesenAlle().isEmpty)
}

@Test func aufraeumenEntferntAltesUndErledigtes() {
    let jetzt = Date(timeIntervalSince1970: 1_797_186_600)
    let meldungen = Meldungen(
        app: .meinWetter, geschriebenAm: jetzt,
        aufgaben: [
            Tagesaufgabe(id: "offen", titel: "Gießen", faelligAm: jetzt),
            Tagesaufgabe(id: "erledigt", titel: "Gießen", faelligAm: jetzt, erledigt: true),
            Tagesaufgabe(id: "alt", titel: "Gießen", faelligAm: jetzt.addingTimeInterval(-8 * 86_400)),
        ],
        mitteilungen: [
            Mitteilung(id: "gueltig", titel: "Frost", text: "", erstelltAm: jetzt, gueltigBis: jetzt.addingTimeInterval(3600)),
            Mitteilung(id: "abgelaufen", titel: "Frost", text: "", erstelltAm: jetzt, gueltigBis: jetzt.addingTimeInterval(-1)),
        ])
    let sauber = meldungen.aufgeraeumt(jetzt: jetzt)
    #expect(sauber.aufgaben.map(\.id) == ["offen"])
    #expect(sauber.mitteilungen.map(\.id) == ["gueltig"])
}
