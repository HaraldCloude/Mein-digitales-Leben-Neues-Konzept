// Tests für LifeAI: nur Testdaten, kein Internet, kein echter Schlüsselbund.

import Foundation
import Testing
@testable import LifeAI

private let frage = KIFrage(anweisung: "Regeln", inhalt: "Daten und Frage")

private func netz(_ status: Int, _ text: String) -> OnlineKI {
    OnlineKI { anfrage in
        (Data(text.utf8), HTTPURLResponse(url: anfrage.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }
}

private func speicher() -> UserDefaults { UserDefaults(suiteName: "LifeAI-\(UUID())")! }

private struct FesteKI: KIAnbieter {
    var ergebnis: Result<KIAntwort, KIFehler>
    func frage(_ frage: KIFrage, dienst: KIDienst, schluessel: String) async throws(KIFehler) -> KIAntwort { try ergebnis.get() }
}

@Test func anfrageAnClaude() throws {
    let a = OnlineKI.anfrage(frage, dienst: .claude, schluessel: "test")
    #expect(a.url?.absoluteString == "https://api.anthropic.com/v1/messages")
    #expect(a.value(forHTTPHeaderField: "x-api-key") == "test")
    let k = try #require(JSONSerialization.jsonObject(with: a.httpBody!) as? [String: Any])
    #expect(k["model"] as? String == "claude-opus-5-5")
    #expect(k["system"] as? String == "Regeln")
    #expect(((k["messages"] as? [[String: Any]])?.first?["content"] as? String) == "Daten und Frage")
    #expect(!String(decoding: a.httpBody!, as: UTF8.self).contains("test"))
}

@Test func anfrageAnOpenAI() throws {
    let a = OnlineKI.anfrage(frage, dienst: .chatGPT, schluessel: "test")
    #expect(a.url?.absoluteString == "https://api.openai.com/v1/responses")
    #expect(a.value(forHTTPHeaderField: "Authorization") == "Bearer test")
    let k = try #require(JSONSerialization.jsonObject(with: a.httpBody!) as? [String: Any])
    #expect(k["store"] as? Bool == false)
    #expect(k["input"] as? String == "Daten und Frage")
}

@Test func antwortVonClaude() async throws {
    let json = #"{"content":[{"type":"thinking","thinking":"","signature":"x"},{"type":"text","text":" Ja. "}],"stop_reason":"end_turn","usage":{"input_tokens":100,"output_tokens":20}}"#
    let a = try await netz(200, json).frage(frage, dienst: .claude, schluessel: "t")
    #expect(a == KIAntwort(text: "Ja.", eingabeToken: 100, ausgabeToken: 20))
    let nein = #"{"content":[],"stop_reason":"refusal","usage":{"input_tokens":5,"output_tokens":1}}"#
    await #expect(throws: KIFehler.abgelehnt(eingabeToken: 5, ausgabeToken: 1)) { try await netz(200, nein).frage(frage, dienst: .claude, schluessel: "t") }
}

@Test func antwortVonOpenAI() async throws {
    let json = #"{"status":"completed","incomplete_details":null,"output":[{"type":"reasoning","summary":[]},{"type":"message","content":[{"type":"output_text","text":"Ja."}]}],"usage":{"input_tokens":81,"output_tokens":35,"output_tokens_details":{"reasoning_tokens":10}}}"#
    let a = try await netz(200, json).frage(frage, dienst: .chatGPT, schluessel: "t")
    #expect(a == KIAntwort(text: "Ja.", eingabeToken: 81, ausgabeToken: 35))
    let kurz = #"{"status":"incomplete","incomplete_details":{"reason":"max_output_tokens"},"output":[{"type":"reasoning"}],"usage":{"input_tokens":8,"output_tokens":4000}}"#
    await #expect(throws: KIFehler.ohneText(eingabeToken: 8, ausgabeToken: 4000)) { try await netz(200, kurz).frage(frage, dienst: .chatGPT, schluessel: "t") }
}

@Test func fehlerWerdenEingeordnet() async {
    for (status, fehler) in [(401, KIFehler.schluesselUngueltig), (403, .kontoGesperrt), (429, .zuVieleAnfragen), (529, .dienstFehler(status: 529)), (200, .ausgangUnklar)] {
        await #expect(throws: fehler) { try await netz(status, "{}").frage(frage, dienst: .claude, schluessel: "t") }
    }
    #expect(OnlineKI.einordnen(URLError(.notConnectedToInternet)) == .keineVerbindung)
    #expect(OnlineKI.einordnen(URLError(.timedOut)) == .ausgangUnklar)
}

@Test func kosten() {
    // 3.000 × 4 $ + 1.000 × 20 $ je Million = 3,2 Cent (Dollar), × 1,2 = 3,84 Cent
    #expect(KIDienst.claude.preis.mikroEuro(eingabeToken: 3000, ausgabeToken: 1000) == 38_400)
    #expect(KIDienst.chatGPT.preis.mikroEuro(eingabeToken: 3000, ausgabeToken: 1000) == 19_200)
}

@MainActor @Test func warnungenUndSperre() throws {
    let datei = FileManager.default.temporaryDirectory.appending(path: "LifeAI-\(UUID())/stand.json")
    defer { try? FileManager.default.removeItem(at: datei.deletingLastPathComponent()) }
    let v = KIVerbrauch(limitEuro: 10, datei: datei, abgleich: TestAbgleich())
    func buche(_ euro: Double) -> Int? {
        let betrag = Int(euro * 1_000_000)
        return v.vormerken(betrag, dienst: .claude).flatMap { v.abrechnen($0, kosten: betrag) }
    }
    #expect(buche(4.99) == nil)
    #expect(buche(0.01) == 50)
    #expect(buche(1) == nil)      // 60 %: schon gewarnt
    #expect(buche(3.2) == 90)     // 92 %: 80 übersprungen, nur die höchste Schwelle
    #expect(v.prozent == 92)
    #expect(v.vormerken(800_001, dienst: .chatGPT) == nil)
    #expect(v.vormerken(800_000, dienst: .chatGPT) != nil)
    #expect(v.rest == 0)
    // Übersteht einen Neustart.
    #expect(KIVerbrauch(limitEuro: 10, datei: datei, abgleich: TestAbgleich()).rest == 0)
}

@MainActor @Test func achtzigProzent() throws {
    let v = KIVerbrauch(limitEuro: 10, datei: nil, abgleich: TestAbgleich())
    for (betrag, schwelle) in [(5_000_000, 50), (3_000_000, 80), (1_000_000, 90)] {
        let posten = try #require(v.vormerken(betrag, dienst: .claude))
        #expect(v.abrechnen(posten, kosten: betrag) == schwelle)
    }
}

@MainActor @Test func neuerMonatBeginntBeiNull() throws {
    var kalender = Calendar(identifier: .gregorian)
    kalender.timeZone = TimeZone(identifier: "Europe/Berlin")!
    var jetzt = kalender.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23))!
    let v = KIVerbrauch(limitEuro: 10, datei: nil, abgleich: TestAbgleich(), jetzt: { jetzt }, kalender: kalender)
    let posten = try #require(v.vormerken(6_000_000, dienst: .claude))
    jetzt = jetzt.addingTimeInterval(2 * 3600)
    #expect(v.aktuell.summe == 0)
    #expect(v.abrechnen(posten, kosten: 5_500_000) == 50)   // gehört noch zum Dezember
    #expect(v.aktuell.summe == 0)
    #expect(v.fruehere.first?.kennung == "2026-12")
    #expect(v.fruehere.first?.monat.summe == 5_500_000)
}

@MainActor @Test func assistentRechnetAb() async throws {
    func assistent(_ ergebnis: Result<KIAntwort, KIFehler>, schluessel: [KIDienst: String] = [.claude: "t"]) -> KIAssistent {
        let s = speicher()
        return KIAssistent(anbieter: FesteKI(ergebnis: ergebnis), schluessel: TestSchluessel(schluessel),
                           verbrauch: KIVerbrauch(limitEuro: 10, datei: nil, abgleich: TestAbgleich()), speicher: s)
    }
    let gut = assistent(.success(KIAntwort(text: "Ja", eingabeToken: 3000, ausgabeToken: 1000)))
    #expect(try await gut.fragen(frage, an: .claude).kosten == 38_400)
    #expect(gut.verbrauch.aktuell.summe == 38_400)
    #expect(gut.verbrauch.aktuell.fragen["claude"] == 1)
    await #expect(throws: KIFehler.keinSchluessel) { try await gut.fragen(frage, an: .chatGPT) }

    let offline = assistent(.failure(.keineVerbindung))
    await #expect(throws: KIFehler.keineVerbindung) { try await offline.fragen(frage, an: .claude) }
    #expect(offline.verbrauch.aktuell.summe == 0)
    #expect(offline.verbrauch.aktuell.fragen["claude"] == 0)

    let unklar = assistent(.failure(.ausgangUnklar))
    await #expect(throws: KIFehler.ausgangUnklar) { try await unklar.fragen(frage, an: .claude) }
    #expect(unklar.verbrauch.aktuell.summe == frage.hoechstkosten(.claude))
}

@MainActor @Test func schluesselPruefen() {
    let s = speicher()
    let a = KIAssistent(anbieter: FesteKI(ergebnis: .failure(.limitErreicht)), schluessel: TestSchluessel(),
                        verbrauch: KIVerbrauch(limitEuro: 10, datei: nil, abgleich: TestAbgleich()), speicher: s)
    #expect(!a.setzeSchluessel("  ", fuer: .claude))
    #expect(!a.setzeSchluessel("zwei wörter", fuer: .claude))
    #expect(a.setzeSchluessel(" abc\n", fuer: .chatGPT))
    #expect(a.eingerichtet == [.chatGPT])
    #expect(a.setzeSchluessel(nil, fuer: .chatGPT))
    #expect(a.eingerichtet.isEmpty)
}

@MainActor @Test func alleGeraeteZaehlenGemeinsam() throws {
    let iCloud = TestAbgleich()
    let iPhone = KIVerbrauch(limitEuro: 10, datei: nil, abgleich: iCloud)
    let iPad = KIVerbrauch(limitEuro: 10, datei: nil, abgleich: iCloud)
    func buche(_ v: KIVerbrauch, _ betrag: Int, _ dienst: KIDienst) throws -> Int? {
        v.abrechnen(try #require(v.vormerken(betrag, dienst: dienst)), kosten: betrag)
    }
    #expect(try buche(iPhone, 3_000_000, .claude) == nil)
    #expect(iPad.aktuell.summe == 3_000_000)
    #expect(try buche(iPad, 2_000_000, .chatGPT) == 50)      // zusammen 5 Euro
    #expect(iPhone.aktuell == iPad.aktuell)
    #expect(iPhone.geraete == 2)
    #expect(iPhone.diesesGeraet.summe == 3_000_000)
    #expect(try buche(iPhone, 1_000_000, .claude) == nil)    // 50 % wurde schon auf dem iPad gemeldet
    #expect(iPad.vormerken(4_000_001, dienst: .claude) == nil)   // Limit gilt für alle zusammen
    #expect(iPad.rest == 4_000_000)

    // Ein neues Gerät sieht sofort den Gesamtstand.
    #expect(KIVerbrauch(limitEuro: 10, datei: nil, abgleich: iCloud).aktuell.summe == 6_000_000)
}

@MainActor @Test func ohneICloudZaehltNurDiesesGeraet() throws {
    let datei = FileManager.default.temporaryDirectory.appending(path: "LifeAI-\(UUID())/stand.json")
    defer { try? FileManager.default.removeItem(at: datei.deletingLastPathComponent()) }
    let v = KIVerbrauch(limitEuro: 10, datei: datei, abgleich: TestAbgleich(erreichbar: false))
    _ = v.vormerken(1_000_000, dienst: .claude)
    #expect(!v.abgleichMoeglich)
    #expect(v.aktuell.summe == 1_000_000)

    // Später mit iCloud: Der eigene Stand wird nachgetragen, einmal und nicht doppelt.
    let iCloud = TestAbgleich()
    let spaeter = KIVerbrauch(limitEuro: 10, datei: datei, abgleich: iCloud)
    #expect(spaeter.abgleichMoeglich)
    #expect(spaeter.aktuell.summe == 1_000_000)
    #expect(iCloud.eintraege.count == 1)
    #expect(KIVerbrauch(limitEuro: 10, datei: nil, abgleich: iCloud).aktuell.summe == 1_000_000)
}

@MainActor @Test func abgleichEnthaeltNurBetraegeUndAnzahl() async throws {
    let iCloud = TestAbgleich()
    let a = KIAssistent(anbieter: FesteKI(ergebnis: .success(KIAntwort(text: "Antworttext", eingabeToken: 3000, ausgabeToken: 1000))),
                        schluessel: TestSchluessel([.claude: "geheim"]),
                        verbrauch: KIVerbrauch(limitEuro: 10, datei: nil, abgleich: iCloud), speicher: speicher())
    _ = try await a.fragen(frage, an: .claude)
    let daten = try #require(iCloud.eintraege.values.first)
    let monate = try #require(JSONSerialization.jsonObject(with: daten) as? [String: [String: Any]])
    #expect(Set(try #require(monate.values.first).keys) == ["kosten", "fragen", "gewarnt"])
    for geheim in ["Antworttext", "geheim", "Daten und Frage"] { #expect(!String(decoding: daten, as: UTF8.self).contains(geheim)) }
}
