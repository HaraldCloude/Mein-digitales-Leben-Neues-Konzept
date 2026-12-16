// Tests für die Bestimmung per Foto (Pl@ntNet), Mein Garten, Etappe MG6. Laufen ohne Internet, mit erfundenen Antworten
// im Aufbau der Anleitung https://my.plantnet.org/doc/api/identify.

import Foundation
import Testing
@testable import LifeConnect

private func antwort(_ text: String, _ anfrage: URLRequest, status: Int = 200) -> (Data, URLResponse) {
    (Data(text.utf8), HTTPURLResponse(url: anfrage.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
}

private let beispiel = #"""
{"query":{"project":"all","images":["a"],"organs":["auto"]},"language":"de","bestMatch":"Exemplum majus L.","results":[
{"score":0.12,"species":{"scientificNameWithoutAuthor":"Exemplum minus","scientificNameAuthorship":"L.","genus":{"scientificNameWithoutAuthor":"Exemplum"},"family":{"scientificNameWithoutAuthor":"Brassicaceae"},"commonNames":[]},"gbif":{"id":"1"}},
{"score":0.81,"species":{"scientificNameWithoutAuthor":"Exemplum majus","family":{"scientificNameWithoutAuthor":"Brassicaceae"},"commonNames":["Musterkresse","Große Musterkresse"]}}],
"version":"2025-01-17 (7.3)","remainingIdentificationRequests":498}
"""#

@Test func bestimmungSendetNurFotosUndSchluessel() async throws {
    let fotos = (1...7).map { Data("Bild\($0)".utf8) }
    let ergebnis = try await PlantNetBestimmung { anfrage in
        let teile = URLComponents(url: anfrage.url!, resolvingAgainstBaseURL: false)!
        #expect(anfrage.httpMethod == "POST")
        #expect(teile.host == "my-api.plantnet.org" && teile.path == "/v2/identify/all")
        #expect(Dictionary(uniqueKeysWithValues: teile.queryItems!.map { ($0.name, $0.value!) }) == ["lang": "de", "nb-results": "5", "api-key": "a+b"])
        #expect(anfrage.url!.absoluteString.contains("a%2Bb"))
        let inhalt = String(decoding: anfrage.httpBody!, as: UTF8.self)
        // Höchstens fünf Fotos, zu jedem eine Angabe „organs“.
        #expect(inhalt.components(separatedBy: "name=\"images\"").count == 6)
        #expect(inhalt.components(separatedBy: "name=\"organs\"\r\n\r\nauto\r\n").count == 6)
        #expect(inhalt.contains("filename=\"foto5.jpg\"\r\nContent-Type: image/jpeg\r\n\r\nBild5\r\n") && !inhalt.contains("Bild6"))
        let grenze = anfrage.value(forHTTPHeaderField: "Content-Type")!.components(separatedBy: "boundary=")[1]
        #expect(inhalt.hasSuffix("--\(grenze)--\r\n"))
        return antwort(beispiel, anfrage)
    }.bestimmen(fotos, schluessel: "a+b")
    #expect(ergebnis.nochFrei == 498)
    #expect(ergebnis.vorschlaege.map(\.botanisch) == ["Exemplum majus", "Exemplum minus"])
    #expect(ergebnis.vorschlaege[0].namen.first == "Musterkresse" && ergebnis.vorschlaege[0].familie == "Brassicaceae")
}

@Test func bestimmungOhneFotoOderSchluesselSendetNichts() async {
    let dienst = PlantNetBestimmung { anfrage in
        Issue.record("Es darf nichts gesendet werden")
        return antwort("", anfrage)
    }
    await #expect(throws: Bestimmungsfehler.dienstGestoert) { _ = try await dienst.bestimmen([], schluessel: "x") }
    await #expect(throws: Bestimmungsfehler.dienstGestoert) { _ = try await dienst.bestimmen([Data([1])], schluessel: "") }
}

@Test(arguments: [(401, Bestimmungsfehler.schluesselAbgelehnt), (403, .schluesselAbgelehnt), (404, .keinePflanze),
                  (429, .tageslimitErreicht), (500, .dienstGestoert)])
func bestimmungOrdnetFehlerEin(status: Int, fehler: Bestimmungsfehler) async {
    await #expect(throws: fehler) {
        _ = try await PlantNetBestimmung { antwort("{}", $0, status: status) }.bestimmen([Data([1])], schluessel: "x")
    }
}

@Test func bestimmungOhneInternetOderMitLeererAntwort() async {
    await #expect(throws: Bestimmungsfehler.keineVerbindung) {
        _ = try await PlantNetBestimmung { _ in throw URLError(.notConnectedToInternet) }.bestimmen([Data([1])], schluessel: "x")
    }
    await #expect(throws: Bestimmungsfehler.keinePflanze) {
        _ = try await PlantNetBestimmung { antwort(#"{"results":[]}"#, $0) }.bestimmen([Data([1])], schluessel: "x")
    }
    await #expect(throws: Bestimmungsfehler.dienstGestoert) {
        _ = try await PlantNetBestimmung { antwort("<html>", $0) }.bestimmen([Data([1])], schluessel: "x")
    }
}

@Test func bestimmungKommtOhneNamenUndFamilieAus() throws {
    let json = #"{"results":[{"score":0.5,"species":{"scientificNameWithoutAuthor":"Exemplum majus","commonNames":null,"family":"Brassicaceae"}}]}"#
    let ergebnis = try PlantNetBestimmung.lesen(Data(json.utf8))
    #expect(ergebnis.vorschlaege == [Bestimmungsvorschlag(botanisch: "Exemplum majus", namen: [], familie: "", wahrscheinlichkeit: 0.5)])
    #expect(ergebnis.nochFrei == nil)
}
