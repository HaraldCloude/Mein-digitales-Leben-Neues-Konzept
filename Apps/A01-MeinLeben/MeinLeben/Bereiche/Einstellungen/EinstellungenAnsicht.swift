// Mein Leben – Bereich „Einstellungen“ (D034).
// Wahl der Uhr und des Kalenderinhalts, darunter der gemeinsame Grundblock aus LifeSettings. Dazu die Sicherung der eigenen Aufgaben und Termine.

import LifeBackup
import LifeConnect
import LifeDesign
import LifeSettings
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    let kalender: any Kalenderleser
    let sperre: AppSperre
    let heute: HeuteEinstellungen
    let kalenderwahl: KalenderEinstellungen
    @Environment(\.modelContext) private var kontext
    @State private var fehler = false
    @AppStorage(Uhrart.schluessel, store: Uhrart.speicher) private var uhr = Uhrart.digital

    var body: some View {
        let kontext = kontext
        LifeEinstellungen(GrundblockKonfiguration(
            app: .meinLeben,
            datenquellen: [("Termine", "deine Eingaben und Apple Kalender"), ("Aufgaben", "deine Eingaben und deine Apps"),
                           ("Feiertage", "auf dem Gerät berechnet"), ("Schulferien", "OpenHolidays API (ODbL), nur wenn gewählt")],
            freigaben: [FreigabeZeile(art: .kalender, stand: { kalender.freigabe },
                                      anfragen: { await kalender.freigabeAnfragen() })],
            freigabenHinweis: "Mein Leben liest deine Termine im Apple Kalender nur, um sie auf „Heute“ und im Kalender anzuzeigen. Nichts wird kopiert, verändert oder gespeichert.",
            mitteilungen: nil,
            sperre: sperre,
            sicherung: SicherungsAnbindung(
                datenVersion: LebenSicherung.datenVersion,
                exportieren: { try LebenSicherung.exportieren(kontext) },
                wiederherstellen: { try LebenSicherung.wiederherstellen($0, datenVersion: $1, in: kontext) }),
            sicherungsStand: SicherungsStand(speicher: Uhrart.speicher),
            loeschenText: "Löscht alle eigenen Aufgaben, ihren Verlauf, deine Vorlagen und deine eigenen Termine auf diesem Gerät. Setzt die Wahl der Uhr, das Profil, deine Karten auf „Heute“ und die Einstellungen des Kalenders zurück. Die Sperre bleibt, wie sie ist. Deine Termine im Apple Kalender bleiben immer unberührt.",
            loeschen: {
                do { try Speicher.leeren(kontext) } catch {
                    fehler = true
                    return
                }
                uhr = .digital
                heute.allesZuruecksetzen()
                kalenderwahl.allesZuruecksetzen()
            })) {
                Section("Uhr auf „Heute“") {
                    Picker("Uhr", selection: $uhr) {
                        ForEach(Uhrart.allCases) { Text($0.bezeichnung).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("wahl-uhr")
                }
                KalenderEinstellungenFelder(kalender: kalender, einstellungen: kalenderwahl)
            }
            .fehlerHinweis($fehler)
    }
}

#Preview {
    EinstellungenAnsicht(kalender: BeispielKalender(), sperre: AppSperre(), heute: HeuteEinstellungen(speicher: .standard),
                         kalenderwahl: KalenderEinstellungen(speicher: .standard, anbieter: BeispielFerien()))
}
