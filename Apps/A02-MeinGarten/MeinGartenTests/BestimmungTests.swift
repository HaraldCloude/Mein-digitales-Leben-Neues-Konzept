// Logik-Tests für die Bestimmung per Foto, Etappe MG6. Schlüssel, Arten und Antworten sind erfunden.

import Foundation
import LifeAI
import LifeConnect
import Testing
@testable import MeinGarten

private struct Dienst: Pflanzenbestimmung {
    func bestimmen(_ fotos: [Data], schluessel: String) async throws(Bestimmungsfehler) -> Bestimmung {
        #expect(schluessel == "testschluessel")
        return Bestimmung(vorschlaege: [], nochFrei: fotos.count)
    }
}

@MainActor @Test func schluesselWirdGeprueftUndEntfernt() async throws {
    var gemerkt: String?
    let zugang = Bestimmungszugang(dienst: Dienst(), lesen: { gemerkt }, schreiben: { gemerkt = $0; return true })
    #expect(!zugang.eingerichtet)
    await #expect(throws: Bestimmungsfehler.schluesselAbgelehnt) { _ = try await zugang.bestimmen([Data()]) }   // sendet nichts
    #expect(!zugang.setze("  ") && !zugang.setze("test schluessel") && gemerkt == nil)
    #expect(zugang.setze(" testschluessel\n") && gemerkt == "testschluessel" && zugang.eingerichtet)
    #expect(try await zugang.bestimmen([Data(), Data()]).nochFrei == 2)
    #expect(zugang.setze(nil) && gemerkt == nil && !zugang.eingerichtet)
}

@MainActor @Test func schluesselBleibtEingerichtetWennDerSchluesselbundNichtWill() {
    let zugang = Bestimmungszugang(dienst: Dienst(), lesen: { "testschluessel" }, schreiben: { _ in false })
    #expect(!zugang.setze(nil) && zugang.eingerichtet)
}

@Test func vorschlagFuelltDieFormulare() {
    let v = Bestimmungsvorschlag(botanisch: "Exemplum majus", namen: ["Musterkresse", "Große Musterkresse"], familie: "Brassicaceae", wahrscheinlichkeit: 0.814)
    #expect(v.pflanze(nil).name == "Musterkresse" && v.pflanze(nil).steckbrief.isEmpty && v.pflanze(nil).gueltig)
    #expect(v.pflanze(nil).notiz == "Per Foto bestimmt mit Pl@ntNet (81 %): Exemplum majus")
    let s = v.steckbrief
    #expect((s.name, s.botanisch, s.familie) == ("Musterkresse", "Exemplum majus", "Brassicaceae"))
    #expect(s.weitereNamen == ["Große Musterkresse"] && SteckbriefEntwurf(s).steckbrief == s)
    let bekannt = Steckbrief(id: "x", name: "Kresse")
    #expect(v.pflanze(bekannt).name == "Kresse" && v.pflanze(bekannt).steckbrief == "x")
    #expect(v.wunsch(bekannt).name == "Kresse" && v.wunsch(nil).name == "Musterkresse" && v.wunsch(nil).gueltig)

    let ohneNamen = Bestimmungsvorschlag(botanisch: "Exemplum minus", namen: [], familie: "", wahrscheinlichkeit: 0.004)
    #expect(ohneNamen.anzeigename == "Exemplum minus" && ohneNamen.prozentText == "unter 1 %" && ohneNamen.steckbrief.familie == nil)
}

@Test func bibliothekFindetNurDenGenauenBotanischenNamen() {
    let bibliothek = Bibliothek(eigene: [])
    #expect(bibliothek.finde(botanisch: "digitalis purpurea")?.name == "Roter Fingerhut")
    #expect(bibliothek.finde(botanisch: "Digitalis") == nil && bibliothek.finde(botanisch: "") == nil)
}

@Test func gesendetesFotoHatKeineZusatzangaben() throws {
    let bild = try #require(Beispielgarten.bild(0.3))
    let foto = try #require(Fotowerkzeug.verkleinern(bild))
    #expect(foto.daten.starts(with: [0xFF, 0xD8]))          // JPEG, wie Pl@ntNet es verlangt
    #expect(foto.daten.range(of: Data("GPS".utf8)) == nil)
}

#if os(iOS)
/// Nur auf iPhone und iPad: Auf dem Mac ginge der Test an den persönlichen Schlüsselbund.
@Test func schluesselbundMerktSichErsetztUndLoescht() {
    let fach = Schluesselfach(bereich: "test.meingarten.\(UUID().uuidString)", konto: "test")
    #expect(fach.lesen() == nil)
    #expect(fach.setzen("eins") && fach.lesen() == "eins")
    #expect(fach.setzen("zwei") && fach.lesen() == "zwei")
    #expect(fach.setzen(nil) && fach.lesen() == nil && fach.setzen(nil))
}
#endif
