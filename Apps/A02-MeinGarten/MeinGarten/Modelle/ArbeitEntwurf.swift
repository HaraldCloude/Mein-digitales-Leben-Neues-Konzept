// Mein Garten – Entwurf für die Eingabe einer Gartenarbeit, Etappe MG2.

import Foundation
import LifeTime

/// Wofür eine Arbeit gilt.
enum Zuordnung: Hashable {
    case garten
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
    var zuordnung = Zuordnung.garten
    var faelligAm = Date()
    var rhythmus = Rhythmus.einmalig
    var abstand = 3
    var wochentage: Set<Int> = []
    var erinnern = true

    init(zuordnung: Zuordnung = .garten) { self.zuordnung = zuordnung }

    init(_ arbeit: Gartenarbeit) {
        titel = arbeit.titel
        art = arbeit.arbeitsArt
        if let pflanze = arbeit.pflanze { zuordnung = .pflanze(pflanze.kennung) }
        else if let beet = arbeit.beet { zuordnung = .beet(beet.kennung) }
        faelligAm = arbeit.faelligAm
        erinnern = arbeit.erinnern
        switch arbeit.rhythmus {
        case .einmalig: rhythmus = .einmalig
        case .tage(let n): (rhythmus, abstand) = (.tage, n)
        case .wochen(let n): (rhythmus, abstand) = (.wochen, n)
        case .wochentage(let tage): (rhythmus, wochentage) = (.wochentage, tage)
        case .jaehrlich: rhythmus = .jaehrlich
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

    func uebertragen(auf arbeit: Gartenarbeit, beete: [Beet], pflanzen: [Pflanze], zeit: Zeitangaben) {
        arbeit.titel = endgueltigerTitel
        arbeit.art = art.rawValue
        arbeit.faelligAm = zeit.ersterTermin(wiederholung, ab: faelligAm)
        arbeit.wiederholung = wiederholung.rawValue
        arbeit.erinnern = erinnern
        switch zuordnung {
        case .garten: (arbeit.beet, arbeit.pflanze) = (nil, nil)
        case .beet(let k): (arbeit.beet, arbeit.pflanze) = (beete.first { $0.kennung == k }, nil)
        case .pflanze(let k): (arbeit.beet, arbeit.pflanze) = (nil, pflanzen.first { $0.kennung == k })
        }
    }
}
