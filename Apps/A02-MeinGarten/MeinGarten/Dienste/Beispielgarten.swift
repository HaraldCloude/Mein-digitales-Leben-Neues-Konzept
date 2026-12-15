// Mein Garten – erfundener Garten für Oberflächen-Tests und Bildschirmfotos („-Beispielgarten“).

import Foundation
import SwiftData

enum Beispielgarten {
    @MainActor static func anlegen(in kontext: ModelContext) {
        let dienst = GartenDienst(kontext: kontext)
        func garten(_ name: String, _ art: GartenArt, _ groesse: String, favorit: Bool = false) -> Garten? {
            var e = GartenEntwurf()
            (e.name, e.arten, e.groesse, e.favorit, e.wetterort) = (name, [art], groesse, favorit, "Musterstadt")
            return try? dienst.sichern(e)
        }
        guard let haus = garten("Hausgarten", .hausgarten, "450", favorit: true) else { return }
        _ = garten("Balkon", .balkon, "8")
        func bereich(_ name: String, _ art: BereichsArt, _ groesse: String, in eltern: UUID? = nil) -> UUID? {
            var e = BereichEntwurf(eltern: eltern)
            (e.name, e.art, e.groesse) = (name, art, groesse)
            return try? dienst.sichern(e, garten: haus).kennung
        }
        let nutzgarten = bereich("Nutzgarten", .gemuese, "60")
        _ = bereich("Kompost", .kompost, "3", in: nutzgarten)
        _ = bereich("", .rasen, "200")
        func beet(_ name: String, _ typen: Set<BeetTyp>, _ groesse: String, _ lage: BeetLage) -> UUID? {
            var e = BeetEntwurf(garten: haus.kennung, bereich: nutzgarten)
            (e.name, e.typen, e.groesse, e.lage) = (name, typen, groesse, lage)
            return try? dienst.sichern(e).kennung
        }
        func pflanze(_ name: String, _ sorte: String, _ anzahl: Int, _ beet: UUID?, frost: Bool = false,
                     status: PflanzenStatus = .aktiv) {
            var e = PflanzeEntwurf(beet: beet)
            (e.name, e.sorte, e.anzahl, e.frostempfindlich, e.status) = (name, sorte, String(anzahl), frost, status)
            _ = try? dienst.sichern(e)
        }
        let hochbeet = beet("Hochbeet Süd", [.hochbeet, .gemuese], "2,5", .sonne)
        let kraeuter = beet("Kräuterbeet", [.kraeuter], "4", .halbschatten)
        func arbeit(_ art: ArbeitsArt, _ titel: String, _ ziel: UUID?, inTagen tage: Int, _ rhythmus: ArbeitEntwurf.Rhythmus) {
            var e = ArbeitEntwurf(zuordnung: ziel.map(Zuordnung.beet) ?? .garten(haus.kennung))
            (e.art, e.titel, e.rhythmus) = (art, titel, rhythmus)
            e.faelligAm = Date().addingTimeInterval(Double(tage) * 86_400)
            _ = try? dienst.sichern(e)
        }
        arbeit(.jaeten, "", kraeuter, inTagen: -2, .wochen)
        arbeit(.giessen, "Hochbeet gießen", hochbeet, inTagen: 0, .tage)
        arbeit(.schneiden, "Hecke schneiden", nil, inTagen: 5, .jaehrlich)
        pflanze("Tomate", "Roma", 3, hochbeet, frost: true)
        pflanze("Salat", "", 6, hochbeet, status: .abgeerntet)
        pflanze("Schnittlauch", "", 1, kraeuter)
        pflanze("Apfelbaum", "Boskoop", 1, nil)
    }
}
