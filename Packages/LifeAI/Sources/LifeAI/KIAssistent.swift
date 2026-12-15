// LifeAI – gewählter Dienst, Schlüssel und Kostenlimit zusammen (D097).
// `fragen` wird nur nach Anzeige des Inhalts und Bestätigung durch die Person aufgerufen (D028).

import Foundation
import Observation

@MainActor
@Observable
public final class KIAssistent {
    public struct Ergebnis: Equatable, Sendable {
        public var antwort: KIAntwort
        public var dienst: KIDienst
        /// Millionstel Euro.
        public var kosten: Int
    }

    static let dienstSchluessel = "kiDienst"

    public var dienst: KIDienst { didSet { speicher.set(dienst.rawValue, forKey: Self.dienstSchluessel) } }
    public let verbrauch: KIVerbrauch
    /// Neu erreichte Warnschwelle; die Ansicht zeigt sie und setzt sie zurück.
    public var warnung: Int?
    public private(set) var laeuft = false
    /// Dienste mit hinterlegtem Schlüssel.
    public private(set) var eingerichtet: Set<KIDienst>

    @ObservationIgnored private let anbieter: any KIAnbieter
    @ObservationIgnored private let schluessel: any Schluesselspeicher
    @ObservationIgnored private let speicher: UserDefaults

    public init(anbieter: any KIAnbieter, schluessel: any Schluesselspeicher, verbrauch: KIVerbrauch, speicher: UserDefaults) {
        self.anbieter = anbieter
        self.schluessel = schluessel
        self.verbrauch = verbrauch
        self.speicher = speicher
        dienst = speicher.string(forKey: Self.dienstSchluessel).flatMap(KIDienst.init(rawValue:)) ?? .claude
        eingerichtet = Set(KIDienst.allCases.filter { schluessel.lesen($0) != nil })
    }

    /// Speichert oder entfernt (`nil`) einen Schlüssel.
    @discardableResult
    public func setzeSchluessel(_ wert: String?, fuer dienst: KIDienst) -> Bool {
        let sauber = wert?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let sauber, sauber.isEmpty || sauber.contains(where: { $0.isWhitespace || !$0.isASCII }) { return false }
        guard schluessel.setzen(sauber, fuer: dienst) else { return false }
        if sauber == nil { eingerichtet.remove(dienst) } else { eingerichtet.insert(dienst) }
        return true
    }

    /// - Parameter dienst: der Dienst, der in der Vorschau stand.
    public func fragen(_ frage: KIFrage, an dienst: KIDienst) async throws(KIFehler) -> Ergebnis {
        guard !laeuft else { throw .zuVieleAnfragen }
        guard let zugang = schluessel.lesen(dienst) else { throw .keinSchluessel }
        guard let posten = verbrauch.vormerken(frage.hoechstkosten(dienst), dienst: dienst) else { throw .limitErreicht }
        laeuft = true
        defer { laeuft = false }
        do {
            let antwort = try await anbieter.frage(frage, dienst: dienst, schluessel: zugang)
            let kosten = dienst.preis.mikroEuro(eingabeToken: antwort.eingabeToken, ausgabeToken: antwort.ausgabeToken)
            melde(verbrauch.abrechnen(posten, kosten: kosten))
            return Ergebnis(antwort: antwort, dienst: dienst, kosten: kosten)
        } catch {
            switch error {
            case .abgelehnt(let ein, let aus), .ohneText(let ein, let aus):
                melde(verbrauch.abrechnen(posten, kosten: dienst.preis.mikroEuro(eingabeToken: ein, ausgabeToken: aus)))
            case .ausgangUnklar:
                melde(verbrauch.abrechnen(posten, kosten: frage.hoechstkosten(dienst)))
            default:
                melde(verbrauch.abrechnen(posten, kosten: nil))
            }
            throw error
        }
    }

    private func melde(_ schwelle: Int?) {
        if let schwelle { warnung = schwelle }
    }
}
