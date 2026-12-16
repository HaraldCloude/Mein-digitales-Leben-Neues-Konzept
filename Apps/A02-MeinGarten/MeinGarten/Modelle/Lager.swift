// Mein Garten – Gartenbestand: Saatgut, Material und Werkzeug (Modulkonzept M02.11), Etappe MG7.

import Foundation
import SwiftData

enum Lagergruppe: String, CaseIterable, Identifiable, Codable, Sendable {
    case saatgut, duenger, erde, pflanzenschutz, werkzeug, verbrauch

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .saatgut: "Saatgut"
        case .duenger: "Dünger"
        case .erde: "Erde und Substrat"
        case .pflanzenschutz: "Pflanzenschutzmittel"
        case .werkzeug: "Werkzeug und Geräte"
        case .verbrauch: "Verbrauchsmaterial"
        }
    }

    var symbol: String {
        switch self {
        case .saatgut: "circle.grid.3x3.fill"
        case .duenger: "sparkles"
        case .erde: "square.stack.3d.up"
        case .pflanzenschutz: "exclamationmark.shield"
        case .werkzeug: "wrench.and.screwdriver"
        case .verbrauch: "shippingbox"
        }
    }

    /// Vorschlag beim Anlegen.
    var einheit: Mengeneinheit {
        switch self {
        case .saatgut: .packung
        case .duenger: .kilogramm
        case .erde: .sack
        case .pflanzenschutz: .milliliter
        case .werkzeug, .verbrauch: .stueck
        }
    }
}

@Model
final class Lagerartikel {
    var kennung: UUID = UUID()
    var name: String = ""
    /// Lagergruppe als Text.
    var gruppe: String = Lagergruppe.verbrauch.rawValue
    /// Jahrgang oder Charge; verschiedene Chargen sind eigene Einträge.
    var charge: String = ""
    /// Was jetzt da ist. Ändert sich nur durch Buchungen.
    var menge: Double = 0
    var einheit: String = Mengeneinheit.stueck.rawValue
    var mindestbestand: Double?
    var lagerort: String = ""
    var haltbarBis: Date?
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \Lagerbewegung.artikel) var bewegungen: [Lagerbewegung]?
    @Relationship(deleteRule: .cascade, inverse: \Keimtest.artikel) var keimtests: [Keimtest]?
    @Relationship(deleteRule: .cascade, inverse: \Ausleihe.artikel) var ausleihen: [Ausleihe]?
    @Relationship(deleteRule: .nullify, inverse: \Anzucht.saatgut) var anzuchten: [Anzucht]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var lagergruppe: Lagergruppe { Lagergruppe(rawValue: gruppe) ?? .verbrauch }
    var mengeneinheit: Mengeneinheit { Mengeneinheit(rawValue: einheit) ?? .stueck }
    var mengeText: String { mengeneinheit.text(menge) }

    /// Neueste zuerst.
    var verlauf: [Lagerbewegung] { (bewegungen ?? []).sorted { $0.angelegtAm > $1.angelegtAm } }
    var tests: [Keimtest] { (keimtests ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) } }
    var verleihungen: [Ausleihe] { (ausleihen ?? []).sorted { ($0.seit, $0.angelegtAm) > ($1.seit, $1.angelegtAm) } }
    var offeneAusleihe: Ausleihe? { verleihungen.first { $0.zurueckAm == nil } }
    var anfangsbestand: Double { Menge.runden(menge - (bewegungen ?? []).reduce(0) { $0 + $1.menge }) }

    var unterMindestbestand: Bool { mindestbestand.map { menge < $0 } ?? false }

    func haltbarkeit(am jetzt: Date, kalender: Calendar = .current) -> Haltbarkeit {
        guard let haltbarBis, menge > 0 else { return .inOrdnung }
        let tage = kalender.dateComponents([.day], from: kalender.startOfDay(for: jetzt), to: kalender.startOfDay(for: haltbarBis)).day ?? 0
        return tage < 0 ? .abgelaufen : tage <= Haltbarkeit.vorwarnung ? .baldAbgelaufen : .inOrdnung
    }

    /// Kurze Hinweise für die Liste.
    func hinweise(am jetzt: Date) -> [String] {
        var liste: [String] = []
        if unterMindestbestand { liste.append(menge == 0 ? "Aufgebraucht" : "Wird knapp") }
        switch haltbarkeit(am: jetzt) {
        case .abgelaufen: liste.append("Abgelaufen")
        case .baldAbgelaufen: liste.append("Läuft bald ab")
        case .inOrdnung: break
        }
        if let offeneAusleihe { liste.append("Verliehen an \(offeneAusleihe.an)") }
        return liste
    }

    func passt(zu suchtext: String) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespacesAndNewlines)
        return suche.isEmpty || [name, charge, lagerort, notiz, lagergruppe.bezeichnung].contains { $0.localizedStandardContains(suche) }
    }
}

enum Haltbarkeit: Equatable {
    case inOrdnung, baldAbgelaufen, abgelaufen
    /// Tage vor dem Ablauf.
    static let vorwarnung = 30
}

enum Lagerbuchung: String, CaseIterable, Identifiable, Codable, Sendable {
    case zugang, verbrauch, abgang, inventur

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .zugang: "Zugang"
        case .verbrauch: "Verbrauch"
        case .abgang: "Entsorgt oder abgegeben"
        case .inventur: "Inventur"
        }
    }
}

@Model
final class Lagerbewegung {
    var kennung: UUID = UUID()
    /// Lagerbuchung als Text.
    var art: String = Lagerbuchung.zugang.rawValue
    /// Zugang über 0, Abgang unter 0; bei der Inventur der Unterschied, auch 0.
    var menge: Double = 0
    var datum: Date = Date.now
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var artikel: Lagerartikel?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var buchung: Lagerbuchung { Lagerbuchung(rawValue: art) ?? (menge < 0 ? .abgang : .zugang) }
}

/// Keimprobe einer Saatgutcharge. Sagt nur etwas über diese Probe.
@Model
final class Keimtest {
    var kennung: UUID = UUID()
    var datum: Date = Date.now
    var geprueft: Int = 10
    var gekeimt: Int = 0
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var artikel: Lagerartikel?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var prozent: Int { geprueft > 0 ? Int((Double(gekeimt) / Double(geprueft) * 100).rounded()) : 0 }
}

@Model
final class Ausleihe {
    var kennung: UUID = UUID()
    var an: String = ""
    var seit: Date = Date.now
    /// `nil` = noch verliehen.
    var zurueckAm: Date?
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var artikel: Lagerartikel?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }
}
