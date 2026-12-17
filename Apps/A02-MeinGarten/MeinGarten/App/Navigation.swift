// Mein Garten – Bereiche und Sprungziele (Konzept Abschnitt 2).
// „Ernte“ (Ernten und Gartenbestand) seit Etappe MG7.

import Foundation
import LifeConnect
import Observation
import SwiftUI

/// Die Bereiche von Mein Garten, in der Reihenfolge der Tab-Leiste.
enum Bereich: String, CaseIterable, Identifiable, Sendable {
    case arbeiten, garten, pflanzen, ernte, einstellungen

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .arbeiten: "Arbeiten"
        case .garten: "Garten"
        case .pflanzen: "Pflanzen"
        case .ernte: "Ernte"
        case .einstellungen: "Einstellungen"
        }
    }

    /// Tastenkürzel ⌘1, ⌘2 … in der Reihenfolge der Bereiche (NAVIGATION.md 1).
    var taste: KeyEquivalent { KeyEquivalent(Character(String((Bereich.allCases.firstIndex(of: self) ?? 0) + 1))) }

    var symbol: String {
        switch self {
        case .arbeiten: "checklist"
        case .garten: "map"
        case .pflanzen: "leaf.fill"
        case .ernte: "basket.fill"
        case .einstellungen: "gear"
        }
    }

    /// Bereich zu einer App-Adresse, z. B. `meingarten://pflanzen`.
    /// Unbekannte oder fremde Adressen öffnen den ersten Bereich, nie einen Fehler.
    static func aus(_ url: URL) -> Bereich {
        Sprungziel.aus(url, fuer: .meinGarten).flatMap { Bereich(rawValue: $0.bereich) } ?? .arbeiten
    }
}

@MainActor
@Observable
final class Navigation {
    var bereich: Bereich = .arbeiten
    /// Wird beim Öffnen der App und um Mitternacht erneuert, damit „Heute“ stimmt.
    var jetzt = Date()
    /// Aus Mein Wetter; wird beim Öffnen der App gelesen.
    var wetter = GartenWetter.keinZugang

    func oeffne(_ url: URL) {
        bereich = Bereich.aus(url)
    }
}

/// Eine Seite innerhalb eines Bereichs. Gemerkt wird nur die Kennung: Ist der Eintrag gelöscht oder durch eine
/// Sicherung ersetzt, zeigt die Seite einen Hinweis statt alter Daten.
enum Ziel: Hashable {
    case garten(UUID)
    case bereich(UUID)
    case archiv
    case vorlagen
    case beet(UUID)
    case pflanze(UUID)
    case steckbrief(String)
    case arbeit(UUID)
    case ernte(UUID)
    case lager(UUID)
    case verlauf
    case anbau
    case anbauEintrag(UUID)
    case beetAnbau(UUID)
    case anzucht(UUID)
    case arbeitsvorlagen
    case arbeitsvorlage(String)
    case vertretung
    case erledigung(UUID)
    case wasserBoden
    case beetBoden(UUID)
    case kompost(UUID)
    case gartenplan(UUID)
    case pflanzplan(UUID)
    case stauden
    case standortpruefung
    case mischung(UUID)
    case gesundheit
    case fall(UUID)
    case tagebuch
    case eintrag(UUID)
    case papierkorb
}

extension View {
    func gartenZiele() -> some View {
        navigationDestination(for: Ziel.self) { ziel in
            switch ziel {
            case .garten(let kennung): GartenSeite(kennung: kennung)
            case .bereich(let kennung): BereichSeite(kennung: kennung)
            case .archiv: ArchivSeite()
            case .vorlagen: VorlagenSeite()
            case .beet(let kennung): BeetSeite(kennung: kennung)
            case .pflanze(let kennung): PflanzeSeite(kennung: kennung)
            case .steckbrief(let id): SteckbriefSeite(id: id)
            case .arbeit(let kennung): ArbeitSeite(kennung: kennung)
            case .ernte(let kennung): ErnteSeite(kennung: kennung)
            case .lager(let kennung): LagerSeite(kennung: kennung)
            case .verlauf: VerlaufSeite()
            case .anbau: AnbauAnsicht()
            case .anbauEintrag(let kennung): AnbauSeite(kennung: kennung)
            case .beetAnbau(let kennung): BeetAnbauSeite(kennung: kennung)
            case .anzucht(let kennung): AnzuchtSeite(kennung: kennung)
            case .arbeitsvorlagen: ArbeitsvorlagenAnsicht()
            case .arbeitsvorlage(let id): ArbeitsvorlageSeite(id: id)
            case .vertretung: VertretungAnsicht()
            case .erledigung(let kennung): ErledigungSeite(kennung: kennung)
            case .wasserBoden: WasserBodenAnsicht()
            case .beetBoden(let kennung): BeetBodenSeite(kennung: kennung)
            case .kompost(let kennung): KompostSeite(kennung: kennung)
            case .gartenplan(let kennung): GartenplanSeite(kennung: kennung)
            case .pflanzplan(let kennung): PflanzplanSeite(kennung: kennung)
            case .stauden: StaudenAnsicht()
            case .standortpruefung: StandortpruefungSeite()
            case .mischung(let kennung): MischungSeite(kennung: kennung)
            case .gesundheit: GesundheitAnsicht()
            case .fall(let kennung): FallSeite(kennung: kennung)
            case .tagebuch: TagebuchAnsicht()
            case .eintrag(let kennung): EintragSeite(kennung: kennung)
            case .papierkorb: PapierkorbSeite()
            }
        }
    }
}

extension SearchFieldPlacement {
    /// Auf dem iPhone steht das Suchfeld gleich unter dem Titel und nicht erst nach dem Herunterziehen.
    @MainActor static var immerSichtbar: SearchFieldPlacement {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .phone ? .navigationBarDrawer(displayMode: .always) : .automatic
        #else
        .automatic
        #endif
    }
}
