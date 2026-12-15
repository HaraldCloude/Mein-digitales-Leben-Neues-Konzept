// Mein Wetter – meldet neue DWD-Warnungen (D033, PACKAGES.md 6), Phase P11.
//
// - Läuft beim Öffnen der App und bei Apples Hintergrundaktualisierung (nur iPhone/iPad; wann, entscheidet Apple).
// - Je Warnung nur eine Mitteilung (LifeNotify merkt sich die Kennungen).
// - Mitteilungen lassen sich in den Einstellungen ausschalten.
// - Zusätzlich gehen die Warnungen als „Mitteilung“ in die Austauschablage für die Kachel „Nachrichten“ in Mein Leben.

import Foundation
import LifeConnect
import LifeNotify
import LifeTime
import SwiftData

@MainActor
enum WarnungsMelder {
    static let hintergrundKennung = "io.github.haraldcloude.meinwetter.warnungen"

    /// Lädt die Warnungen aller Orte (30-Minuten-Regel wie sonst) und meldet neue.
    /// - Returns: Anzahl der neu gemeldeten Warnungen.
    @discardableResult
    static func pruefen(kontext: ModelContext, dienste: AppDienste, jetzt: Date = Date()) async -> Int {
        let dienst = WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext, jetzt: { jetzt })
        var gefunden: [(ort: String, warnung: Warnung)] = []
        let orte = OrteDienst(kontext: kontext).orteZumWischen()
        for ort in orte {
            let abfrage = Ortsabfrage(ort)
            guard let lage = try? await dienst.warnungen(abfrage, erzwingen: false) else { continue }
            gefunden += lage.warnungen.map { (abfrage.name, $0) }
        }
        Austausch.meldeWarnungen(gefunden, ablage: dienste.ablage, jetzt: jetzt)

        guard dienste.einstellungen.eingeschaltet else { return 0 }
        let neu = Set(dienste.einstellungen.neu(gefunden.map(\.warnung.kennung)))
        var gemeldet = Set<String>()
        for (ort, warnung) in gefunden where neu.contains(warnung.kennung) && gemeldet.insert(warnung.kennung).inserted {
            await dienste.mitteilungen.senden(mitteilung(warnung, ort: ort, jetzt: jetzt))
        }

        // Eigene Schwellen (Etappe W3): aus der Vorhersage, keine amtliche Warnung.
        var schwellen: [LokaleMitteilung] = []
        for ort in orte where !dienste.schwellen.fuer(ort: ort.kennung).isEmpty {
            let abfrage = Ortsabfrage(ort)
            guard let wetter = try? await dienst.wetter(abfrage, erzwingen: false) else { continue }
            for schwelle in dienste.schwellen.fuer(ort: ort.kennung) {
                guard let treffer = Schwellenpruefung.pruefen(schwelle, stunden: wetter.vorhersage.stunden,
                                                              jetzt: jetzt, kalender: .current) else { continue }
                schwellen.append(mitteilung(treffer, ort: abfrage.name, ortKennung: ort.kennung, jetzt: jetzt))
            }
        }
        let neueSchwellen = Set(dienste.einstellungen.neu(schwellen.map(\.kennung)))
        for mitteilung in schwellen where neueSchwellen.contains(mitteilung.kennung) {
            await dienste.mitteilungen.senden(mitteilung)
        }
        return gemeldet.count + neueSchwellen.count
    }

    static func mitteilung(_ treffer: Schwellenpruefung.Treffer, ort: String, ortKennung: UUID, jetzt: Date) -> LokaleMitteilung {
        let wann = treffer.schwelle.art == .regen
            ? Zeitangaben().tag(treffer.tag, jetzt: jetzt)
            : Zeitangaben().tag(treffer.zeitpunkt, jetzt: jetzt) + ", " + Anzeige.uhrzeit(treffer.zeitpunkt) + " Uhr"
        return LokaleMitteilung(
            kennung: "\(treffer.id)-\(ortKennung.uuidString)",
            appName: AppKennung.meinWetter.name,
            titel: "\(treffer.schwelle.titel) – \(ort)",
            text: "Vorhersage: \(treffer.wertText) (\(wann)).\n\(Schwellenpruefung.hinweis)",
            sprungziel: Sprungziel(app: .meinWetter, bereich: Bereich.warnungen.rawValue).adresse)
    }

    /// Erinnert an eine Sicherung, wenn die letzte länger her ist als eingestellt (D027, GD1).
    static func sicherungPruefen(dienste: AppDienste, jetzt: Date = Date()) async {
        guard dienste.einstellungen.eingeschaltet,
              let erinnerung = dienste.einstellungen.sicherungsErinnerung(
                  appName: AppKennung.meinWetter.name, letzteSicherung: dienste.sicherungsStand.letzteSicherung,
                  sprungziel: Sprungziel(app: .meinWetter, bereich: Bereich.einstellungen.rawValue).adresse, jetzt: jetzt)
        else { return }
        await dienste.mitteilungen.senden(erinnerung)
    }

    static func mitteilung(_ warnung: Warnung, ort: String, jetzt: Date) -> LokaleMitteilung {
        let zeitraum = Zeitangaben().zeitraum(von: warnung.gueltigVon, bis: warnung.gueltigBis, jetzt: jetzt)
        return LokaleMitteilung(
            kennung: "warnung-\(warnung.kennung)",
            appName: AppKennung.meinWetter.name,
            titel: "\(warnung.art) – \(ort)",
            text: [warnung.ueberschrift, zeitraum].compactMap { $0 }.joined(separator: "\n"),
            sprungziel: Sprungziel(app: .meinWetter, bereich: Bereich.warnungen.rawValue).adresse,
            wichtig: warnung.stufe >= .schwer)      // Unwetter und extremes Unwetter
    }
}
