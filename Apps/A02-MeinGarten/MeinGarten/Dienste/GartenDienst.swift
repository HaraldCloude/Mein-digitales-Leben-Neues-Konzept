// Mein Garten – Beete und Pflanzen anlegen, ändern und löschen, Etappe MG1.

import Foundation
import SwiftData

@MainActor
struct GartenDienst {
    let kontext: ModelContext

    func beete() throws -> [Beet] { try kontext.fetch(FetchDescriptor<Beet>(sortBy: [SortDescriptor(\.name)])) }
    func pflanzen() throws -> [Pflanze] { try kontext.fetch(FetchDescriptor<Pflanze>(sortBy: [SortDescriptor(\.name)])) }

    /// Legt ein Beet an oder ändert ein vorhandenes.
    @discardableResult
    func sichern(_ entwurf: BeetEntwurf, in vorhanden: Beet? = nil) throws -> Beet {
        try speichernd {
            let beet = vorhanden ?? Beet()
            if vorhanden == nil { kontext.insert(beet) }
            entwurf.uebertragen(auf: beet)
            return beet
        }
    }

    /// Legt eine Pflanze an oder ändert eine vorhandene.
    @discardableResult
    func sichern(_ entwurf: PflanzeEntwurf, in vorhanden: Pflanze? = nil) throws -> Pflanze {
        try speichernd {
            let pflanze = vorhanden ?? Pflanze()
            if vorhanden == nil { kontext.insert(pflanze) }
            entwurf.uebertragen(auf: pflanze, beete: try beete())
            return pflanze
        }
    }

    /// Die Pflanzen des Beetes bleiben ohne Beet erhalten.
    func loeschen(_ beet: Beet) throws {
        try speichernd {
            for pflanze in beet.pflanzen ?? [] { pflanze.beet = nil }
            kontext.delete(beet)
        }
    }

    func loeschen(_ pflanze: Pflanze) throws {
        try speichernd { kontext.delete(pflanze) }
    }

    func allesLoeschen() throws {
        try speichernd { try leeren() }
    }

    /// Löscht ohne zu speichern, damit das Wiederherstellen einer Sicherung ganz oder gar nicht passiert.
    func leeren() throws {
        for pflanze in try pflanzen() { kontext.delete(pflanze) }
        for beet in try beete() { kontext.delete(beet) }
    }

    /// Speichert am Ende; schlägt etwas fehl, bleibt der vorherige Stand.
    func speichernd<T>(_ arbeit: () throws -> T) throws -> T {
        do {
            let ergebnis = try arbeit()
            try kontext.save()
            return ergebnis
        } catch {
            kontext.rollback()
            throw error
        }
    }
}
