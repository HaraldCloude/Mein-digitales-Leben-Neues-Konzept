// Mein Leben – eigene Termine (Etappe ML3, Modulkonzept M01.04, D114).
// Termine aus dem Apple Kalender stehen hier nicht: Sie werden nur gelesen und nie kopiert (D012).

import Foundation
import LifeTime
import SwiftData

@Model
final class Kalendertermin {
    var kennung: UUID = UUID()
    var titel: String = ""
    var ort: String = ""
    var notiz: String = ""
    /// Aufgabenkategorie als Text.
    var kategorie: String = Aufgabenkategorie.persoenliches.rawValue
    var ganztaegig: Bool = false
    /// Ganztägig: erster und letzter Tag, gespeichert als 12 Uhr. Bei Serien der erste Termin.
    var beginn: Date = Date.now
    var ende: Date = Date.now
    /// LifeTime.Wiederholung als Text, z. B. „wochen:1“.
    var wiederholung: String = Wiederholung.einmalig.rawValue
    /// Letzter Tag der Serie; `nil` = ohne Ende.
    var serienende: Date?
    /// Tage (12 Uhr), an denen ein Termin der Serie ausfällt.
    var ausnahmen: [Date] = []
    var angelegtAm: Date = Date.now

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var art: Aufgabenkategorie { Aufgabenkategorie(rawValue: kategorie) ?? .sonstiges }
    var rhythmus: Wiederholung { Wiederholung(rawValue: wiederholung) ?? .einmalig }

    /// Ende eines Vorkommens, das bei `anfang` beginnt: gleiche Dauer in Tagen, Stunden und Minuten der Uhr.
    func ende(fuer anfang: Date, kalender: Calendar) -> Date {
        kalender.date(byAdding: kalender.dateComponents([.day, .hour, .minute], from: beginn, to: ende), to: anfang) ?? anfang
    }

    /// Anfänge aller Vorkommen, die den Zeitraum berühren, ohne die Ausnahmen.
    func vorkommen(von: Date, bis: Date, zeit: Zeitangaben) -> [Date] {
        // So viele Tage früher suchen, wie ein Termin dauert, damit mehrtägige nicht fehlen.
        let tage = (zeit.kalender.dateComponents([.day], from: beginn, to: ende).day ?? 0) + 1
        let frueher = zeit.kalender.date(byAdding: .day, value: -tage, to: von) ?? von
        let frei = Set(ausnahmen.map(zeit.tagesmitte))
        return zeit.vorkommen(rhythmus, beginn: beginn, letzterTag: serienende, von: frueher, bis: bis)
            .filter { !frei.contains(zeit.tagesmitte($0)) }
    }
}

/// Worauf sich eine Änderung an einer Serie bezieht.
enum Serienumfang: String, CaseIterable, Identifiable, Sendable {
    case nurDieser, abHier, alle

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .nurDieser: "Nur diesen Termin"
        case .abHier: "Diesen und alle folgenden"
        case .alle: "Die ganze Serie"
        }
    }
}

/// Eingabe eines Termins.
struct TerminEntwurf: Equatable {
    var titel = ""
    var ort = ""
    var notiz = ""
    var kategorie = Aufgabenkategorie.persoenliches
    var ganztaegig = false
    var beginn: Date
    var ende: Date
    var takt = Rhythmuswahl()
    var mitSerienende = false
    var serienende: Date

    /// Neuer Termin: am gewählten Tag zur nächsten vollen Stunde, eine Stunde lang.
    init(tag: Date, jetzt: Date = Date(), kalender: Calendar = .current) {
        let stunde = min(kalender.component(.hour, from: jetzt) + 1, 23)
        beginn = kalender.date(bySettingHour: stunde, minute: 0, second: 0, of: tag) ?? tag
        ende = beginn.addingTimeInterval(3600)
        serienende = kalender.date(byAdding: .month, value: 3, to: beginn) ?? beginn
    }

    /// - Parameter vorkommen: Anfang des angetippten Termins einer Serie; `nil` = erster Termin.
    init(_ termin: Kalendertermin, vorkommen: Date? = nil, kalender: Calendar = .current) {
        titel = termin.titel
        ort = termin.ort
        notiz = termin.notiz
        kategorie = termin.art
        ganztaegig = termin.ganztaegig
        beginn = vorkommen ?? termin.beginn
        ende = termin.ende(fuer: beginn, kalender: kalender)
        takt.wiederholung = termin.rhythmus
        mitSerienende = termin.serienende != nil
        serienende = termin.serienende ?? kalender.date(byAdding: .month, value: 3, to: beginn) ?? beginn
    }

    private var endgueltigerTitel: String { titel.trimmingCharacters(in: .whitespacesAndNewlines) }

    func gueltig(_ kalender: Calendar = .current) -> Bool {
        let tage = { kalender.startOfDay(for: $0) }
        return !endgueltigerTitel.isEmpty && takt.gueltig
            && (ganztaegig ? tage(ende) >= tage(beginn) : ende >= beginn)
            && (takt.rhythmus == .einmalig || !mitSerienende || tage(serienende) >= tage(beginn))
    }

    func uebertragen(auf termin: Kalendertermin, zeit: Zeitangaben) {
        termin.titel = endgueltigerTitel
        termin.ort = ort.trimmingCharacters(in: .whitespacesAndNewlines)
        termin.notiz = notiz
        termin.kategorie = kategorie.rawValue
        termin.ganztaegig = ganztaegig
        termin.beginn = ganztaegig ? zeit.tagesmitte(beginn) : beginn
        termin.ende = ganztaegig ? zeit.tagesmitte(ende) : ende
        termin.wiederholung = takt.wiederholung.rawValue
        termin.serienende = takt.rhythmus != .einmalig && mitSerienende ? zeit.tagesmitte(serienende) : nil
        // Feste Wochentage: Der erste Termin liegt auf dem ersten gewählten Tag.
        if case .wochentage = takt.wiederholung {
            let erster = zeit.ersterTermin(takt.wiederholung, ab: termin.beginn)
            let tage = zeit.kalender.dateComponents([.day], from: zeit.tagesmitte(termin.beginn), to: erster).day ?? 0
            termin.beginn = zeit.kalender.date(byAdding: .day, value: tage, to: termin.beginn) ?? termin.beginn
            termin.ende = zeit.kalender.date(byAdding: .day, value: tage, to: termin.ende) ?? termin.ende
        }
    }
}
