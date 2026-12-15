// Mein Leben – Eingabe einer Wiederholung, gemeinsam für Aufgaben (ML2) und Termine (ML3).

import LifeTime

struct Rhythmuswahl: Equatable {
    enum Rhythmus: String, CaseIterable, Identifiable {
        case einmalig, tage, wochen, wochentage, monate, jaehrlich

        var id: String { rawValue }

        var bezeichnung: String {
            switch self {
            case .einmalig: "Einmalig"
            case .tage: "Alle … Tage"
            case .wochen: "Alle … Wochen"
            case .wochentage: "An Wochentagen"
            case .monate: "Alle … Monate"
            case .jaehrlich: "Jedes Jahr"
            }
        }

        /// Größter wählbarer Abstand; `nil`, wenn es keinen gibt.
        var hoechsterAbstand: Int? {
            switch self {
            case .tage: 365
            case .wochen: 52
            case .monate: 24
            case .einmalig, .wochentage, .jaehrlich: nil
            }
        }
    }

    var rhythmus = Rhythmus.einmalig
    var abstand = 1
    var wochentage: Set<Int> = []

    var gueltig: Bool { rhythmus != .wochentage || !wochentage.isEmpty }

    var wiederholung: Wiederholung {
        get {
            switch rhythmus {
            case .einmalig: .einmalig
            case .tage: .tage(abstand)
            case .wochen: .wochen(abstand)
            case .wochentage: .wochentage(wochentage)
            case .monate: .monate(abstand)
            case .jaehrlich: .jaehrlich
            }
        }
        set {
            switch newValue {
            case .einmalig: rhythmus = .einmalig
            case .tage(let n): (rhythmus, abstand) = (.tage, n)
            case .wochen(let n): (rhythmus, abstand) = (.wochen, n)
            case .wochentage(let tage): (rhythmus, wochentage) = (.wochentage, tage)
            case .monate(let n): (rhythmus, abstand) = (.monate, n)
            case .jaehrlich: rhythmus = .jaehrlich
            }
        }
    }
}
