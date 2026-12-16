// Mein Garten – Wasser, Bodenwerte, Düngung und Kompost (Modulkonzept M02.08), Etappe MG9.
// Die App hält fest und rechnet um. Sie bewertet keine Messwerte und empfiehlt keine Düngermengen.

import Foundation
import SwiftData

// MARK: - Wasser

enum Wasserart: String, CaseIterable, Identifiable, Codable, Sendable {
    case gegossen, regen
    var id: String { rawValue }
    var bezeichnung: String { self == .gegossen ? "Gegossen" : "Regen gemessen" }
}

enum Wasserquelle: String, CaseIterable, Identifiable, Codable, Sendable {
    case leitung, regenwasser, brunnen, sonstige

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .leitung: "Leitungswasser"
        case .regenwasser: "Gesammeltes Regenwasser"
        case .brunnen: "Brunnen"
        case .sonstige: "Andere Quelle"
        }
    }
}

@Model
final class Wassereintrag {
    var kennung: UUID = UUID()
    /// Wasserart als Text.
    var art: String = Wasserart.gegossen.rawValue
    /// Beim Gießen Liter, beim Regen Millimeter (Liter je m²).
    var menge: Double = 0
    var datum: Date = Date.now
    /// Wasserquelle als Text; `nil` = keine Angabe.
    var quelle: String?
    var notiz: String = ""
    /// Letzter Name von Beet oder Garten, falls gelöscht.
    var ortName: String = ""
    var angelegtAm: Date = Date.now
    /// Gegossen wird ein Beet, Regen gilt für einen Garten.
    var beet: Beet?
    var garten: Garten?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var wasserart: Wasserart { Wasserart(rawValue: art) ?? .gegossen }
    var wasserquelle: Wasserquelle? { quelle.flatMap(Wasserquelle.init(rawValue:)) }
    var ort: String { beet?.name ?? garten?.name ?? ortName }
    /// „25 l (10 l/m²)“ oder „8 l/m² (8 mm)“
    var mengeText: String {
        let zahl = Zahleneingabe.text(menge)
        if wasserart == .regen { return "\(zahl) l/m² (\(zahl) mm)" }
        return "\(zahl) l" + (Wasserrechnung.jeQuadratmeter(liter: menge, flaeche: beet?.groesse).map { " (\(Zahleneingabe.text($0)) l/m²)" } ?? "")
    }
}

/// 1 mm Wasser auf 1 m² ist 1 Liter.
enum Wasserrechnung {
    static func liter(jeQuadratmeter: Double, flaeche: Double) -> Double { Menge.runden(jeQuadratmeter * flaeche) }
    /// `nil`, wenn die Fläche unbekannt ist.
    static func jeQuadratmeter(liter: Double, flaeche: Double?) -> Double? {
        flaeche.flatMap { $0 > 0 ? (liter / $0 * 10).rounded() / 10 : nil }
    }
}

// MARK: - Boden

enum Bodenart: String, CaseIterable, Identifiable, Codable, Sendable {
    case sand, lehmigerSand, sandigerLehm, lehm, ton, moor, substrat

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .sand: "Sand"
        case .lehmigerSand: "Lehmiger Sand"
        case .sandigerLehm: "Sandiger Lehm"
        case .lehm: "Lehm"
        case .ton: "Ton"
        case .moor: "Moorboden"
        case .substrat: "Gekaufte Erde oder Mischung"
        }
    }
}

enum Bodenstufe: String, CaseIterable, Identifiable, Codable, Sendable {
    case gering, mittel, hoch
    var id: String { rawValue }
    var bezeichnung: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}

enum Wasserabzug: String, CaseIterable, Identifiable, Codable, Sendable {
    case schnell, normal, langsam, staunass
    var id: String { rawValue }
    var bezeichnung: String { self == .staunass ? "Wasser bleibt stehen" : rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}

enum Messgroesse: String, CaseIterable, Identifiable, Codable, Sendable {
    case ph, feuchte, temperatur, leitfaehigkeit, humus, stickstoff, phosphor, kalium, magnesium, sonstige

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .ph: "pH-Wert"
        case .feuchte: "Bodenfeuchte"
        case .temperatur: "Bodentemperatur"
        case .leitfaehigkeit: "Leitfähigkeit"
        case .humus: "Humusgehalt"
        case .stickstoff: "Stickstoff"
        case .phosphor: "Phosphor"
        case .kalium: "Kalium"
        case .magnesium: "Magnesium"
        case .sonstige: "Anderer Messwert"
        }
    }

    /// Die Einheit sagt auch, was gemessen wurde. Werte mit verschiedenen Einheiten vergleicht die App nicht. Leer = frei eingeben.
    var einheiten: [String] {
        switch self {
        case .ph: ["pH"]
        case .feuchte: ["Vol.-%", "Skala 1–10", "hPa Saugspannung"]
        case .temperatur: ["°C"]
        case .leitfaehigkeit: ["mS/cm", "µS/cm"]
        case .humus: ["%"]
        case .stickstoff: ["mg/100 g", "kg/ha Nmin", "mg/l"]
        case .phosphor: ["mg/100 g P₂O₅", "mg/100 g P", "mg/l"]
        case .kalium: ["mg/100 g K₂O", "mg/100 g K", "mg/l"]
        case .magnesium: ["mg/100 g Mg", "mg/l"]
        case .sonstige: []
        }
    }

    /// Was überhaupt möglich ist; schützt nur vor Tippfehlern.
    func moeglich(_ einheit: String) -> ClosedRange<Double> {
        switch (self, einheit) {
        case (.ph, _): 0...14
        case (.feuchte, "Vol.-%"), (.humus, _): 0...100
        case (.feuchte, "Skala 1–10"): 1...10
        case (.temperatur, _): -40...80
        default: 0...Menge.hoechstens
        }
    }
}

@Model
final class Bodenmessung {
    var kennung: UUID = UUID()
    /// Messgroesse als Text.
    var groesse: String = Messgroesse.ph.rawValue
    /// Nur bei „Anderer Messwert“.
    var eigenerName: String = ""
    var wert: Double = 0
    var einheit: String = ""
    var datum: Date = Date.now
    /// z. B. „Teststreifen“ oder „Labor“
    var verfahren: String = ""
    /// Tiefe in cm.
    var tiefe: Double?
    var notiz: String = ""
    var beetName: String = ""
    var angelegtAm: Date = Date.now
    var beet: Beet?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var messgroesse: Messgroesse { Messgroesse(rawValue: groesse) ?? .sonstige }
    var bezeichnung: String { eigenerName.isEmpty ? messgroesse.bezeichnung : eigenerName }
    var wertText: String { messgroesse == .ph ? Zahleneingabe.text(wert) : "\(Zahleneingabe.text(wert)) \(einheit)" }
    /// „Teststreifen · 20 cm tief · 3. Mai 2026“
    var herkunft: String {
        [verfahren, tiefe.map { "\(Zahleneingabe.text($0)) cm tief" } ?? "", datum.formatted(date: .abbreviated, time: .omitted)].filter { !$0.isEmpty }.joined(separator: " · ")
    }
    /// Nur gleiche Größe und gleiche Einheit gehören in eine Reihe.
    var reihe: String { "\(bezeichnung)|\(einheit)" }
}

enum Gabenart: String, CaseIterable, Identifiable, Codable, Sendable {
    case duenger, kompost, kalk, mulch, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .duenger: "Dünger"
        case .kompost: "Kompost"
        case .kalk: "Kalk"
        case .mulch: "Mulch"
        case .sonstiges: "Sonstiges"
        }
    }
}

/// Was auf ein Beet ausgebracht wurde.
@Model
final class Bodengabe {
    var kennung: UUID = UUID()
    /// Gabenart als Text.
    var art: String = Gabenart.duenger.rawValue
    var name: String = ""
    /// `nil` = nicht gemessen.
    var menge: Double?
    var einheit: String = Mengeneinheit.kilogramm.rawValue
    var datum: Date = Date.now
    /// Beim Eintragen vom Gartenbestand abgezogen.
    var ausBestand: Bool = false
    var notiz: String = ""
    var beetName: String = ""
    var angelegtAm: Date = Date.now
    var beet: Beet?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var gabenart: Gabenart { Gabenart(rawValue: art) ?? .sonstiges }
    var bezeichnung: String { name.isEmpty ? gabenart.bezeichnung : name }
    var mengeText: String { menge.map { (Mengeneinheit(rawValue: einheit) ?? .kilogramm).text($0) } ?? "Menge unbekannt" }
}

// MARK: - Kompost

enum Kompostphase: String, CaseIterable, Identifiable, Codable, Sendable {
    case befuellen, rotte, reifung, fertig, leer

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .befuellen: "Wird gefüllt"
        case .rotte: "Rottet"
        case .reifung: "Reift nach"
        case .fertig: "Fertig"
        case .leer: "Aufgebraucht"
        }
    }
}

@Model
final class Kompost {
    var kennung: UUID = UUID()
    var name: String = ""
    var ort: String = ""
    var begonnenAm: Date = Date.now
    /// Kompostphase als Text; ändert sich nur von Hand.
    var phase: String = Kompostphase.befuellen.rawValue
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \Kompostereignis.kompost) var ereignisse: [Kompostereignis]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var kompostphase: Kompostphase { Kompostphase(rawValue: phase) ?? .befuellen }
    /// Neueste zuerst.
    var verlauf: [Kompostereignis] { (ereignisse ?? []).sorted { ($0.datum, $0.angelegtAm) > ($1.datum, $1.angelegtAm) } }
}

enum Kompostart: String, CaseIterable, Identifiable, Codable, Sendable {
    case gruen, braun, umgesetzt, gegossen, temperatur, reif, unreif, entnommen, notiz

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gruen: "Feuchtes, grünes Material"
        case .braun: "Trockenes, braunes Material"
        case .umgesetzt: "Umgesetzt"
        case .gegossen: "Angefeuchtet"
        case .temperatur: "Temperatur gemessen"
        case .reif: "Geprüft: reif"
        case .unreif: "Geprüft: noch nicht reif"
        case .entnommen: "Kompost entnommen"
        case .notiz: "Sonstiges"
        }
    }

    /// Einheit des freiwilligen Werts; `nil` = kein Wert.
    var einheit: String? {
        switch self {
        case .gruen, .braun, .gegossen, .entnommen: "Liter"
        case .temperatur: "°C"
        default: nil
        }
    }
}

@Model
final class Kompostereignis {
    var kennung: UUID = UUID()
    /// Kompostart als Text.
    var art: String = Kompostart.gruen.rawValue
    var wert: Double?
    var datum: Date = Date.now
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var kompost: Kompost?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var kompostart: Kompostart { Kompostart(rawValue: art) ?? .notiz }
    var wertText: String? { wert.map { "\(Zahleneingabe.text($0)) \(kompostart.einheit ?? "")" } }
}
