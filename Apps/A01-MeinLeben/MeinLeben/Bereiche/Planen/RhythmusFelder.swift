// Mein Leben – Felder für eine Wiederholung, gemeinsam für Aufgaben und Termine.

import LifeTime
import SwiftUI

struct RhythmusFelder: View {
    @Binding var takt: Rhythmuswahl
    /// Bestimmt den vorausgewählten Wochentag.
    let bezugstag: Date

    var body: some View {
        Picker("Wiederholung", selection: $takt.rhythmus) {
            ForEach(Rhythmuswahl.Rhythmus.allCases) { Text($0.bezeichnung).tag($0) }
        }
        .accessibilityIdentifier("wahl-wiederholung")
        .onChange(of: takt.rhythmus) {
            if let hoechstens = takt.rhythmus.hoechsterAbstand { takt.abstand = min(takt.abstand, hoechstens) }
            if takt.rhythmus == .wochentage, takt.wochentage.isEmpty {
                takt.wochentage = [Calendar.current.component(.weekday, from: bezugstag)]
            }
        }
        if let hoechstens = takt.rhythmus.hoechsterAbstand {
            Stepper(value: $takt.abstand, in: 1...hoechstens) {
                LabeledContent("Abstand", value: takt.wiederholung.text)
            }
            .accessibilityIdentifier("abstand")
        }
        if takt.rhythmus == .wochentage {
            ForEach(Wiederholung.wochenfolge, id: \.self) { tag in
                Toggle(["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"][tag - 1],
                       isOn: Binding { takt.wochentage.contains(tag) } set: {
                           if $0 { takt.wochentage.insert(tag) } else { takt.wochentage.remove(tag) }
                       })
            }
        }
    }
}
