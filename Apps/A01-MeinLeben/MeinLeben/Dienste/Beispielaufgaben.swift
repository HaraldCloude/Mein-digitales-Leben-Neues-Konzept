// Mein Leben – erfundene Aufgaben für Oberflächen-Tests (Etappe ML2).

import Foundation
import SwiftData

enum Beispielaufgaben {
    @MainActor static func anlegen(in kontext: ModelContext) {
        let dienst = AufgabenDienst(kontext: kontext)
        func tag(_ tage: Int) -> Date { Calendar.current.date(byAdding: .day, value: tage, to: Date()) ?? Date() }

        var steuer = AufgabeEntwurf(titel: "Belege sortieren", faelligAm: tag(-2))
        (steuer.prioritaet, steuer.kategorie) = (.sehrHoch, .finanzen)
        steuer.checkliste = [Checkpunkt(titel: "Rechnungen", erledigt: true), Checkpunkt(titel: "Spenden")]
        var muell = AufgabeEntwurf(titel: "Müll rausbringen", faelligAm: tag(0))
        (muell.kategorie, muell.rhythmus, muell.abstand) = (.haushalt, .wochen, 1)
        var werkstatt = AufgabeEntwurf(titel: "Termin in der Werkstatt", faelligAm: tag(3))
        werkstatt.kategorie = .besorgungen
        var fotos = AufgabeEntwurf(titel: "Fotoalbum anlegen")
        (fotos.prioritaet, fotos.kategorie) = (.optional, .fotos)
        for entwurf in [steuer, muell, werkstatt, fotos] { _ = try? dienst.sichern(entwurf) }
    }
}
