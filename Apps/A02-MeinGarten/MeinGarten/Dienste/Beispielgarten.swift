// Mein Garten – erfundener Garten für Oberflächen-Tests und Bildschirmfotos („-Beispielgarten“).

import Foundation
import SwiftData

enum Beispielgarten {
    @MainActor static func anlegen(in kontext: ModelContext) {
        let dienst = GartenDienst(kontext: kontext)
        func beet(_ name: String, _ art: BeetArt, _ groesse: String, _ lage: BeetLage) -> UUID? {
            var e = BeetEntwurf()
            (e.name, e.art, e.groesse, e.lage) = (name, art, groesse, lage)
            return try? dienst.sichern(e).kennung
        }
        func pflanze(_ name: String, _ sorte: String, _ anzahl: Int, _ beet: UUID?, frost: Bool = false,
                     status: PflanzenStatus = .aktiv) {
            var e = PflanzeEntwurf(beet: beet)
            (e.name, e.sorte, e.anzahl, e.frostempfindlich, e.status) = (name, sorte, String(anzahl), frost, status)
            _ = try? dienst.sichern(e)
        }
        let hochbeet = beet("Hochbeet Süd", .hochbeet, "2,5", .sonne)
        let kraeuter = beet("Kräuterbeet", .beet, "4", .halbschatten)
        pflanze("Tomate", "Roma", 3, hochbeet, frost: true)
        pflanze("Salat", "", 6, hochbeet, status: .abgeerntet)
        pflanze("Schnittlauch", "", 1, kraeuter)
        pflanze("Apfelbaum", "Boskoop", 1, nil)
    }
}
