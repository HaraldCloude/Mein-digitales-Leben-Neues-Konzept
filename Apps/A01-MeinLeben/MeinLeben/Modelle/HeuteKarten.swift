// Mein Leben – Karten und Profile auf „Heute“ (Etappe ML1, Modulkonzept M01.01, D112).
// Jedes Profil hat eine eigene Auswahl und Reihenfolge. Gespeichert wird nur in den Einstellungen dieses Geräts.

import Foundation
import Observation
import SwiftUI

/// Karten, für die es heute schon Daten gibt. Weitere kommen mit den Etappen und Apps dazu.
enum HeuteKarte: String, CaseIterable, Identifiable, Sendable {
    case wetter, termine, termineMorgen, aufgaben, nachrichten, garten, training, apps

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .wetter: "Wetter"
        case .termine: "Termine"
        case .termineMorgen: "Termine morgen"
        case .aufgaben: "Tägliche Aufgaben"
        case .nachrichten: "Nachrichten"
        case .garten: "Gießen und Frost"
        case .training: "Draußen trainieren"
        case .apps: "Apps"
        }
    }

    var beschreibung: String {
        switch self {
        case .wetter: "Temperatur und Warnung am Wohnort, aus Mein Wetter"
        case .termine: "Heutige Termine aus dem Apple Kalender"
        case .termineMorgen: "Termine des nächsten Tages aus dem Apple Kalender"
        case .aufgaben: "Was heute fällig oder überfällig ist: deine Aufgaben und die aus Mein Garten"
        case .nachrichten: "Meldungen deiner Apps, zurzeit die Warnungen aus Mein Wetter"
        case .garten: "Gießempfehlung und Frost für deine Garten-Orte, aus Mein Wetter"
        case .training: "Gute Zeiten für Sport im Freien, aus Mein Wetter"
        case .apps: "Symbole zum Öffnen deiner Apps"
        }
    }

    var symbol: String {
        switch self {
        case .wetter: "cloud.sun.fill"
        case .termine: "calendar"
        case .termineMorgen: "calendar.badge.clock"
        case .aufgaben: "checklist"
        case .nachrichten: "bell.badge"
        case .garten: "drop"
        case .training: "figure.outdoor.cycle"
        case .apps: "square.grid.2x2"
        }
    }
}

enum HeuteProfil: String, CaseIterable, Identifiable, Sendable {
    case alltag, morgen, abend, garten

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .alltag: "Alltag"
        case .morgen: "Morgen"
        case .abend: "Abend"
        case .garten: "Garten"
        }
    }

    var symbol: String {
        switch self {
        case .alltag: "house"
        case .morgen: "sunrise"
        case .abend: "moon.stars"
        case .garten: "leaf"
        }
    }

    /// Karten, die das Profil anfangs zeigt, in dieser Reihenfolge.
    var karten: [HeuteKarte] {
        switch self {
        case .alltag: [.wetter, .termine, .aufgaben, .nachrichten, .apps]
        case .morgen: [.nachrichten, .wetter, .termine, .aufgaben]
        case .abend: [.termineMorgen, .aufgaben, .nachrichten, .wetter]
        case .garten: [.garten, .aufgaben, .wetter, .nachrichten]
        }
    }
}

/// Reihenfolge und Sichtbarkeit der Karten eines Profils.
struct KartenAuswahl: Equatable, Sendable {
    /// Alle Karten in der gewählten Reihenfolge.
    private(set) var reihenfolge: [HeuteKarte]
    private(set) var ausgeblendet: Set<HeuteKarte>

    init(profil: HeuteProfil) {
        let uebrige = HeuteKarte.allCases.filter { !profil.karten.contains($0) }
        reihenfolge = profil.karten + uebrige
        ausgeblendet = Set(uebrige)
    }

    /// Liest die gespeicherte Form. Unbekannte Namen werden übergangen; Karten aus späteren Versionen
    /// kommen ausgeblendet ans Ende, damit sich eine eigene Auswahl nicht von selbst ändert.
    init(text: String) {
        reihenfolge = []
        ausgeblendet = []
        for teil in text.split(separator: ",") {
            let versteckt = teil.hasPrefix("-")
            guard let karte = HeuteKarte(rawValue: String(versteckt ? teil.dropFirst() : teil)),
                  !reihenfolge.contains(karte) else { continue }
            reihenfolge.append(karte)
            if versteckt { ausgeblendet.insert(karte) }
        }
        let neue = HeuteKarte.allCases.filter { !reihenfolge.contains($0) }
        reihenfolge += neue
        ausgeblendet.formUnion(neue)
    }

    /// Gespeicherte Form: „wetter,-garten,apps“ – ein Minus heißt ausgeblendet.
    var text: String {
        reihenfolge.map { (ausgeblendet.contains($0) ? "-" : "") + $0.rawValue }.joined(separator: ",")
    }

    var sichtbar: [HeuteKarte] { reihenfolge.filter { !ausgeblendet.contains($0) } }

    func istSichtbar(_ karte: HeuteKarte) -> Bool { !ausgeblendet.contains(karte) }

    mutating func setze(_ karte: HeuteKarte, sichtbar: Bool) {
        if sichtbar { ausgeblendet.remove(karte) } else { ausgeblendet.insert(karte) }
    }

    mutating func verschiebe(von quellen: IndexSet, nach ziel: Int) {
        reihenfolge.move(fromOffsets: quellen, toOffset: ziel)
    }
}

/// Hält das gewählte Profil und die Karten aller Profile und speichert jede Änderung sofort.
@MainActor
@Observable
final class HeuteEinstellungen {
    private static let profilSchluessel = "MeinLeben.profil"
    private static func kartenSchluessel(_ profil: HeuteProfil) -> String { "MeinLeben.karten.\(profil.rawValue)" }

    @ObservationIgnored private let speicher: UserDefaults
    private var karten: [HeuteProfil: KartenAuswahl]

    var profil: HeuteProfil {
        didSet { speicher.set(profil.rawValue, forKey: Self.profilSchluessel) }
    }

    /// Karten des gewählten Profils.
    var auswahl: KartenAuswahl {
        get { karten[profil] ?? KartenAuswahl(profil: profil) }
        set {
            karten[profil] = newValue
            speicher.set(newValue.text, forKey: Self.kartenSchluessel(profil))
        }
    }

    init(speicher: UserDefaults) {
        self.speicher = speicher
        profil = speicher.string(forKey: Self.profilSchluessel).flatMap(HeuteProfil.init(rawValue:)) ?? .alltag
        karten = [:]
        for profil in HeuteProfil.allCases {
            karten[profil] = speicher.string(forKey: Self.kartenSchluessel(profil)).map(KartenAuswahl.init(text:))
        }
    }

    /// Setzt nur das gewählte Profil auf seine anfänglichen Karten zurück.
    func profilZuruecksetzen() {
        karten[profil] = nil
        speicher.removeObject(forKey: Self.kartenSchluessel(profil))
    }

    func allesZuruecksetzen() {
        karten = [:]
        for profil in HeuteProfil.allCases { speicher.removeObject(forKey: Self.kartenSchluessel(profil)) }
        profil = .alltag
    }
}
