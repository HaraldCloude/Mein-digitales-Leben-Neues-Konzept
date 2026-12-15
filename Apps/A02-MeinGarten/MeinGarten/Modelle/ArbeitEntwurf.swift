// Mein Garten – Entwurf für die Eingabe einer Gartenarbeit, Etappe MG2.

import Foundation
import LifeTime

/// Wofür eine Arbeit gilt.
enum Zuordnung: Hashable {
    /// Keine Zuordnung, gilt für alle Gärten.
    case ueberall
    case garten(UUID)
    case bereich(UUID)
    case beet(UUID)
    case pflanze(UUID)
}

struct ArbeitEntwurf: Equatable {
    enum Rhythmus: String, CaseIterable, Identifiable {
        case einmalig, tage, wochen, wochentage, jaehrlich

        var id: String { rawValue }

        var bezeichnung: String {
            switch self {
            case .einmalig: "Einmalig"
            case .tage: "Alle … Tage"
            case .wochen: "Alle … Wochen"
            case .wochentage: "An Wochentagen"
            case .jaehrlich: "Jedes Jahr"
            }
        }
    }

    var titel = ""
    var art = ArbeitsArt.giessen
    var zuordnung = Zuordnung.ueberall
    var faelligAm = Date()
    var rhythmus = Rhythmus.einmalig
    var abstand = 3
    var wochentage: Set<Int> = []
    var erinnern = true

    init(zuordnung: Zuordnung = .ueberall) { self.zuordnung = zuordnung }

    init(_ arbeit: Gartenarbeit) {
        titel = arbeit.titel
        art = arbeit.arbeitsArt
        if let pflanze = arbeit.pflanze { zuordnung = .pflanze(pflanze.kennung) }
        else if let beet = arbeit.beet { zuordnung = .beet(beet.kennung) }
        else if let bereich = arbeit.bereich { zuordnung = .bereich(bereich.kennung) }
        else if let garten = arbeit.garten { zuordnung = .garten(garten.kennung) }
        faelligAm = arbeit.faelligAm
        erinnern = arbeit.erinnern
        switch arbeit.rhythmus {
        case .einmalig: rhythmus = .einmalig
        case .tage(let n): (rhythmus, abstand) = (.tage, n)
        case .wochen(let n): (rhythmus, abstand) = (.wochen, n)
        case .wochentage(let tage): (rhythmus, wochentage) = (.wochentage, tage)
        case .jaehrlich: rhythmus = .jaehrlich
        case .monate: rhythmus = .einmalig          // bietet Mein Garten nicht an
        }
    }

    var wiederholung: Wiederholung {
        switch rhythmus {
        case .einmalig: .einmalig
        case .tage: .tage(abstand)
        case .wochen: .wochen(abstand)
        case .wochentage: .wochentage(wochentage)
        case .jaehrlich: .jaehrlich
        }
    }

    /// Ohne eigenen Titel zählt die Art („Gießen“); nur „Sonstiges“ braucht einen.
    var endgueltigerTitel: String {
        let eigener = titel.trimmingCharacters(in: .whitespacesAndNewlines)
        return eigener.isEmpty && art != .sonstiges ? art.bezeichnung : eigener
    }

    var gueltig: Bool { !endgueltigerTitel.isEmpty && (rhythmus != .wochentage || !wochentage.isEmpty) }

    @MainActor func uebertragen(auf arbeit: Gartenarbeit, dienst: GartenDienst) throws {
        arbeit.titel = endgueltigerTitel
        arbeit.art = art.rawValue
        arbeit.faelligAm = dienst.zeit.ersterTermin(wiederholung, ab: faelligAm)
        arbeit.wiederholung = wiederholung.rawValue
        arbeit.erinnern = erinnern
        (arbeit.garten, arbeit.bereich, arbeit.beet, arbeit.pflanze) = (nil, nil, nil, nil)
        switch zuordnung {
        case .ueberall: break
        case .garten(let k): arbeit.garten = try dienst.gaerten().first { $0.kennung == k }
        case .bereich(let k): arbeit.bereich = try dienst.bereiche().first { $0.kennung == k }
        case .beet(let k): arbeit.beet = try dienst.beete().first { $0.kennung == k }
        case .pflanze(let k): arbeit.pflanze = try dienst.pflanzen().first { $0.kennung == k }
        }
    }
}
