// Mein Leben – eigene Aufgaben, Verlauf und Vorlagen (Etappe ML2, Modulkonzept M01.03, D113).
// Aufgaben anderer Apps stehen hier nicht: Sie gehören der App, die sie meldet (D110).

import Foundation
import LifeTime
import SwiftData

@Model
final class Aufgabe {
    var kennung: UUID = UUID()
    var titel: String = ""
    var notiz: String = ""
    /// Aufgabenkategorie als Text.
    var kategorie: String = Aufgabenkategorie.sonstiges.rawValue
    /// Prioritaet als Zahl, 1 = sehr hoch.
    var prioritaet: Int = Prioritaet.normal.rawValue
    /// Aufgabenstatus als Text.
    var status: String = Aufgabenstatus.offen.rawValue
    /// Geschätzte Dauer in Minuten.
    var dauer: Int = 15
    /// Der Tag, gespeichert als 12 Uhr; `nil` = ohne Termin.
    var faelligAm: Date?
    /// LifeTime.Wiederholung als Text, z. B. „monate:1“.
    var wiederholung: String = Wiederholung.einmalig.rawValue
    /// `true`: Der nächste Termin zählt ab dem Abhaken, sonst im festen Takt ab `serienbeginn`.
    var abErledigung: Bool = false
    var serienbeginn: Date?
    var checkliste: [Checkpunkt] = []
    var angelegtAm: Date = Date.now
    /// Gesetzt, wenn eine einmalige Aufgabe erledigt ist.
    var erledigtAm: Date?
    /// Wird die Aufgabe gelöscht, bleibt der Verlauf mit ihrem Titel erhalten.
    @Relationship(deleteRule: .nullify, inverse: \Abschluss.aufgabe) var abschluesse: [Abschluss]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var art: Aufgabenkategorie { Aufgabenkategorie(rawValue: kategorie) ?? .sonstiges }
    var stufe: Prioritaet { Prioritaet(rawValue: prioritaet) ?? .normal }
    var stand: Aufgabenstatus { Aufgabenstatus(rawValue: status) ?? .offen }
    var rhythmus: Wiederholung { Wiederholung(rawValue: wiederholung) ?? .einmalig }
    /// Neueste zuerst.
    var verlauf: [Abschluss] { (abschluesse ?? []).sorted { $0.erledigtAm > $1.erledigtAm } }
}

struct Checkpunkt: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var titel: String
    var erledigt = false
}

/// Ein Eintrag im Verlauf: erledigt oder übersprungen.
@Model
final class Abschluss {
    var kennung: UUID = UUID()
    /// Titel beim Abhaken; bleibt, auch wenn die Aufgabe gelöscht wird.
    var titel: String = ""
    var erledigtAm: Date = Date.now
    var uebersprungen: Bool = false
    // Stand vor dem Abhaken, für „Rückgängig“.
    var warFaelligAm: Date?
    var warStatus: String = Aufgabenstatus.offen.rawValue
    var warCheckliste: [Checkpunkt] = []
    var aufgabe: Aufgabe?

    init(kennung: UUID = UUID()) { self.kennung = kennung }
}

/// Eigene Vorlage. Die mitgelieferten stehen in Vorlagenkatalog.swift.
@Model
final class Aufgabenvorlage {
    var kennung: UUID = UUID()
    var titel: String = ""
    var notiz: String = ""
    var kategorie: String = Aufgabenkategorie.sonstiges.rawValue
    var prioritaet: Int = Prioritaet.normal.rawValue
    var dauer: Int = 15
    var wiederholung: String = Wiederholung.einmalig.rawValue
    var abErledigung: Bool = false
    var schritte: [String] = []
    var angelegtAm: Date = Date.now

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }
}

enum Prioritaet: Int, CaseIterable, Identifiable, Sendable {
    case sehrHoch = 1, hoch, normal, niedrig, optional

    var id: Int { rawValue }

    var bezeichnung: String {
        switch self {
        case .sehrHoch: "Sehr hoch"
        case .hoch: "Hoch"
        case .normal: "Normal"
        case .niedrig: "Niedrig"
        case .optional: "Optional"
        }
    }
}

/// Erledigt und überfällig sind keine Status: Das ergibt sich aus dem Verlauf und der Fälligkeit.
enum Aufgabenstatus: String, CaseIterable, Identifiable, Sendable {
    case offen, inArbeit, unterbrochen, wartend

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .offen: "Offen"
        case .inArbeit: "In Arbeit"
        case .unterbrochen: "Unterbrochen"
        case .wartend: "Wartend"
        }
    }
}

enum Aufgabenkategorie: String, CaseIterable, Identifiable, Sendable {
    case alltag, organisation, garten, gesundheit, sport, kueche, einkauf, finanzen, reisen, freizeit, wetter, wissen
    case nachrichten, haushalt, fotos, technik, projekte, dokumente, wartung, vertraege, kommunikation, besorgungen
    case persoenliches, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .kueche: "Küche"
        case .vertraege: "Verträge"
        case .persoenliches: "Persönliches"
        default: rawValue.prefix(1).uppercased() + rawValue.dropFirst()
        }
    }
}
