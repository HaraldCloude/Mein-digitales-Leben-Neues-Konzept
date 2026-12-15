// Mein Garten – Pflanze (eigene Daten, Konzept Abschnitt 3), Etappe MG1.

import Foundation
import SwiftData

@Model
final class Pflanze {
    var kennung: UUID = UUID()
    var name: String = ""
    var sorte: String = ""
    var anzahl: Int = 1
    var gepflanztAm: Date?
    /// PflanzenStatus als Text.
    var status: String = PflanzenStatus.aktiv.rawValue
    var frostempfindlich: Bool = false
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var beet: Beet?
    /// Wird die Pflanze gelöscht, bleiben ihre Arbeiten erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.pflanze) var arbeiten: [Gartenarbeit]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var pflanzenStatus: PflanzenStatus { PflanzenStatus(rawValue: status) ?? .aktiv }

    /// Frost am Wetterort des Gartens, in dem die Pflanze steht.
    func frostGefahr(_ wetter: GartenWetter) -> Bool {
        frostempfindlich && pflanzenStatus == .aktiv && beet?.ruht != true && wetter.frost(fuer: beet?.garten)
    }

    /// Suche in Name, Sorte, Beet und Notiz; Groß-/Kleinschreibung und Akzente egal.
    func passt(zu suchtext: String) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !suche.isEmpty else { return true }
        return [name, sorte, beet?.name ?? "", beet?.garten?.name ?? "", notiz].contains { $0.localizedStandardContains(suche) }
    }
}

enum PflanzenStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case aktiv, abgeerntet, entfernt

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .aktiv: "Aktiv"
        case .abgeerntet: "Abgeerntet"
        case .entfernt: "Entfernt"
        }
    }
}
