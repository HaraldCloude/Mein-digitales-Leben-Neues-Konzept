// LifeAI – zählt die geschätzten Kosten je Monat, warnt bei 50, 80 und 90 % und sperrt am Limit (D097).
// Gespeichert werden nur Beträge und Anzahl, keine Fragen und Antworten.

import Foundation
import Observation

@MainActor
@Observable
public final class KIVerbrauch {
    public struct Monat: Codable, Equatable, Sendable {
        /// Millionstel Euro je Dienst (Schlüssel: `KIDienst.rawValue`).
        public var kosten: [String: Int] = [:]
        public var fragen: [String: Int] = [:]
        /// Höchste Warnschwelle, die schon gemeldet wurde.
        var gewarnt = 0

        public var summe: Int { kosten.values.reduce(0, +) }
    }

    /// Merkposten einer laufenden Frage.
    public struct Merkposten: Sendable {
        let monat: String
        let dienst: KIDienst
        let betrag: Int
    }

    public static let warnschwellen = [50, 80, 90]
    static let speicherSchluessel = "kiVerbrauch"

    /// Millionstel Euro je Monat, für beide Dienste zusammen.
    public let limit: Int
    /// Schlüssel „2026-12“.
    private var monate: [String: Monat]
    @ObservationIgnored private let speicher: UserDefaults
    @ObservationIgnored private let jetzt: () -> Date
    @ObservationIgnored private let kalender: Calendar

    public init(limitEuro: Int, speicher: UserDefaults, jetzt: @escaping () -> Date = { Date() }, kalender: Calendar = .current) {
        limit = limitEuro * 1_000_000
        self.speicher = speicher
        self.jetzt = jetzt
        self.kalender = kalender
        monate = speicher.data(forKey: Self.speicherSchluessel)
            .flatMap { try? JSONDecoder().decode([String: Monat].self, from: $0) } ?? [:]
    }

    public var aktuell: Monat { monate[monatsKennung] ?? Monat() }
    public var rest: Int { max(0, limit - aktuell.summe) }
    /// Verbrauch in Prozent des Limits, abgerundet.
    public var prozent: Int { limit > 0 ? aktuell.summe * 100 / limit : 100 }
    /// Frühere Monate, neuester zuerst.
    public var fruehere: [(kennung: String, monat: Monat)] {
        monate.filter { $0.key < monatsKennung }.sorted { $0.key > $1.key }.map { ($0.key, $0.value) }
    }

    private var monatsKennung: String {
        let teile = kalender.dateComponents([.year, .month], from: jetzt())
        return String(format: "%04d-%02d", teile.year ?? 0, teile.month ?? 0)
    }

    /// Merkt die Höchstkosten vor dem Senden vor; `nil`, wenn sie nicht mehr ins Limit passen.
    /// Bricht die App danach ab, bleibt der Betrag gezählt: lieber zu viel als zu wenig.
    public func vormerken(_ betrag: Int, dienst: KIDienst) -> Merkposten? {
        guard betrag <= rest else { return nil }
        let posten = Merkposten(monat: monatsKennung, dienst: dienst, betrag: betrag)
        aendern(posten.monat) {
            $0.kosten[dienst.rawValue, default: 0] += betrag
            $0.fragen[dienst.rawValue, default: 0] += 1
        }
        return posten
    }

    /// Ersetzt den Merkposten durch die wirklichen Kosten (`nil`: nichts berechnet, Frage zählt nicht).
    /// - Returns: neu erreichte Warnschwelle in Prozent.
    @discardableResult
    public func abrechnen(_ posten: Merkposten, kosten: Int?) -> Int? {
        var neu: Int?
        aendern(posten.monat) { monat in
            monat.kosten[posten.dienst.rawValue, default: 0] += (kosten ?? 0) - posten.betrag
            if kosten == nil { monat.fragen[posten.dienst.rawValue, default: 0] -= 1 }
            let erreicht = Self.warnschwellen.last { monat.summe >= limit / 100 * $0 } ?? 0
            if erreicht > monat.gewarnt {
                monat.gewarnt = erreicht
                neu = erreicht
            }
        }
        return neu
    }

    private func aendern(_ kennung: String, _ aenderung: (inout Monat) -> Void) {
        var monat = monate[kennung] ?? Monat()
        aenderung(&monat)
        monate[kennung] = monat
        // Ein Jahr Rückblick genügt.
        for alt in monate.keys.sorted().dropLast(13) { monate[alt] = nil }
        speicher.set(try? JSONEncoder().encode(monate), forKey: Self.speicherSchluessel)
    }
}
