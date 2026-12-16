// Mein Garten – Mitteilungen und Einstellungen der App, Etappe MG2. Oberflächen-Tests bekommen eigene, leere.

import Foundation
import LifeBackup
import LifeConnect
import LifeNotify
import LifeSettings

@MainActor
struct AppDienste {
    let mitteilungen: any Mitteilungsdienst
    let speicher: UserDefaults
    let ablage: any Austauschablage
    let sperre: AppSperre
    let pflanzenauskunft: any Pflanzenauskunft
    let bestimmung: Bestimmungszugang

    var einstellungen: MitteilungsEinstellungen { MitteilungsEinstellungen(speicher: speicher) }
    var sicherungsStand: SicherungsStand { SicherungsStand(speicher: speicher) }

    static func echt(beimAntippen: @escaping @MainActor @Sendable (URL) -> Void) -> AppDienste {
        AppDienste(mitteilungen: AppleMitteilungen(beimAntippen: beimAntippen), speicher: .standard,
                   ablage: OrdnerAblage.appGruppe(), sperre: AppSperre(), pflanzenauskunft: WikipediaPflanzenauskunft(),
                   bestimmung: .echt())
    }

    /// - Parameters:
    ///   - beispiel: Legt erfundenes Gartenwetter in die Ablage.
    ///   - gesperrt: Die App startet gesperrt.
    static func test(beispiel: Bool = false, gesperrt: Bool = false) -> AppDienste {
        let ablage = OrdnerAblage(ordner: FileManager.default.temporaryDirectory
            .appending(path: "Austausch-\(UUID().uuidString)", directoryHint: .isDirectory))
        if beispiel {
            var wetter = Meldungen(app: .meinWetter, geschriebenAm: Date())
            wetter.garten = [GartenKurzinfo(ort: "Musterstadt", giessenLiter: 10, begruendung: "Es verdunstet mehr Wasser, als Regen fällt.",
                                            frost: "Frost bis −2°", stand: Date())]
            try? ablage.schreiben(wetter)
        }
        let speicher = UserDefaults(suiteName: "Oberflaechentest-\(ProcessInfo.processInfo.processIdentifier)")!
        return AppDienste(mitteilungen: TestMitteilungen(), speicher: speicher, ablage: ablage,
                          sperre: .test(speicher: speicher, gesperrt: gesperrt), pflanzenauskunft: Testauskunft(),
                          bestimmung: .test())
    }

    /// Ohne Internet, mit erfundenem Artikel.
    private struct Testauskunft: Pflanzenauskunft {
        func suchen(_ name: String) async throws(WetterFehler) -> [Pflanzentreffer] {
            [Pflanzentreffer(titel: "Musterkresse", botanisch: "Exemplum majus", wikidata: "Q0")]
        }
        func artikel(_ treffer: Pflanzentreffer) async throws(WetterFehler) -> Pflanzenartikel {
            Pflanzenartikel(titel: treffer.titel, stand: 1, text: """
                Die Musterkresse (Exemplum majus) ist eine Pflanzenart aus der Familie der Kreuzblütler (Brassicaceae).
                Sie wächst als einjährige krautige Pflanze und erreicht Wuchshöhen von 30 bis 80 Zentimetern.
                Die Blütezeit reicht von Juli bis Oktober.
                """)
        }
    }

    /// Plant die Erinnerungen neu. Beim ersten Mal fragt das System nach der Erlaubnis.
    func planen(_ plan: [GeplanteMitteilung]) async {
        if !plan.isEmpty, await mitteilungen.erlaubnis() == .nichtGefragt { _ = await mitteilungen.erlaubnisAnfragen() }
        await mitteilungen.planen(plan, gruppe: Erinnerungsplan.gruppe)
    }

    /// Erinnert an eine Sicherung, wenn die letzte länger her ist als eingestellt (D027, GD1).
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
    /// Ruhezeit und Verbergen des Inhalts.
    static let zustellung = MitteilungsEinstellungen.zustellungSchluessel
    /// Minuten seit Mitternacht; anfangs 8 Uhr.
    static let erinnerungsZeit = "MeinGarten.erinnerungsZeit"
    static let erinnerungsZeitAnfangs = 8 * 60
}
