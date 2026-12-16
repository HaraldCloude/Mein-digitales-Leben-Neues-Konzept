// Mein Garten – Einheiten und Mengen für Ernte und Gartenbestand, Etappe MG7.
// Zusammengezählt wird nur, was sich sicher umrechnen lässt: g mit kg und ml mit l. Stück und kg bleiben getrennt.

import Foundation

enum Mengeneinheit: String, CaseIterable, Identifiable, Codable, Sendable {
    case kilogramm, gramm, liter, milliliter, stueck, bund, packung, sack, korn, meter

    var id: String { rawValue }

    static let fuerErnte: [Mengeneinheit] = [.kilogramm, .gramm, .stueck, .bund, .liter]

    private var einzahl: String {
        switch self {
        case .kilogramm: "kg"
        case .gramm: "g"
        case .liter: "l"
        case .milliliter: "ml"
        case .stueck: "Stück"
        case .bund: "Bund"
        case .packung: "Packung"
        case .sack: "Sack"
        case .korn: "Korn"
        case .meter: "m"
        }
    }

    private var mehrzahl: String {
        switch self {
        case .packung: "Packungen"
        case .sack: "Säcke"
        case .korn: "Körner"
        default: einzahl
        }
    }

    /// Für die Auswahl.
    var bezeichnung: String {
        switch self {
        case .kilogramm: "Kilogramm"
        case .gramm: "Gramm"
        case .liter: "Liter"
        case .milliliter: "Milliliter"
        case .meter: "Meter"
        default: mehrzahl
        }
    }

    /// „1 Packung“, „2,5 kg“
    func text(_ menge: Double) -> String { "\(Zahleneingabe.text(menge)) \(menge == 1 ? einzahl : mehrzahl)" }

    /// Einheit, in der zusammengezählt wird, und der Faktor dorthin.
    fileprivate var basis: (einheit: Mengeneinheit, faktor: Double) {
        switch self {
        case .gramm: (.kilogramm, 0.001)
        case .milliliter: (.liter, 0.001)
        default: (self, 1)
        }
    }

    fileprivate var kleiner: Mengeneinheit? {
        switch self {
        case .kilogramm: .gramm
        case .liter: .milliliter
        default: nil
        }
    }
}

enum Menge {
    static let hoechstens = 999_999.0

    /// Zwei Nachkommastellen, damit sich beim Rechnen keine Reste ansammeln.
    static func runden(_ zahl: Double) -> Double { (zahl * 100).rounded() / 100 }

    /// - Parameter null: Auch 0 ist erlaubt.
    static func lesen(_ text: String, null: Bool = false) -> Double? {
        guard let zahl = Zahleneingabe.lesen(text).map(runden), zahl <= hoechstens, null ? zahl >= 0 : zahl > 0 else { return nil }
        return zahl
    }
}

/// Summe mit getrennten Einheiten.
struct Mengensumme: Equatable {
    private var werte: [Mengeneinheit: Double] = [:]

    mutating func addieren(_ menge: Double, _ einheit: Mengeneinheit) {
        guard menge > 0 else { return }
        werte[einheit.basis.einheit, default: 0] += menge * einheit.basis.faktor
    }

    var leer: Bool { werte.isEmpty }

    /// „3,5 kg · 12 Stück“; unter 1 kg in Gramm.
    var text: String {
        Mengeneinheit.allCases.compactMap { einheit in
            werte[einheit].map { wert in
                if let klein = einheit.kleiner, wert < 0.9999 { klein.text(Menge.runden(wert * 1000)) } else { einheit.text(Menge.runden(wert)) }
            }
        }.joined(separator: " · ")
    }
}
