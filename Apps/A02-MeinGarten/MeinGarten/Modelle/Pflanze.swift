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
    /// Kennung des gewählten Steckbriefs (MG5); leer = die App sucht nach dem Namen.
    var steckbrief: String = ""
    var beet: Beet?
    /// Wird die Pflanze gelöscht, bleiben ihre Arbeiten erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.pflanze) var arbeiten: [Gartenarbeit]?

    @Relationship(deleteRule: .cascade, inverse: \Bestandsbewegung.pflanze) var bewegungen: [Bestandsbewegung]?
    @Relationship(deleteRule: .cascade, inverse: \Pflanzenfoto.pflanze) var fotos: [Pflanzenfoto]?
    /// Wird die Pflanze gelöscht, bleiben ihre Ernten mit dem Namen erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Ernte.pflanze) var ernten: [Ernte]?
    /// Eintrag im Anbauplan, aus dem die Pflanze entstanden ist.
    @Relationship(deleteRule: .nullify, inverse: \Anbau.pflanze) var anbau: [Anbau]?

    /// Eigene Beobachtungen, wann sie wirklich blüht (MG11).
    @Relationship(deleteRule: .cascade, inverse: \Bluehbeobachtung.pflanze) var blueten: [Bluehbeobachtung]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var pflanzenStatus: PflanzenStatus { PflanzenStatus(rawValue: status) ?? .aktiv }

    /// Neueste zuerst.
    var verlauf: [Bestandsbewegung] { (bewegungen ?? []).sorted { $0.angelegtAm > $1.angelegtAm } }
    var bilder: [Pflanzenfoto] { (fotos ?? []).sorted { $0.aufgenommenAm > $1.aufgenommenAm } }
    /// Anzahl vor der ersten Bewegung.
    var anfangsbestand: Int { anzahl - (bewegungen ?? []).reduce(0) { $0 + $1.menge } }

    /// Gewählter Steckbrief, sonst der zum Namen passende.
    func steckbrief(in bibliothek: Bibliothek) -> Steckbrief? { bibliothek[steckbrief] ?? bibliothek.finde(name) }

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
