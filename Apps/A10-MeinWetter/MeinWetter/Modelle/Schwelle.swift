// Mein Wetter – eigene Schwellen mit Mitteilung (Mein Wetter 2.0, Etappe W3, Konzept Bereich 4).
// Sie beruhen auf der Vorhersage und sind KEINE amtliche Warnung; das steht überall dabei.

import Foundation
import LifeConnect
import Observation

enum SchwellenArt: String, CaseIterable, Codable, Identifiable, Sendable {
    case frost, hitze, boeen, regen

    var id: String { rawValue }

    var name: String {
        switch self {
        case .frost: "Frost"
        case .hitze: "Hitze"
        case .boeen: "Sturmböen"
        case .regen: "Starkregen"
        }
    }

    var symbol: String {
        switch self {
        case .frost: "thermometer.snowflake"
        case .hitze: "thermometer.sun"
        case .boeen: "wind"
        case .regen: "cloud.heavyrain"
        }
    }

    /// „unter −2°“, „über 30°“, „über 60 km/h“, „über 20 mm am Tag“.
    func bedingung(_ wert: Int) -> String {
        switch self {
        case .frost: "unter \(wert)°"
        case .hitze: "über \(wert)°"
        case .boeen: "über \(wert) km/h"
        case .regen: "über \(wert) mm am Tag"
        }
    }

    var standardwert: Int {
        switch self {
        case .frost: -2
        case .hitze: 30
        case .boeen: 60
        case .regen: 20
        }
    }

    var bereich: ClosedRange<Int> {
        switch self {
        case .frost: -20...5
        case .hitze: 20...40
        case .boeen: 30...120
        case .regen: 5...80
        }
    }
}

struct Schwelle: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var art: SchwellenArt
    var wert: Int
    /// `nil` = für alle Orte.
    var ort: UUID?

    var titel: String { "\(art.name) \(art.bedingung(wert))" }
}

@MainActor
@Observable
final class SchwellenEinstellungen {
    static let schluessel = "eigeneSchwellen"
    @ObservationIgnored private let speicher: UserDefaults

    private(set) var liste: [Schwelle]

    init(speicher: UserDefaults) {
        self.speicher = speicher
        liste = speicher.data(forKey: Self.schluessel).flatMap { try? JSONDecoder().decode([Schwelle].self, from: $0) } ?? []
    }

    func hinzufuegen(_ schwelle: Schwelle) {
        liste.append(schwelle)
        sichern()
    }

    func aendern(_ schwelle: Schwelle) {
        guard let i = liste.firstIndex(where: { $0.id == schwelle.id }) else { return }
        liste[i] = schwelle
        sichern()
    }

    /// Beim Wiederherstellen einer Sicherung.
    func ersetzen(_ neue: [Schwelle]) {
        liste = neue
        sichern()
    }

    func entfernen(_ ids: Set<UUID>) {
        liste.removeAll { ids.contains($0.id) }
        sichern()
    }

    func fuer(ort: UUID) -> [Schwelle] { liste.filter { $0.ort == nil || $0.ort == ort } }

    private func sichern() { speicher.set(try? JSONEncoder().encode(liste), forKey: Self.schluessel) }
}

enum Schwellenpruefung {
    struct Treffer: Equatable, Identifiable {
        var schwelle: Schwelle
        /// Tag (Tagesbeginn), an dem die Schwelle erreicht wird.
        var tag: Date
        var zeitpunkt: Date
        /// Der extreme Wert laut Vorhersage.
        var wert: Double

        /// Eine Mitteilung je Schwelle und Tag.
        var id: String {
            let tagesnummer = Int(tag.timeIntervalSince1970 / 86_400)
            return "schwelle-\(schwelle.id.uuidString)-\(tagesnummer)"
        }

        var wertText: String {
            switch schwelle.art {
            case .frost, .hitze: Anzeige.temperatur(wert)
            case .boeen: Anzeige.kmh(wert)
            case .regen: Anzeige.millimeter(wert)
            }
        }
    }

    /// Prüft die nächsten 48 Stunden (Regen: heute und morgen als Tagessumme).
    static func pruefen(_ schwelle: Schwelle, stunden: [Wetterstunde], jetzt: Date, kalender: Calendar) -> Treffer? {
        let bis = jetzt.addingTimeInterval(48 * 3600)
        let naechste = stunden.filter { $0.zeit >= jetzt.addingTimeInterval(-3600) && $0.zeit < bis }
        let grenze = Double(schwelle.wert)
        func treffer(_ stunde: Wetterstunde, _ wert: Double) -> Treffer {
            Treffer(schwelle: schwelle, tag: kalender.startOfDay(for: stunde.zeit), zeitpunkt: stunde.zeit, wert: wert)
        }
        switch schwelle.art {
        case .frost:
            guard let kaelteste = naechste.filter({ ($0.temperatur ?? 99) < grenze }).min(by: { $0.temperatur! < $1.temperatur! })
            else { return nil }
            return treffer(kaelteste, kaelteste.temperatur!)
        case .hitze:
            guard let waermste = naechste.filter({ ($0.temperatur ?? -99) > grenze }).max(by: { $0.temperatur! < $1.temperatur! })
            else { return nil }
            return treffer(waermste, waermste.temperatur!)
        case .boeen:
            let mitBoeen = naechste.filter { ($0.details?.boeen ?? 0) > grenze }
            guard let staerkste = mitBoeen.max(by: { $0.details!.boeen! < $1.details!.boeen! }) else { return nil }
            return treffer(staerkste, staerkste.details!.boeen!)
        case .regen:
            let start = kalender.startOfDay(for: jetzt)
            for versatz in 0...1 {
                guard let tag = kalender.date(byAdding: .day, value: versatz, to: start) else { continue }
                let summe = stunden.filter { kalender.isDate($0.zeit, inSameDayAs: tag) }
                    .compactMap { $0.details?.niederschlag }.reduce(0, +)
                if summe > grenze { return Treffer(schwelle: schwelle, tag: tag, zeitpunkt: tag, wert: summe) }
            }
            return nil
        }
    }

    static let hinweis = "Eigene Schwelle aus der Vorhersage, keine amtliche Warnung."
}
