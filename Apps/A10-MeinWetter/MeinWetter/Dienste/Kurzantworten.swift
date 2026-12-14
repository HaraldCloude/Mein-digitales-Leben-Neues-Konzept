// Mein Wetter – gesprochene Antworten für Kurzbefehle und Siri (Mein Wetter 2.0, Etappe W7, Konzept Bereich 12).
// Reine Textbausteine, damit sie ohne Siri getestet werden können.

import Foundation
import LifeConnect

enum Kurzantworten {
    /// „In Musterstadt sind es gerade 5 Grad, bewölkt. Heute höchstens 8, tiefstens 2 Grad, Regen bis 40 Prozent.“
    static func jetzt(ort: String, vorhersage: Wettervorhersage, jetzt: Date, kalender: Calendar) -> String {
        var satz = "In \(ort) sind es gerade \(Anzeige.temperaturGesprochen(vorhersage.aktuell.temperatur)), "
            + "\(vorhersage.aktuell.symbol.bezeichnung.lowercased())."
        if let heute = Tageswerte.berechne(aus: vorhersage.stunden, ab: jetzt, tage: 1, kalender: kalender).first {
            satz += " Heute " + spanne(heute) + "."
        }
        return satz
    }

    /// „Morgen in Musterstadt: Regen, 3 bis 8 Grad, Regen bis 70 Prozent.“
    static func morgen(ort: String, vorhersage: Wettervorhersage, jetzt: Date, kalender: Calendar) -> String {
        guard let morgen = kalender.date(byAdding: .day, value: 1, to: kalender.startOfDay(for: jetzt)),
              let tag = Tageswerte.berechne(aus: vorhersage.stunden, ab: morgen, tage: 1, kalender: kalender).first
        else { return "Für morgen liegt für \(ort) noch keine Vorhersage vor." }
        return "Morgen in \(ort): \(tag.symbol.bezeichnung), " + spanne(tag) + "."
    }

    /// Ein Satz je Garten-Ort; ohne Garten-Ort ein Hinweis, wie man einen festlegt.
    static func giessen(_ gaerten: [(ort: String, empfehlung: Gartenrechnung.Giessempfehlung?)]) -> String {
        guard !gaerten.isEmpty else {
            return "Du hast noch keinen Garten-Ort. Lege in Mein Wetter bei einem Ort die Rolle Garten fest."
        }
        return gaerten.map { garten in
            guard let e = garten.empfehlung else { return "\(garten.ort): Gerade keine Gießempfehlung möglich." }
            let vorne = gaerten.count > 1 ? "\(garten.ort): " : ""
            return vorne + (e.menge > 0 ? "Ja, heute etwa \(e.menge) Liter je Quadratmeter gießen. " : "Nein, heute nicht gießen. ")
                + e.begruendung
        }.joined(separator: " ")
    }

    private static func spanne(_ tag: Wettertag) -> String {
        var teile = ["höchstens \(Anzeige.temperaturGesprochen(tag.hoechstwert))",
                     "tiefstens \(Anzeige.temperaturGesprochen(tag.tiefstwert))"]
        if let p = tag.regenwahrscheinlichkeit { teile.append("Regen bis \(p) Prozent") }
        return teile.joined(separator: ", ")
    }
}
