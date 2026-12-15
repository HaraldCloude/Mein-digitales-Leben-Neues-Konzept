// Mein Garten – Flächensummen (Modulkonzept M02.01): nichts doppelt zählen, Unbekanntes nicht als 0 ausgeben, Etappe MG4.

import Foundation

struct Flaechen: Equatable {
    /// Eingetragene Größe des Gartens oder Bereichs.
    var gesamt: Double?
    /// Summe dessen, was darin liegt und eine Größe hat.
    var belegt: Double = 0
    /// Beete und Bereiche darin, deren Größe fehlt. Dann ist `belegt` nur ein Mindestwert.
    var ohneGroesse = 0

    var rest: Double? { gesamt.map { $0 - belegt } }
    /// Kleine Rundungsreste zählen nicht als zu viel.
    var zuViel: Bool { (rest ?? 0) < -0.005 }
    var leer: Bool { belegt == 0 && ohneGroesse == 0 }

    init(_ garten: Garten) {
        gesamt = garten.groesse
        addieren(garten.obersteBereiche, garten.aktiveBeete.filter { $0.bereich == nil })
    }

    init(_ bereich: Gartenbereich) {
        gesamt = bereich.groesse
        addieren(bereich.unterbereiche ?? [], bereich.aktiveBeete)
    }

    private mutating func addieren(_ bereiche: [Gartenbereich], _ beete: [Beet]) {
        for beet in beete { zaehlen(beet.groesse) }
        for bereich in bereiche {
            let inhalt = bereich.unterbereiche ?? []
            // Licht liegt über anderen Nutzungen: gezählt wird nur, was darin liegt.
            if bereich.bereichsArt.ueberlagert {
                addieren(inhalt, bereich.aktiveBeete)
            } else if bereich.groesse == nil, !(inhalt.isEmpty && bereich.aktiveBeete.isEmpty) {
                addieren(inhalt, bereich.aktiveBeete)
                ohneGroesse += 1
            } else {
                zaehlen(bereich.groesse)
            }
        }
    }

    private mutating func zaehlen(_ groesse: Double?) {
        if let groesse { belegt += groesse } else { ohneGroesse += 1 }
    }
}
