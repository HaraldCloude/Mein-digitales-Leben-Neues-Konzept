// Mein Leben – was der Kalender zeigt, und die zuletzt geladenen Schulferien (Etappe ML3).

import Foundation
import LifeConnect
import Observation

enum Kalenderansicht: String, CaseIterable, Codable, Identifiable, Sendable {
    case monat, woche, tag, liste

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .monat: "Monat"
        case .woche: "Woche"
        case .tag: "Tag"
        case .liste: "Liste"
        }
    }

    var symbol: String {
        switch self {
        case .monat: "calendar"
        case .woche: "rectangle.split.3x1"
        case .tag: "clock"
        case .liste: "list.bullet"
        }
    }
}

@MainActor
@Observable
final class KalenderEinstellungen {
    static let schluessel = "kalender"
    static let hoechstensLaender = 3
    private static let gueltigeTage = 30

    struct Werte: Codable, Equatable {
        var ansicht = Kalenderansicht.monat
        var aufgaben = true
        var feiertage = true
        var apple = true
        /// Kennungen ausgeblendeter Apple-Kalender.
        var ausgeblendet: Set<String> = []
        var laender: [Bundesland] = []
    }

    struct Ferienstand: Codable, Equatable {
        var geladenAm: Date
        var abJahr: Int
        var ferien: [Schulferien]
    }

    var werte: Werte { didSet { if werte != oldValue { sichern(werte, Self.schluessel) } } }
    private(set) var staende: [String: Ferienstand]
    private(set) var laedt = false
    /// Länder, deren Ferien sich zuletzt nicht laden ließen.
    private(set) var nichtGeladen: Set<Bundesland> = []

    private let speicher: UserDefaults
    private let anbieter: any Ferienanbieter

    init(speicher: UserDefaults, anbieter: any Ferienanbieter = OpenHolidaysAnbieter()) {
        self.speicher = speicher
        self.anbieter = anbieter
        func lesen<T: Decodable>(_ schluessel: String) -> T? {
            speicher.data(forKey: schluessel).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
        }
        werte = lesen(Self.schluessel) ?? Werte()
        staende = lesen(Self.schluessel + "Ferien") ?? [:]
    }

    var ferien: [Schulferien] { werte.laender.flatMap { staende[$0.rawValue]?.ferien ?? [] } }

    func stand(_ land: Bundesland) -> Date? { staende[land.rawValue]?.geladenAm }

    func schalte(_ land: Bundesland) {
        if let platz = werte.laender.firstIndex(of: land) {
            werte.laender.remove(at: platz)
        } else if werte.laender.count < Self.hoechstensLaender {
            werte.laender.append(land)
        }
    }

    /// Fragt den Dienst nur für gewählte Länder ab, und nur wenn nichts da ist, der Stand älter als 30 Tage ist oder ein neues Jahr begann.
    func ferienLaden(jetzt: Date = Date(), kalender: Calendar = .current) async {
        guard !laedt else { return }
        laedt = true
        defer { laedt = false }
        let jahr = kalender.component(.year, from: jetzt)
        // Während des Ladens kann noch ein Land dazukommen; deshalb jedes Mal neu nachsehen.
        var versucht: Set<Bundesland> = []
        while let land = werte.laender.first(where: { !versucht.contains($0) && veraltet($0, jahr: jahr, jetzt: jetzt) }) {
            versucht.insert(land)
            do {
                let neue = try await anbieter.ferien(land, abJahr: jahr)
                staende[land.rawValue] = Ferienstand(geladenAm: jetzt, abJahr: jahr, ferien: neue)
                nichtGeladen.remove(land)
                sichern(staende, Self.schluessel + "Ferien")
            } catch {
                nichtGeladen.insert(land)
            }
        }
    }

    private func veraltet(_ land: Bundesland, jahr: Int, jetzt: Date) -> Bool {
        guard let stand = staende[land.rawValue] else { return true }
        return stand.abJahr != jahr || jetzt.timeIntervalSince(stand.geladenAm) > TimeInterval(Self.gueltigeTage * 86_400)
    }

    func allesZuruecksetzen() {
        (werte, staende, nichtGeladen) = (Werte(), [:], [])
        speicher.removeObject(forKey: Self.schluessel)
        speicher.removeObject(forKey: Self.schluessel + "Ferien")
    }

    private func sichern(_ wert: some Encodable, _ schluessel: String) {
        if let daten = try? JSONEncoder().encode(wert) { speicher.set(daten, forKey: schluessel) }
    }
}
