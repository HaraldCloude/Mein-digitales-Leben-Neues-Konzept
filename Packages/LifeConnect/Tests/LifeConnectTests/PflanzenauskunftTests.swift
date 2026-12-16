// Tests für das Nachschlagen einer Pflanze (Wikipedia, Wikidata), Mein Garten, Etappe MG5.
// Laufen ohne Internet. Suche und Namen: echte Abrufe vom 16.12.2026, auf das Nötige gekürzt. Der Artikeltext ist erfunden.

import Foundation
import Testing
@testable import LifeConnect

private func beispiel(_ name: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beispieldaten")))
}

private func antwort(_ daten: Data, _ anfrage: URLRequest, status: Int = 200) -> (Data, URLResponse) {
    (daten, HTTPURLResponse(url: anfrage.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
}

private func angaben(_ anfrage: URLRequest) -> [String: String] {
    let teile = URLComponents(url: anfrage.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
    return Dictionary(uniqueKeysWithValues: teile.map { ($0.name, $0.value ?? "") })
}

@Test func pflanzensucheLiefertNurLebewesenMitBotanischemNamen() async throws {
    let (seiten, namen) = (try beispiel("wikipedia-suche"), try beispiel("wikidata-namen"))
    let auskunft = WikipediaPflanzenauskunft { anfrage in
        let a = angaben(anfrage)
        // Nur der Suchbegriff geht hinaus.
        if anfrage.url?.host() == "de.wikipedia.org" {
            #expect(a["gsrsearch"] == "Kapuzinerkresse")
            #expect(Set(a.keys) == ["action", "generator", "gsrsearch", "gsrlimit", "prop", "ppprop", "format", "formatversion"])
            return antwort(seiten, anfrage)
        }
        #expect(anfrage.url?.host() == "www.wikidata.org")
        return antwort(namen, anfrage)
    }
    let treffer = try await auskunft.suchen("  Kapuzinerkresse ")
    #expect(treffer.first == Pflanzentreffer(titel: "Kapuzinerkressen", botanisch: "Tropaeolum", wikidata: "Q158271"))
    #expect(treffer.contains { $0.titel == "Große Kapuzinerkresse" && $0.botanisch == "Tropaeolum majus" })
    #expect(!treffer.contains { $0.titel == "Senfölglycoside" || $0.titel == "Capucine" })
}

@Test func leereSucheFragtNichtAn() async throws {
    let auskunft = WikipediaPflanzenauskunft { anfrage in
        Issue.record("Es darf nichts gesendet werden")
        return antwort(Data(), anfrage)
    }
    #expect(try await auskunft.suchen("  ").isEmpty)
}

@Test func artikelMitFamilieUndFassung() async throws {
    let json = #"{"query":{"pages":[{"pageid":1,"title":"Musterkresse","revisions":[{"revid":42}],"extract":"Die Musterkresse gehört zur Familie der Kapuzinerkressengewächse (Tropaeolaceae)."}]}}"#
    let auskunft = WikipediaPflanzenauskunft { antwort(Data(json.utf8), $0) }
    let artikel = try await auskunft.artikel(Pflanzentreffer(titel: "Musterkresse", botanisch: "", wikidata: "Q0"))
    #expect((artikel.stand, artikel.familieDeutsch, artikel.familie) == (42, "Kapuzinerkressengewächse", "Tropaeolaceae"))
    #expect(Pflanzenartikel.adresse(titel: "Große Kresse", stand: 42)?.absoluteString
            == "https://de.wikipedia.org/w/index.php?title=Gro%C3%9Fe%20Kresse&oldid=42")
}

@Test func pflanzenauskunftMeldetFehler() async {
    let treffer = Pflanzentreffer(titel: "X", botanisch: "", wikidata: "Q0")
    await #expect(throws: WetterFehler.dienstNichtErreichbar(status: 429)) {
        _ = try await WikipediaPflanzenauskunft { antwort(Data(), $0, status: 429) }.artikel(treffer)
    }
    await #expect(throws: WetterFehler.keineVerbindung) {
        _ = try await WikipediaPflanzenauskunft { _ in throw URLError(.notConnectedToInternet) }.suchen("Rose")
    }
    await #expect(throws: WetterFehler.antwortUnlesbar) {
        _ = try await WikipediaPflanzenauskunft { antwort(Data("<html>".utf8), $0) }.artikel(treffer)
    }
}
