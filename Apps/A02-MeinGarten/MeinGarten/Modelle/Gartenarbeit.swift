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
    /// „Tomate“, „Hochbeet Süd“ oder `nil` für den ganzen Garten.
    var wofuer: String? { pflanze?.name ?? beet?.name }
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
    var arbeit: Gartenarbeit?

    init(kennung: UUID = UUID()) { self.kennung = kennung }
}

enum ArbeitsArt: String, CaseIterable, Identifiable, Codable, Sendable {
    case giessen, duengen, schneiden, saeen, pflanzen, jaeten, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .giessen: "Gießen"
        case .duengen: "Düngen"
        case .schneiden: "Schneiden"
        case .saeen: "Säen"
        case .pflanzen: "Pflanzen"
        case .jaeten: "Jäten"
        case .sonstiges: "Sonstiges"
        }
    }

    var symbol: String {
        switch self {
        case .giessen: "drop"
        case .duengen: "sparkles"
        case .schneiden: "scissors"
        case .saeen: "circle.grid.3x3"
        case .pflanzen: "leaf"
        case .jaeten: "trash"
        case .sonstiges: "wrench.and.screwdriver"
        }
    }
}
