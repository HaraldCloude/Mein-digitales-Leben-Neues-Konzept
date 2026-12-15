// Mein Garten – Beet (eigene Daten, Konzept Abschnitt 3), Etappe MG1.
// Jedes Feld hat einen Standardwert und nichts ist „unique“: So lässt sich der iCloud-Abgleich
// später ohne Umbau einschalten (DATA_MODEL.md G8).

import Foundation
import SwiftData

@Model
final class Beet {
    var kennung: UUID = UUID()
    var name: String = ""
    /// BeetArt als Text.
    var art: String = BeetArt.beet.rawValue
    /// Größe in m².
    var groesse: Double?
    /// BeetLage als Text; `nil` = keine Angabe.
    var lage: String?
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    /// Wird das Beet gelöscht, bleiben die Pflanzen ohne Beet erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Pflanze.beet) var pflanzen: [Pflanze]?
    /// Auch die Arbeiten bleiben dann ohne Beet erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.beet) var arbeiten: [Gartenarbeit]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var beetArt: BeetArt { BeetArt(rawValue: art) ?? .sonstiges }
    var beetLage: BeetLage? { lage.flatMap(BeetLage.init(rawValue:)) }
    var aktivePflanzen: [Pflanze] { (pflanzen ?? []).filter { $0.pflanzenStatus == .aktiv } }

    /// z. B. „Hochbeet · 2,5 m² · Sonne“
    var beschreibung: String {
        [beetArt.bezeichnung, groesse.map { "\(Zahleneingabe.text($0)) m²" }, beetLage?.bezeichnung]
            .compactMap(\.self).joined(separator: " · ")
    }
}

enum BeetArt: String, CaseIterable, Identifiable, Codable, Sendable {
    case beet, hochbeet, gewaechshaus, topf, rasen, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .beet: "Beet"
        case .hochbeet: "Hochbeet"
        case .gewaechshaus: "Gewächshaus"
        case .topf: "Topf oder Kübel"
        case .rasen: "Rasen"
        case .sonstiges: "Sonstiges"
        }
    }
}

enum BeetLage: String, CaseIterable, Identifiable, Codable, Sendable {
    case sonne, halbschatten, schatten

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .sonne: "Sonne"
        case .halbschatten: "Halbschatten"
        case .schatten: "Schatten"
        }
    }
}
