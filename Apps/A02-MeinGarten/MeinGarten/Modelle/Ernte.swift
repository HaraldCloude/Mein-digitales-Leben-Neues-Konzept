// Mein Garten – Ernte und ihre Verwendung (Modulkonzept M02.10), Etappe MG7.

import Foundation
import SwiftData

/// Eine Ernte. Wird die Pflanze oder das Beet gelöscht, bleibt sie mit dem Namen erhalten.
@Model
final class Ernte {
    var kennung: UUID = UUID()
    /// Name ohne verknüpfte Pflanze; sonst der letzte bekannte.
    var name: String = ""
    var sorte: String = ""
    var beetName: String = ""
    var datum: Date = Date.now
    /// Brauchbare Menge, ohne den Verlust.
    var menge: Double = 0
    /// Mengeneinheit als Text.
    var einheit: String = Mengeneinheit.kilogramm.rawValue
    /// Erntequalitaet als Text; `nil` = keine Angabe.
    var qualitaet: String?
    /// Schon bei der Ernte unbrauchbar, in derselben Einheit.
    var verlust: Double = 0
    var verlustgrund: String = ""
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var pflanze: Pflanze?
    var beet: Beet?
    @Relationship(deleteRule: .cascade, inverse: \Verwendung.ernte) var verwendungen: [Verwendung]?
    @Relationship(deleteRule: .cascade, inverse: \Pflanzenfoto.ernte) var fotos: [Pflanzenfoto]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var mengeneinheit: Mengeneinheit { Mengeneinheit(rawValue: einheit) ?? .stueck }
    var erntequalitaet: Erntequalitaet? { qualitaet.flatMap(Erntequalitaet.init(rawValue:)) }
    var anzeigename: String { pflanze?.name ?? name }
    var anzeigesorte: String { pflanze?.sorte ?? sorte }
    var anzeigebeet: String { beet?.name ?? beetName }
    var mengeText: String { mengeneinheit.text(menge) }

    /// Neueste zuerst.
    var verlauf: [Verwendung] { (verwendungen ?? []).sorted { $0.angelegtAm > $1.angelegtAm } }
    var verwendet: Double { Menge.runden((verwendungen ?? []).reduce(0) { $0 + $1.menge }) }
    var rest: Double { max(0, Menge.runden(menge - verwendet)) }
    var bilder: [Pflanzenfoto] { (fotos ?? []).sorted { $0.aufgenommenAm > $1.aufgenommenAm } }

    func passt(zu suchtext: String) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespacesAndNewlines)
        return suche.isEmpty || [anzeigename, anzeigesorte, anzeigebeet, notiz].contains { $0.localizedStandardContains(suche) }
    }
}

enum Erntequalitaet: String, CaseIterable, Identifiable, Codable, Sendable {
    case sehrGut, gut, maessig, schlecht

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .sehrGut: "Sehr gut"
        case .gut: "Gut"
        case .maessig: "Mäßig"
        case .schlecht: "Schlecht"
        }
    }
}

enum Verwendungsart: String, CaseIterable, Identifiable, Codable, Sendable {
    case gegessen, haltbarGemacht, verschenkt, saatgut, verdorben, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gegessen: "Verbraucht"
        case .haltbarGemacht: "Haltbar gemacht"
        case .verschenkt: "Verschenkt"
        case .saatgut: "Für Saatgut"
        case .verdorben: "Verdorben"
        case .sonstiges: "Sonstiges"
        }
    }
}

@Model
final class Verwendung {
    var kennung: UUID = UUID()
    /// Verwendungsart als Text.
    var art: String = Verwendungsart.gegessen.rawValue
    /// In der Einheit der Ernte.
    var menge: Double = 0
    var datum: Date = Date.now
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var ernte: Ernte?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var verwendungsart: Verwendungsart { Verwendungsart(rawValue: art) ?? .sonstiges }
}

/// Vergleich nach Pflanze und Jahr.
struct Ernteuebersicht: Equatable {
    struct Jahr: Equatable, Identifiable {
        var jahr: Int
        var ernten = 0
        var summe = Mengensumme()
        var verlust = Mengensumme()
        var id: Int { jahr }
    }

    struct Pflanzenart: Equatable, Identifiable {
        var name: String
        /// Neuestes zuerst.
        var jahre: [Jahr]
        var id: String { name }
    }

    var pflanzen: [Pflanzenart]

    /// Gleicher Name zählt zusammen, auch bei verschiedenen Sorten und Beeten.
    init(_ ernten: [Ernte], kalender: Calendar = .current) {
        var namen: [String: String] = [:]
        var jahre: [String: [Int: Jahr]] = [:]
        for ernte in ernten.sorted(by: { $0.datum > $1.datum }) {
            let name = ernte.anzeigename
            let schluessel = name.folding(options: .caseInsensitive, locale: Locale(identifier: "de_DE"))
            let zahl = kalender.component(.year, from: ernte.datum)
            namen[schluessel] = namen[schluessel] ?? name
            var jahr = jahre[schluessel]?[zahl] ?? Jahr(jahr: zahl)
            jahr.ernten += 1
            jahr.summe.addieren(ernte.menge, ernte.mengeneinheit)
            jahr.verlust.addieren(ernte.verlust, ernte.mengeneinheit)
            jahre[schluessel, default: [:]][zahl] = jahr
        }
        pflanzen = jahre.map { schluessel, werte in
            Pflanzenart(name: namen[schluessel] ?? schluessel, jahre: werte.values.sorted { $0.jahr > $1.jahr })
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
