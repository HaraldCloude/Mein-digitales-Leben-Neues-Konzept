// xcode: set sdk=iOS

// Mein Wetter – steckt die Dienste zusammen (echte oder Beispieldaten).

import Foundation
import LifeAI
import LifeBackup
import LifeConnect
import LifeNotify
import LifeSettings

@MainActor
final class AppDienste {
    let wetter: any Wetteranbieter
    let warnungen: any Warnungsanbieter
    let ortssuche: any Ortssuche
    let standort: any Standortanbieter
    let ablage: any Austauschablage
    let mitteilungen: any Mitteilungsdienst
    let einstellungen: MitteilungsEinstellungen
    let sicherungsStand: SicherungsStand
    /// Reihenfolge und Sichtbarkeit der Wetter-Kacheln.
    let kacheln: KachelEinstellungen
    /// Pollenflug und Luftqualität (Etappe W2).
    let umwelt: UmweltDienst
    /// Werte der letzten Tage für Garten-Orte (Etappe W3).
    let garten: GartenDienst
    /// Sportarten mit Grenzwerten und eigene Schwellen (Etappe W3).
    let sport: SportEinstellungen
    let schwellen: SchwellenEinstellungen
    /// Eigenes Wetterarchiv (Etappe W4).
    let archiv: ArchivDienst
    /// Letztes Reiseziel (Etappe W6).
    let reise: ReiseEinstellungen
    /// Routenwetter (Etappe W6).
    let route: RoutenDienst
    /// KI-Wetterassistent (Etappe W8): sendet nur nach Vorschau und Bestätigung.
    let ki: KIAssistent
    /// App mit Face ID oder Gerätecode sperren (Etappe GD1).
    let sperre: AppSperre

    init(wetter: any Wetteranbieter, warnungen: any Warnungsanbieter,
         ortssuche: any Ortssuche, standort: any Standortanbieter, ablage: any Austauschablage,
         mitteilungen: any Mitteilungsdienst, einstellungen: MitteilungsEinstellungen,
         sicherungsStand: SicherungsStand = SicherungsStand(),
         kacheln: KachelEinstellungen = KachelEinstellungen(speicher: .standard),
         umwelt: UmweltDienst? = nil,
         sport: SportEinstellungen = SportEinstellungen(speicher: .standard),
         schwellen: SchwellenEinstellungen = SchwellenEinstellungen(speicher: .standard),
         archiv: (any Archivanbieter)? = nil,
         reise: ReiseEinstellungen = ReiseEinstellungen(speicher: .standard),
         routen: (any Routenanbieter)? = nil,
         ki: KIAssistent? = nil, sperre: AppSperre = AppSperre()) {
        self.wetter = wetter
        self.sperre = sperre
        self.warnungen = warnungen
        self.ortssuche = ortssuche
        self.standort = standort
        self.ablage = ablage
        self.mitteilungen = mitteilungen
        self.einstellungen = einstellungen
        self.sicherungsStand = sicherungsStand
        self.kacheln = kacheln
        self.umwelt = umwelt ?? UmweltDienst(pollen: BeispielPollen(), luft: BeispielLuft(),
                                             quellen: QuellenEinstellungen(speicher: .standard))
        self.garten = GartenDienst(anbieter: wetter)
        self.sport = sport
        self.schwellen = schwellen
        self.archiv = ArchivDienst(anbieter: archiv ?? BeispielAnbieter())
        self.reise = reise
        self.route = RoutenDienst(routen: routen ?? BeispielRoute(), wetter: wetter, quellen: self.umwelt.quellen)
        self.ki = ki ?? BeispielKI.assistent(speicher: .standard)
    }

    /// Monatslimit für alle KI-Dienste und alle Geräte zusammen (Vorgabe von Harald, D097, D098).
    static let kiLimitEuro = 10

    /// Echte Dienste: Bright Sky, Apple-Ortssuche, Core Location, Apple-Mitteilungen.
    /// - Parameter beimAntippen: öffnet das Sprungziel einer angetippten Mitteilung.
    static func echt(beimAntippen: @escaping @MainActor @Sendable (URL) -> Void) -> AppDienste {
        let brightSky = BrightSkyAnbieter()
        let quellen = QuellenEinstellungen(speicher: .standard)
        // Orte ohne nahe DWD-Station (z. B. im Ausland): Open-Meteo, wenn in den Einstellungen erlaubt (W6).
        let wetter = WeltweiterWetteranbieter(haupt: brightSky, ersatz: OpenMeteoWetterAnbieter(),
                                              ersatzErlaubt: { await quellen.weltweitAn })
        return AppDienste(wetter: wetter, warnungen: brightSky, ortssuche: AppleOrtssuche(), standort: AppleStandort(),
                          ablage: OrdnerAblage.appGruppe(), mitteilungen: AppleMitteilungen(beimAntippen: beimAntippen),
                          einstellungen: MitteilungsEinstellungen(),
                          umwelt: UmweltDienst(pollen: DWDPollenAnbieter(), luft: OpenMeteoLuftAnbieter(), modelle: OpenMeteoModellAnbieter(),
                                               radar: BrightSkyRadarAnbieter(), warnkachel: { DWDWarnkarte.kachel(x: $0, y: $1, z: $2) },
                                               reise: OpenMeteoReiseAnbieter(), polarlicht: NOAAPolarlichtAnbieter(), quellen: quellen),
                          archiv: brightSky, routen: AppleRoutenanbieter(),
                          ki: KIAssistent(anbieter: OnlineKI(),
                                          schluessel: AppleSchluesselbund(app: "io.github.haraldcloude.meinwetter"),
                                          verbrauch: KIVerbrauch(limitEuro: kiLimitEuro, datei: KIVerbrauch.standardDatei, abgleich: ICloudAbgleich()),
                                          speicher: .standard))
    }

    /// Erfundene Daten, kein Internet, kein Standort (Vorschauen, Oberflächen-Tests).
    static func beispiel() -> AppDienste {
        AppDienste(wetter: BeispielAnbieter(), warnungen: BeispielAnbieter(),
                   ortssuche: BeispielOrtssuche(), standort: KeinStandort(),
                   ablage: OrdnerAblage(ordner: nil), mitteilungen: TestMitteilungen(),
                   einstellungen: MitteilungsEinstellungen(speicher: testSpeicher),
                   sicherungsStand: SicherungsStand(speicher: testSpeicher),
                   kacheln: KachelEinstellungen(speicher: testSpeicher),
                   umwelt: UmweltDienst(pollen: BeispielPollen(), luft: BeispielLuft(),
                                        quellen: QuellenEinstellungen(speicher: testSpeicher)),
                   sport: SportEinstellungen(speicher: testSpeicher),
                   schwellen: SchwellenEinstellungen(speicher: testSpeicher),
                   reise: ReiseEinstellungen(speicher: testSpeicher),
                   ki: BeispielKI.assistent(speicher: testSpeicher),
                   sperre: .test(speicher: testSpeicher, gesperrt: ProcessInfo.processInfo.arguments.contains("-Gesperrt")))
    }

    /// Leerer Einstellungsspeicher nur für diesen Lauf.
    private static var testSpeicher: UserDefaults {
        UserDefaults(suiteName: "Oberflaechentest-\(ProcessInfo.processInfo.processIdentifier)")!
    }
}
