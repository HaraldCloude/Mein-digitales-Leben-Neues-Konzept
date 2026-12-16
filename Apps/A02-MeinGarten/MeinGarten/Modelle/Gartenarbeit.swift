// Mein Garten – Gartenarbeit und Verlauf (Konzept Abschnitte 3 und 4), Etappe MG2.

import Foundation
import LifeTime
import SwiftData

@Model
final class Gartenarbeit {
    var kennung: UUID = UUID()
    var titel: String = ""
    /// ArbeitsArt als Text.
    var art: String = ArbeitsArt.sonstiges.rawValue
    /// Der Tag, gespeichert als 12 Uhr.
    var faelligAm: Date = Date.now
    /// LifeTime.Wiederholung als Text, z. B. „tage:3“.
    var wiederholung: String = Wiederholung.einmalig.rawValue
    var erinnern: Bool = true
    /// Einmalige Arbeit, die abgehakt ist. Sie steht nur noch im Verlauf.
    var abgeschlossen: Bool = false
    var angelegtAm: Date = Date.now
    /// Kennung der Arbeitsvorlage; leer = ohne Vorlage.
    var vorlage: String = ""
    /// Schritte, je Zeile einer. Aus der Vorlage kopiert oder selbst geschrieben.
    var anleitung: String = ""
    /// Geschätzte Dauer.
    var geplanteMinuten: Int?
    /// Läuft die Zeitmessung, ihr letzter Start.
    var zeitSeit: Date?
    /// Schon gemessene Sekunden aus früheren Abschnitten.
    var zeitGesammelt: Double = 0
    /// Höchstens eines davon ist gesetzt; keines = alle Gärten.
    var garten: Garten?
    var bereich: Gartenbereich?
    var beet: Beet?
    var pflanze: Pflanze?
    /// Wird die Arbeit gelöscht, bleibt der Verlauf mit ihrem Titel erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Erledigung.arbeit) var erledigungen: [Erledigung]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var arbeitsArt: ArbeitsArt { ArbeitsArt(rawValue: art) ?? .sonstiges }
    var rhythmus: Wiederholung { Wiederholung(rawValue: wiederholung) ?? .einmalig }
    /// „Tomate“, „Hochbeet Süd“, „Rasen“, „Hausgarten“ oder `nil` für alle Gärten.
    var wofuer: String? { pflanze?.name ?? beet?.name ?? bereich?.name ?? garten?.name }
    /// Der Garten, in dem die Arbeit anfällt; `nil`, wenn er nicht feststeht.
    var imGarten: Garten? { pflanze?.beet?.garten ?? beet?.garten ?? bereich?.garten ?? garten }
    /// Arbeiten in archivierten Beeten und Gärten erscheinen nicht und erinnern nicht.
    var ruht: Bool { (pflanze?.beet ?? beet)?.ruht == true || imGarten?.archiviert == true }
    var gemesseneZeit: Bool { zeitSeit != nil || zeitGesammelt > 0 }
    /// Gemessene Sekunden ohne Pausen.
    func sekunden(_ jetzt: Date) -> Double { zeitGesammelt + (zeitSeit.map { max(0, jetzt.timeIntervalSince($0)) } ?? 0) }
    /// Neueste zuerst.
    var verlauf: [Erledigung] { (erledigungen ?? []).sorted { $0.erledigtAm > $1.erledigtAm } }
}

/// Ein Eintrag im Verlauf.
@Model
final class Erledigung {
    var kennung: UUID = UUID()
    /// Titel beim Abhaken; bleibt, auch wenn die Arbeit gelöscht wird.
    var titel: String = ""
    var wofuer: String?
    var erledigtAm: Date = Date.now
    /// Fälligkeit vor dem Abhaken, für „Rückgängig“.
    var warFaelligAm: Date = Date.now
    /// ArbeitsArt als Text; `nil` bei Einträgen aus der Zeit vor MG9.
    var art: String?
    /// Tatsächliche Dauer ohne Pausen; `nil` = nicht eingetragen. Wird nie aus dem Abhaken abgeleitet.
    var minuten: Int?
    var geplanteMinuten: Int?
    var personen: Int = 1
    /// Nur ein Teil ist geschafft; die Arbeit bleibt fällig.
    var teilweise: Bool = false
    var notiz: String = ""
    /// Gesetzt, wenn der Eintrag später geändert wurde.
    var geaendertAm: Date?
    var arbeit: Gartenarbeit?

    init(kennung: UUID = UUID()) { self.kennung = kennung }

    var arbeitsArt: ArbeitsArt? { (art ?? arbeit?.art).flatMap(ArbeitsArt.init(rawValue:)) }
    /// Minuten aller Beteiligten zusammen.
    var personenMinuten: Int? { minuten.map { $0 * max(1, personen) } }
}

/// „45 min“, „1 h“, „2 h 5 min“
func dauerText(_ minuten: Int) -> String {
    let (h, m) = (minuten / 60, minuten % 60)
    return h == 0 ? "\(m) min" : m == 0 ? "\(h) h" : "\(h) h \(m) min"
}

enum ArbeitsArt: String, CaseIterable, Identifiable, Codable, Sendable {
    case giessen, duengen, schneiden, saeen, pflanzen, jaeten, boden, pflegen, rasen, kontrollieren, winterschutz, aufraeumen, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .giessen: "Gießen"
        case .duengen: "Düngen"
        case .schneiden: "Schneiden"
        case .saeen: "Säen"
        case .pflanzen: "Pflanzen"
        case .jaeten: "Jäten"
        case .boden: "Boden bearbeiten"
        case .pflegen: "Pflanzen pflegen"
        case .rasen: "Rasen pflegen"
        case .kontrollieren: "Kontrollieren"
        case .winterschutz: "Winterschutz"
        case .aufraeumen: "Aufräumen und reinigen"
        case .sonstiges: "Sonstiges"
        }
    }
}
