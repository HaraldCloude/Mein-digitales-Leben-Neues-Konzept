// Feiertage und Serien im Kalender (Mein Leben, Etappe ML3).

import Foundation
import Testing
@testable import LifeTime

private let zeit: Zeitangaben = {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return Zeitangaben(kalender: k)
}()

private func am(_ text: String) -> Date {
    let t = text.split(whereSeparator: { "- :".contains($0) }).compactMap { Int($0) }
    return zeit.kalender.date(from: DateComponents(year: t[0], month: t[1], day: t[2], hour: t.count > 3 ? t[3] : 0, minute: t.count > 4 ? t[4] : 0))!
}

private func text(_ datum: Date) -> String {
    let t = zeit.kalender.dateComponents([.year, .month, .day, .hour, .minute], from: datum)
    return String(format: "%04d-%02d-%02d %02d:%02d", t.year!, t.month!, t.day!, t.hour!, t.minute!)
}

/// Vergleichswerte: OpenHolidays, PublicHolidays für DE-TH, abgerufen am 15.12.2026.
@Test func feiertageInThueringen2027() {
    let liste = zeit.feiertage(jahr: 2027).map { "\(text($0.datum).prefix(10)) \($0.name)" }
    #expect(liste == [
        "2027-01-01 Neujahr", "2027-03-26 Karfreitag", "2027-03-29 Ostermontag", "2027-05-01 Tag der Arbeit",
        "2027-05-06 Christi Himmelfahrt", "2027-05-17 Pfingstmontag", "2027-09-20 Weltkindertag",
        "2027-10-03 Tag der Deutschen Einheit", "2027-10-31 Reformationstag", "2027-12-25 1. Weihnachtsfeiertag",
        "2027-12-26 2. Weihnachtsfeiertag",
    ])
}

@Test(arguments: [(2024, 3, 31), (2025, 4, 20), (2026, 4, 5), (2027, 3, 28), (2028, 4, 16), (2038, 4, 25), (2049, 4, 18)])
func ostersonntage(jahr: Int, monat: Int, tag: Int) {
    let ostern = Zeitangaben.ostersonntag(jahr: jahr)
    #expect(ostern.monat == monat && ostern.tag == tag)
}

@Test func serienBehaltenDieUhrzeit() {
    func serie(_ w: Wiederholung, _ beginn: String, ende: String? = nil, _ von: String, _ bis: String) -> [String] {
        zeit.vorkommen(w, beginn: am(beginn), letzterTag: ende.map(am), von: am(von), bis: am(bis)).map(text)
    }
    // Über die Zeitumstellung am 28.03.2027
    #expect(serie(.wochen(1), "2027-03-23 09:30", "2027-03-01", "2027-04-07") == ["2027-03-23 09:30", "2027-03-30 09:30", "2027-04-06 09:30"])
    #expect(serie(.monate(1), "2027-01-31 18:00", "2027-02-01", "2027-05-01") == ["2027-02-28 18:00", "2027-03-31 18:00", "2027-04-30 18:00"])
    #expect(serie(.jaehrlich, "2028-02-29 08:00", "2030-01-01", "2033-01-01") == ["2030-02-28 08:00", "2031-02-28 08:00", "2032-02-29 08:00"])
    #expect(serie(.wochentage([2, 5]), "2026-12-14 07:00", "2026-12-14", "2026-12-22") == ["2026-12-14 07:00", "2026-12-17 07:00", "2026-12-21 07:00"])
    // Das Ende zählt mit, vor dem Beginn gibt es nichts.
    #expect(serie(.tage(2), "2026-12-10 10:00", ende: "2026-12-14", "2026-12-01", "2027-01-01") == ["2026-12-10 10:00", "2026-12-12 10:00", "2026-12-14 10:00"])
    #expect(serie(.einmalig, "2026-12-10 10:00", "2026-12-11", "2027-01-01").isEmpty)
    #expect(serie(.tage(1), "2000-01-01 10:00", "2026-12-15", "2026-12-17").count == 2)
}
