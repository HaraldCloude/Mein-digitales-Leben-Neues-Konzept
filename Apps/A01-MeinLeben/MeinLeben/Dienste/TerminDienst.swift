// Mein Leben – eigene Termine anlegen, ändern und löschen, auch einzelne einer Serie (Etappe ML3).

import Foundation
import LifeTime
import SwiftData

@MainActor
struct TerminDienst {
    let kontext: ModelContext
    var zeit = Zeitangaben()

    func termine() throws -> [Kalendertermin] { try kontext.fetch(FetchDescriptor<Kalendertermin>(sortBy: [SortDescriptor(\.angelegtAm)])) }

    /// - Parameters:
    ///   - vorhanden: der zu ändernde Termin; `nil` legt einen neuen an.
    ///   - vorkommen: Anfang des angetippten Termins einer Serie, nötig für `nurDieser` und `abHier`.
    @discardableResult
    func sichern(_ entwurf: TerminEntwurf, in vorhanden: Kalendertermin? = nil, umfang: Serienumfang = .alle,
                 vorkommen: Date? = nil) throws -> Kalendertermin {
        try kontext.speichernd {
            if let vorhanden, umfang == .alle || vorkommen == nil || istErster(vorkommen, von: vorhanden) && umfang == .abHier {
                entwurf.uebertragen(auf: vorhanden, zeit: zeit)
                return vorhanden
            }
            var entwurf = entwurf
            if let vorhanden, let vorkommen {
                try herausnehmen(vorkommen, aus: vorhanden, umfang: umfang)
                if umfang == .nurDieser { entwurf.takt = Rhythmuswahl() }
            }
            let termin = Kalendertermin()
            kontext.insert(termin)
            entwurf.uebertragen(auf: termin, zeit: zeit)
            // Schon gelöschte spätere Termine bleiben gelöscht.
            if let vorhanden, umfang == .abHier { termin.ausnahmen = vorhanden.ausnahmen }
            return termin
        }
    }

    func loeschen(_ termin: Kalendertermin, umfang: Serienumfang = .alle, vorkommen: Date? = nil) throws {
        try kontext.speichernd {
            guard let vorkommen, umfang != .alle, !(umfang == .abHier && istErster(vorkommen, von: termin)) else {
                kontext.delete(termin)
                return
            }
            try herausnehmen(vorkommen, aus: termin, umfang: umfang)
        }
    }

    private func istErster(_ vorkommen: Date?, von termin: Kalendertermin) -> Bool {
        vorkommen.map { zeit.tagesmitte($0) <= zeit.tagesmitte(termin.beginn) } ?? false
    }

    private func herausnehmen(_ vorkommen: Date, aus termin: Kalendertermin, umfang: Serienumfang) throws {
        if umfang == .nurDieser {
            termin.ausnahmen.append(zeit.tagesmitte(vorkommen))
        } else {
            termin.serienende = zeit.kalender.date(byAdding: .day, value: -1, to: zeit.tagesmitte(vorkommen))
        }
    }

    /// Löscht ohne zu speichern.
    func leeren() throws { for termin in try termine() { kontext.delete(termin) } }
}
