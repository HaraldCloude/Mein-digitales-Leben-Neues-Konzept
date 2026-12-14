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
        for ort in OrteDienst(kontext: kontext).orteZumWischen() {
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
        return gemeldet.count
    }

    /// Erinnert an eine Sicherung, wenn die letzte älter als 30 Tage ist (D027).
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
            sprungziel: Sprungziel(app: .meinWetter, bereich: Bereich.warnungen.rawValue).adresse)
    }
}
