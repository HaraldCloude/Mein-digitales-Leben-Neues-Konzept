// Mein Garten – Bereich „Einstellungen“ (D034): gemeinsamer Grundblock aus LifeSettings.
// Darüber die Uhrzeit der täglichen Erinnerung (Etappe MG2).

import LifeConnect
import LifeDesign
import LifeNotify
import LifeSettings
import SwiftData
import SwiftUI

struct EinstellungenAnsicht: View {
    @Environment(\.modelContext) private var kontext
    let dienste: AppDienste
    @State private var fehler = false

    var body: some View {
        LifeEinstellungen(konfiguration) {
            ErinnerungsAbschnitt(speicher: dienste.speicher)
            BestimmungsSchluessel(zugang: dienste.bestimmung)
        }
            .fehlerHinweis($fehler)
    }

    private var konfiguration: GrundblockKonfiguration {
        let (kontext, bestimmung) = (kontext, dienste.bestimmung)
        return GrundblockKonfiguration(
            app: .meinGarten,
            datenquellen: [("Eigene Daten", "nur deine Eingaben"),
                           ("Bibliothek", "Wikipedia (CC BY-SA 4.0), Wikidata (CC0), WCVP Kew Gardens und EIVE 1.0 (CC BY 4.0), Giftliste des BfR"),
                           // Wortlaut vom Dienst für die kostenlose Nutzung vorgegeben.
                           ("Anbau", "Wikipedia und Wikibooks (CC BY-SA 4.0), Mischkultur vor allem aus „List of companion plants“ der englischen Wikipedia"),
                           ("Schadbilder", "Wikipedia (CC BY-SA 4.0), von Claude zusammengefasst"),
                           ("Bestimmung per Foto", "The image-based plant species identification service used, is based on the Pl@ntNet recognition API")],
            datenHinweis: "Deine Gärten, Pflanzen, Fotos, Arbeiten, Ernten, dein Anbauplan und dein Gartenbestand bleiben auf diesem Gerät. Ins Internet geht die App nur, wenn du es auslöst: Bei „Nachschlagen“ geht der Pflanzenname an Wikipedia und Wikidata, bei der Bestimmung per Foto gehen die gezeigten Fotos ohne Aufnahmeort und dein Zugangsschlüssel an Pl@ntNet. In der App gibt es kein Konto, keine Werbung und keine Auswertung.",
            freigaben: Kamera.vorhanden ? [FreigabeZeile(art: .kamera, stand: { Kamera.freigabe }, anfragen: { await Kamera.anfragen() })] : [],
            freigabenHinweis: "Die Kamera braucht die App nur, um eine Pflanze zum Bestimmen zu fotografieren.",
            mitteilungen: (dienste.mitteilungen, dienste.einstellungen),
            mitteilungsHinweis: "Bei fälligen Gartenarbeiten und wenn eine Sicherung fällig ist.",
            sperre: dienste.sperre,
            sicherung: SicherungsAnbindung(
                datenVersion: GartenSicherung.datenVersion,
                exportieren: { try GartenSicherung.exportieren(kontext) },
                wiederherstellen: { try GartenSicherung.wiederherstellen($0, datenVersion: $1, in: kontext) }),
            sicherungsStand: dienste.sicherungsStand,
            loeschenText: "Löscht alle Gärten, Beete, Vorlagen, Pflanzen, Fotos, Wünsche, eigenen Steckbriefe, Arbeiten samt Verlauf, Ernten, Anbauplan, Anzuchten und den Gartenbestand sowie den Schlüssel für Pl@ntNet auf diesem Gerät.",
            loeschen: {
                if !bestimmung.setze(nil) { fehler = true }
                do { try GartenDienst(kontext: kontext).allesLoeschen() } catch { fehler = true }
            })
    }
}

/// Uhrzeit der täglichen Erinnerung.
private struct ErinnerungsAbschnitt: View {
    @AppStorage private var minuten: Int
    @AppStorage private var zustellung: Data?

    init(speicher: UserDefaults) {
        _minuten = AppStorage(wrappedValue: Einstellung.erinnerungsZeitAnfangs, Einstellung.erinnerungsZeit, store: speicher)
        _zustellung = AppStorage(Einstellung.zustellung, store: speicher)
    }

    private var inRuhezeit: Bool {
        (zustellung.flatMap { try? JSONDecoder().decode(Zustellung.self, from: $0) } ?? Zustellung()).istRuhe(minuten: minuten)
    }

    var body: some View {
        Section {
            UhrzeitWahl("Uhrzeit", minuten: $minuten)
                .accessibilityIdentifier("erinnerungszeit")
        } header: {
            Text("Tägliche Erinnerung")
        } footer: {
            Text("Höchstens eine Mitteilung am Tag mit allen fälligen Arbeiten. Ist nichts fällig, kommt keine." + (inRuhezeit ? " Diese Uhrzeit liegt in der Ruhezeit, die Erinnerung kommt ohne Ton." : ""))
        }
    }
}
