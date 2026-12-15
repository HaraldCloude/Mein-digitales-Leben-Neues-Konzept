// Tests für die Schulferien (OpenHolidays API), Mein Leben, Etappe ML3.
// Laufen ohne Internet. Beispieldaten: echte Abrufe vom 15.12.2026.

import Foundation
import Testing
@testable import LifeConnect

private func beispiel(_ name: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Beispieldaten")))
}

/// Vergleichswerte: amtliche Übersicht der Kultusministerkonferenz für 2026/27 und 2027/28 (Stand 09.10.2025).
@Test func ferienInThueringenWieAmtlich() throws {
    let ferien = try OpenHolidaysAnbieter.lesen(try beispiel("openholidays-th"), land: .thueringen)
    let spannen = ferien.filter { $0.erster >= "2026-10-01" && $0.erster < "2028-09-01" }.map { "\($0.erster) \($0.letzter)" }
    #expect(spannen == [
        "2026-10-12 2026-10-24", "2026-12-23 2027-01-02", "2027-02-01 2027-02-06", "2027-03-22 2027-04-03",
        "2027-05-07 2027-05-07", "2027-07-10 2027-08-20", "2027-10-09 2027-10-23", "2027-12-23 2027-12-31",
        "2028-02-07 2028-02-12", "2028-04-03 2028-04-15", "2028-05-26 2028-05-26", "2028-07-22 2028-09-01",
    ])
}

@Test func keineDoppeltenFerien() throws {
    let mv = try OpenHolidaysAnbieter.lesen(try beispiel("openholidays-mv"), land: .mecklenburgVorpommern)
    #expect(mv.filter { $0.name == "Sommerferien" && $0.erster.hasPrefix("2027") }.map(\.erster) == ["2027-07-05"])
    let sh = try OpenHolidaysAnbieter.lesen(try beispiel("openholidays-sh"), land: .schleswigHolstein)
    #expect(sh.filter { $0.name == "Sommerferien" && $0.erster.hasPrefix("2027") }.map(\.letzter) == ["2027-08-14"])
}

@Test func ferienabrufSendetNurLandUndZeitraum() async throws {
    let daten = try beispiel("openholidays-th")
    let anbieter = OpenHolidaysAnbieter(abruf: { anfrage in
        #expect(anfrage.url?.absoluteString == "https://openholidaysapi.org/SchoolHolidays?countryIsoCode=DE&subdivisionCode=DE-TH&languageIsoCode=DE&validFrom=2026-01-01&validTo=2028-12-31")
        #expect(anfrage.httpBody == nil)
        return (daten, HTTPURLResponse(url: anfrage.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    })
    #expect(try await !anbieter.ferien(.thueringen, abJahr: 2026).isEmpty)
    let gestoert = OpenHolidaysAnbieter(abruf: { _ in throw URLError(.notConnectedToInternet) })
    await #expect(throws: WetterFehler.keineVerbindung) { try await gestoert.ferien(.bayern, abJahr: 2026) }
}
