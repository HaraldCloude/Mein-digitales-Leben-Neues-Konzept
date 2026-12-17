// Mein Garten – Beet (eigene Daten, Konzept Abschnitt 3), Etappen MG1 und MG4.
// Jedes Feld hat einen Standardwert und nichts ist „unique“: So lässt sich der iCloud-Abgleich
// später ohne Umbau einschalten (DATA_MODEL.md G8).

import Foundation
import SwiftData

@Model
final class Beet {
    var kennung: UUID = UUID()
    var name: String = ""
    /// Nur aus MG1 bis MG3; seit MG4 gelten die Typen.
    var art: String = "beet"
    /// BeetTyp, mehrere möglich.
    var typen: String = ""
    /// Größe in m².
    var groesse: Double?
    /// BeetLage als Text; `nil` = keine Angabe.
    var lage: String?
    /// Höhe in cm, vor allem für Hochbeete.
    var hoehe: Double?
    /// Wofür das Beet gedacht ist.
    var ziel: String = ""
    var zugang: String = ""
    var notiz: String = ""
    var favorit: Bool = false
    /// Bodenart, Bodenstufe und Wasserabzug als Text; `nil` = unbekannt.
    var bodenart: String?
    var humus: String?
    var verdichtung: String?
    var wasserabzug: String?
    var bodennotiz: String = ""
    /// Gesetzt, solange das Beet im Archiv liegt.
    var archiviertAm: Date?
    var angelegtAm: Date = Date.now
    /// Jedes Beet gehört zu einem Garten; `nil` nur, bis Daten aus MG1 bis MG3 übernommen sind.
    var garten: Garten?
    /// Freiwillig; liegt immer im selben Garten.
    var bereich: Gartenbereich?
    /// Wird das Beet gelöscht, bleiben die Pflanzen ohne Beet erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Pflanze.beet) var pflanzen: [Pflanze]?
    /// Auch die Arbeiten bleiben dann ohne Beet erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.beet) var arbeiten: [Gartenarbeit]?
    @Relationship(deleteRule: .nullify, inverse: \Ernte.beet) var ernten: [Ernte]?
    @Relationship(deleteRule: .nullify, inverse: \Anbau.beet) var anbauten: [Anbau]?
    /// Wird das Beet gelöscht, bleibt seine Fläche als Zeichnung im Gartenplan.
    @Relationship(deleteRule: .nullify, inverse: \Planobjekt.beet) var planobjekte: [Planobjekt]?
    @Relationship(deleteRule: .cascade, inverse: \Pflanzgruppe.beet) var pflanzgruppen: [Pflanzgruppe]?
    @Relationship(deleteRule: .nullify, inverse: \Wassereintrag.beet) var wasser: [Wassereintrag]?
    @Relationship(deleteRule: .nullify, inverse: \Bodenmessung.beet) var messungen: [Bodenmessung]?
    @Relationship(deleteRule: .nullify, inverse: \Bodengabe.beet) var gaben: [Bodengabe]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var beetTypen: [BeetTyp] { BeetTyp.aus(typen) }
    /// Auch ein Beet in einem archivierten Garten ruht.
    var ruht: Bool { archiviertAm != nil || garten?.archiviert == true }
    var beetLage: BeetLage? { lage.flatMap(BeetLage.init(rawValue:)) }
    var aktivePflanzen: [Pflanze] { (pflanzen ?? []).filter { $0.pflanzenStatus == .aktiv } }

    /// „Hochbeet Süd (Hausgarten)“, wenn es mehrere Gärten gibt.
    func nameMitGarten(_ mehrere: Bool) -> String { mehrere ? garten.map { "\(name) (\($0.name))" } ?? name : name }

    /// z. B. „Hochbeet · 2,5 m² · Sonne“
    var beschreibung: String {
        [beetTypen.isEmpty ? "Beet" : beetTypen.map(\.bezeichnung).joined(separator: ", "), groesse.map { "\(Zahleneingabe.text($0)) m²" }, beetLage?.bezeichnung]
            .compactMap(\.self).joined(separator: " · ")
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
