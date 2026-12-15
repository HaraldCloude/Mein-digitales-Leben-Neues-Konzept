// LifeAI – zählt die Kosten je Monat über alle eigenen Geräte, warnt bei 50, 80 und 90 % und sperrt am Limit (D097, D098).
// Grundlage sind die Token, die der Dienst zu jeder Antwort meldet, mal Listenpreis.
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

        static func + (a: Monat, b: Monat) -> Monat {
            Monat(kosten: a.kosten.merging(b.kosten, uniquingKeysWith: +),
                  fragen: a.fragen.merging(b.fragen, uniquingKeysWith: +),
                  gewarnt: max(a.gewarnt, b.gewarnt))
        }
    }

    /// Merkposten einer laufenden Frage.
    public struct Merkposten: Sendable {
        let monat: String
        let dienst: KIDienst
        let betrag: Int
    }

    /// Eigener Stand dieses Geräts. Kennung und Beträge liegen in einer Datei, die nicht in Gerätesicherungen kommt:
    /// Ein neues Gerät bekommt so eine eigene Kennung und überschreibt nicht den Eintrag des alten.
    private struct Stand: Codable {
        var geraet = UUID().uuidString
        var monate: [String: Monat] = [:]
    }

    public static let warnschwellen = [50, 80, 90]

    /// Millionstel Euro je Monat, für beide Dienste und alle Geräte zusammen.
    public let limit: Int
    /// `false`: Die App hat keinen Zugang zur iCloud-Ablage, es zählt nur dieses Gerät.
    public private(set) var abgleichMoeglich: Bool
    /// Monate mit dem Schlüssel „2026-12“.
    private var eigene: Stand
    private var andere: [String: [String: Monat]] = [:]
    @ObservationIgnored private let datei: URL?
    @ObservationIgnored private let abgleich: any KIAbgleich
    @ObservationIgnored private let jetzt: () -> Date
    @ObservationIgnored private let kalender: Calendar

    /// - Parameter datei: Ablage auf diesem Gerät; `nil` nur für Tests und Vorschauen.
    public init(limitEuro: Int, datei: URL?, abgleich: any KIAbgleich,
                jetzt: @escaping () -> Date = { Date() }, kalender: Calendar = .current) {
        limit = limitEuro * 1_000_000
        self.datei = datei
        self.abgleich = abgleich
        self.jetzt = jetzt
        self.kalender = kalender
        eigene = datei.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Stand.self, from: $0) } ?? Stand()
        abgleichMoeglich = abgleich.anstossen()
        einlesen()
        abgleich.beobachten { [weak self] in self?.einlesen() }
    }

    /// Übliche Ablage der App auf diesem Gerät.
    public static var standardDatei: URL { .applicationSupportDirectory.appending(path: "KIVerbrauch.json") }

    /// Alle Geräte zusammen.
    public var aktuell: Monat { gesamt(monatsKennung) }
    /// Nur dieses Gerät.
    public var diesesGeraet: Monat { eigene.monate[monatsKennung] ?? Monat() }
    /// Geräte, auf denen in diesem Monat etwas gezählt wurde.
    public var geraete: Int {
        ([eigene.monate] + andere.values).count { ($0[monatsKennung]?.summe ?? 0) > 0 }
    }
    public var rest: Int { max(0, limit - aktuell.summe) }
    /// Verbrauch in Prozent des Limits, abgerundet.
    public var prozent: Int { limit > 0 ? aktuell.summe * 100 / limit : 100 }
    /// Frühere Monate, neuester zuerst.
    public var fruehere: [(kennung: String, monat: Monat)] {
        Set(([eigene.monate] + andere.values).flatMap(\.keys)).filter { $0 < monatsKennung }
            .sorted(by: >).map { ($0, gesamt($0)) }
    }

    private func gesamt(_ kennung: String) -> Monat {
        andere.values.reduce(eigene.monate[kennung] ?? Monat()) { $0 + ($1[kennung] ?? Monat()) }
    }

    private var monatsKennung: String {
        let teile = kalender.dateComponents([.year, .month], from: jetzt())
        return String(format: "%04d-%02d", teile.year ?? 0, teile.month ?? 0)
    }

    /// Beim Öffnen der App: Abgleich anstoßen und den neuesten Stand übernehmen.
    public func abgleichen() {
        abgleichMoeglich = abgleich.anstossen()
        einlesen()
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
    /// - Returns: neu erreichte Warnschwelle in Prozent, gemessen an allen Geräten.
    @discardableResult
    public func abrechnen(_ posten: Merkposten, kosten: Int?) -> Int? {
        let vorher = gesamt(posten.monat)
        let differenz = (kosten ?? 0) - posten.betrag
        let erreicht = Self.warnschwellen.last { vorher.summe + differenz >= limit / 100 * $0 } ?? 0
        let neu = erreicht > vorher.gewarnt ? erreicht : nil
        aendern(posten.monat) {
            $0.kosten[posten.dienst.rawValue, default: 0] += differenz
            if kosten == nil { $0.fragen[posten.dienst.rawValue, default: 0] -= 1 }
            if let neu { $0.gewarnt = neu }
        }
        return neu
    }

    private func aendern(_ kennung: String, _ aenderung: (inout Monat) -> Void) {
        aenderung(&eigene.monate[kennung, default: Monat()])
        // Ein Jahr Rückblick genügt.
        for alt in eigene.monate.keys.sorted().dropLast(13) { eigene.monate[alt] = nil }
        sichern()
        hochladen(abgleich.eintraege[eigene.geraet])
    }

    private func sichern() {
        guard var datei, let daten = try? JSONEncoder().encode(eigene) else { return }
        try? FileManager.default.createDirectory(at: datei.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? daten.write(to: datei, options: .atomic)
        var werte = URLResourceValues()
        werte.isExcludedFromBackup = true
        try? datei.setResourceValues(werte)
    }

    /// Übernimmt die Zahlen der anderen Geräte. Fehlt der eigene Eintrag in iCloud oder ist er veraltet, wird er erneuert.
    private func einlesen() {
        var eintraege = abgleich.eintraege
        let eigener = eintraege.removeValue(forKey: eigene.geraet)
        andere = eintraege.compactMapValues { try? JSONDecoder().decode([String: Monat].self, from: $0) }
        if !eigene.monate.isEmpty { hochladen(eigener) }
    }

    private func hochladen(_ vorhanden: Data?) {
        // Verglichen wird der Inhalt: Die Reihenfolge im JSON ist nicht festgelegt.
        if let vorhanden, (try? JSONDecoder().decode([String: Monat].self, from: vorhanden)) == eigene.monate { return }
        guard let daten = try? JSONEncoder().encode(eigene.monate) else { return }
        abgleich.schreiben(daten, geraet: eigene.geraet)
    }
}
