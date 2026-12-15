// Mein Garten – Bereich „Einstellungen“ (D034): gemeinsamer Grundblock aus LifeSettings.
// Darüber die Uhrzeit der täglichen Erinnerung (Etappe MG2).

import LifeConnect
import LifeSettings
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    @Environment(\.modelContext) private var kontext
    let dienste: AppDienste
    @State private var fehler = false

    var body: some View {
        LifeEinstellungen(konfiguration) { ErinnerungsAbschnitt(speicher: dienste.speicher) }
            .fehlerHinweis($fehler)
    }

    private var konfiguration: GrundblockKonfiguration {
        let kontext = kontext
        return GrundblockKonfiguration(
            app: .meinGarten,
            datenquellen: [("Daten", "nur deine Eingaben")],
            datenHinweis: "Deine Gärten, Beete, Pflanzen und Arbeiten bleiben auf diesem Gerät. Die App ruft nichts aus dem Internet ab. Es gibt kein Konto, keine Werbung und keine Auswertung.",
            freigaben: [],
            mitteilungen: (dienste.mitteilungen, dienste.einstellungen),
            mitteilungsHinweis: "Bei fälligen Gartenarbeiten und wenn die letzte Sicherung älter als 30 Tage ist.",
            sicherung: SicherungsAnbindung(
                datenVersion: GartenSicherung.datenVersion,
                exportieren: { try GartenSicherung.exportieren(kontext) },
                wiederherstellen: { try GartenSicherung.wiederherstellen($0, datenVersion: $1, in: kontext) }),
            sicherungsStand: dienste.sicherungsStand,
            loeschenText: "Löscht alle Gärten, Beete, Vorlagen, Pflanzen und Arbeiten samt Verlauf auf diesem Gerät.",
            loeschen: {
                do { try GartenDienst(kontext: kontext).allesLoeschen() } catch { fehler = true }
            })
    }
}

/// Uhrzeit der täglichen Erinnerung.
private struct ErinnerungsAbschnitt: View {
    @AppStorage private var minuten: Int

    init(speicher: UserDefaults) {
        _minuten = AppStorage(wrappedValue: Einstellung.erinnerungsZeitAnfangs, Einstellung.erinnerungsZeit, store: speicher)
    }

    private var uhrzeit: Binding<Date> {
        let kalender = Calendar.current
        return Binding {
            kalender.date(bySettingHour: minuten / 60, minute: minuten % 60, second: 0, of: Date()) ?? Date()
        } set: {
            let teile = kalender.dateComponents([.hour, .minute], from: $0)
            minuten = (teile.hour ?? 8) * 60 + (teile.minute ?? 0)
        }
    }

    var body: some View {
        Section {
            DatePicker("Uhrzeit", selection: uhrzeit, displayedComponents: .hourAndMinute)
                .accessibilityIdentifier("erinnerungszeit")
        } header: {
            Text("Tägliche Erinnerung")
        } footer: {
            Text("Höchstens eine Mitteilung am Tag mit allen fälligen Arbeiten. Ist nichts fällig, kommt keine.")
        }
    }
}
