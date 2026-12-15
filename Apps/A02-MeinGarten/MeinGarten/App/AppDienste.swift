// Mein Garten – Mitteilungen und Einstellungen der App, Etappe MG2. Oberflächen-Tests bekommen eigene, leere.

import Foundation
import LifeBackup
import LifeConnect
import LifeNotify

@MainActor
struct AppDienste {
    let mitteilungen: any Mitteilungsdienst
    let speicher: UserDefaults

    var einstellungen: MitteilungsEinstellungen { MitteilungsEinstellungen(speicher: speicher) }
    var sicherungsStand: SicherungsStand { SicherungsStand(speicher: speicher) }

    static func echt(beimAntippen: @escaping @MainActor @Sendable (URL) -> Void) -> AppDienste {
        AppDienste(mitteilungen: AppleMitteilungen(beimAntippen: beimAntippen), speicher: .standard)
    }

    static func test() -> AppDienste {
        AppDienste(mitteilungen: TestMitteilungen(),
                   speicher: UserDefaults(suiteName: "Oberflaechentest-\(ProcessInfo.processInfo.processIdentifier)")!)
    }

    /// Plant die Erinnerungen neu. Beim ersten Mal fragt das System nach der Erlaubnis.
    func planen(_ plan: [GeplanteMitteilung]) async {
        if !plan.isEmpty, await mitteilungen.erlaubnis() == .nichtGefragt { _ = await mitteilungen.erlaubnisAnfragen() }
        await mitteilungen.planen(plan, gruppe: Erinnerungsplan.gruppe)
    }

    /// Erinnert an eine Sicherung, wenn die letzte älter als 30 Tage ist (D027).
    func sicherungPruefen() async {
        guard einstellungen.eingeschaltet, await mitteilungen.erlaubnis() == .erteilt,
              let erinnerung = einstellungen.sicherungsErinnerung(
                  appName: AppKennung.meinGarten.name, letzteSicherung: sicherungsStand.letzteSicherung,
                  sprungziel: Sprungziel(app: .meinGarten, bereich: Bereich.einstellungen.rawValue).adresse)
        else { return }
        await mitteilungen.senden(erinnerung)
    }
}

/// Schlüssel der Einstellungen, die sich auf den Erinnerungsplan auswirken.
enum Einstellung {
    /// Derselbe Schlüssel wie in LifeNotify (MitteilungsEinstellungen).
    static let mitteilungen = "LifeNotify.eingeschaltet"
    /// Minuten seit Mitternacht; anfangs 8 Uhr.
    static let erinnerungsZeit = "MeinGarten.erinnerungsZeit"
    static let erinnerungsZeitAnfangs = 8 * 60
}
