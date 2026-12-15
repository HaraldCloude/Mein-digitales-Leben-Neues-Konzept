// Mein Leben – erfundene Aufgaben und ein Termin für Oberflächen-Tests (Etappe ML2).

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
        (muell.kategorie, muell.wiederholung) = (.haushalt, .wochen(1))
        var werkstatt = AufgabeEntwurf(titel: "Termin in der Werkstatt", faelligAm: tag(3))
        werkstatt.kategorie = .besorgungen
        var fotos = AufgabeEntwurf(titel: "Fotoalbum anlegen")
        (fotos.prioritaet, fotos.kategorie) = (.optional, .fotos)
        var kurs = TerminEntwurf(tag: tag(0))
        (kurs.titel, kurs.ort, kurs.takt.wiederholung) = ("Englischkurs", "Volkshochschule", .wochen(1))
        kurs.beginn = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: tag(0)) ?? tag(0)
        kurs.ende = kurs.beginn.addingTimeInterval(90 * 60)
        _ = try? TerminDienst(kontext: kontext).sichern(kurs)
        for entwurf in [steuer, muell, werkstatt, fotos] { _ = try? dienst.sichern(entwurf) }
    }
}
