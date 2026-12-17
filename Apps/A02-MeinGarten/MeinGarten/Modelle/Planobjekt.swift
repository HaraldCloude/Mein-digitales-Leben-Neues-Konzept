// Mein Garten – Objekte, Objektbibliothek und Ebenen des Gartenplans (Modulkonzept M02.02), Etappe MG10.

import Foundation
import SwiftData

/// Ein gezeichnetes Objekt. Beete sind nur verknüpft: Name und Pflanzen bleiben beim Beet.
@Model
final class Planobjekt {
    var kennung: UUID = UUID()
    /// Planwerte als JSON; so bleiben Form und Punkte zusammen.
    var daten: Data = Data()
    var angelegtAm: Date = Date.now
    var garten: Garten?
    var beet: Beet?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var werte: Planwerte {
        get {
            var w = (try? JSONDecoder().decode(Planwerte.self, from: daten)) ?? Planwerte()
            (w.id, w.beet) = (kennung, beet?.kennung)
            return w
        }
        set { daten = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }
}

enum Planherkunft: String, CaseIterable, Identifiable, Codable, Sendable {
    case geschaetzt, gemessen, unterlagen

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .geschaetzt: "Geschätzt"
        case .gemessen: "Gemessen"
        case .unterlagen: "Aus Unterlagen"
        }
    }
}

enum Planfarbe: String, CaseIterable, Identifiable, Codable, Sendable {
    case rot, orange, gelb, gruen, blau, violett, braun, grau

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .rot: "Rot"
        case .orange: "Orange"
        case .gelb: "Gelb"
        case .gruen: "Grün"
        case .blau: "Blau"
        case .violett: "Violett"
        case .braun: "Braun"
        case .grau: "Grau"
        }
    }
}

/// Alles, was ein Planobjekt ausmacht, als Wert: für Bearbeiten, Rückgängig und Sicherung.
struct Planwerte: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    /// Kennung der Objektart.
    var art = Objektart.eigenes.id
    var name = ""
    var umriss = Umriss()
    /// In Metern; `nil` = unbekannt.
    var hoehe: Double?
    var material = ""
    var farbe: Planfarbe?
    var ebene = Ebenenart.nutzflaechen.rawValue
    var herkunft = Planherkunft.geschaetzt
    /// ± cm; `nil` = unbekannt.
    var genauigkeit: Double?
    var notiz = ""
    var gesperrt = false
    /// Höhere Zahl liegt innerhalb der Ebene weiter oben.
    var rang = 0
    var beet: UUID?

    init() {}

    init(_ art: Objektart, bei p: Planpunkt) {
        (self.art, ebene) = (art.id, art.ebene.rawValue)
        (umriss.form, umriss.x, umriss.y, umriss.breite, umriss.tiefe) = (art.form, p.x, p.y, art.breite, art.tiefe)
        if art.form == .linie { umriss.punkte = [Planpunkt(-art.tiefe / 2, 0), Planpunkt(art.tiefe / 2, 0)] }
    }

    var objektart: Objektart { Objektart.mit(art) }
    var planfarbe: Planfarbe { farbe ?? objektart.farbe }
    /// Ohne eigenen Namen heißt ein Objekt wie seine Art.
    var bezeichnung: String { name.isEmpty ? objektart.name : name }
}

// MARK: - Ebenen

/// Mitgelieferte Ebenen GP-L01 bis GP-L15 in der Reihenfolge von unten nach oben.
/// Hintergrundbild, Schatten und Planungsänderungen kommen mit MG13 dazu.
enum Ebenenart: String, CaseIterable, Codable, Sendable {
    case grundstueck, nutzflaechen, wege, gebaeude, grenzen, wasser, beete, pflanzen, gehoelze, ausstattung, bewaesserung, technik, bemassung, beschriftung

    var bezeichnung: String {
        switch self {
        case .grundstueck: "Grundstück"
        case .nutzflaechen: "Nutzflächen"
        case .wege: "Wege"
        case .gebaeude: "Gebäude"
        case .grenzen: "Grenzen und Zäune"
        case .wasser: "Wasser"
        case .beete: "Beete"
        case .pflanzen: "Pflanzen"
        case .gehoelze: "Gehölze"
        case .ausstattung: "Ausstattung"
        case .bewaesserung: "Bewässerung"
        case .technik: "Technik"
        case .bemassung: "Bemaßung"
        case .beschriftung: "Beschriftung"
        }
    }
}

struct Planebene: Codable, Equatable, Identifiable, Sendable {
    var id: String
    /// Nur bei eigenen Ebenen; mitgelieferte heißen nach ihrer Art.
    var name = ""
    var sichtbar = true
    var gesperrt = false

    var eigen: Bool { Ebenenart(rawValue: id) == nil }
    var bezeichnung: String { Ebenenart(rawValue: id)?.bezeichnung ?? name }

    static let standard = Ebenenart.allCases.map { Planebene(id: $0.rawValue) }

    /// Gespeicherte Ebenen in ihrer Reihenfolge, fehlende mitgelieferte kommen nach oben.
    static func lesen(_ daten: Data?) -> [Planebene] {
        guard let daten, let alle = try? JSONDecoder().decode([Planebene].self, from: daten), !alle.isEmpty else { return standard }
        return alle + standard.filter { s in !alle.contains { $0.id == s.id } }
    }
}

// MARK: - Objektbibliothek

enum Objektgruppe: String, CaseIterable, Identifiable, Sendable {
    case gebaeude = "Gebäude und Grenzen", wege = "Wege und Plätze", beete = "Beete", pflanzen = "Pflanzen", flaechen = "Flächen",
         bewaesserung = "Bewässerung", ausstattung = "Ausstattung", technik = "Technik und Beschriftung"
    var id: String { rawValue }
}

/// Wohin ein Objekt in der Flächenübersicht zählt.
enum Flaechenart: String, CaseIterable, Identifiable, Sendable {
    case gebaeude = "Gebäude", wege = "Wege und Plätze", beete = "Beete", gruen = "Rasen und Wiese", wasser = "Wasser", sonstige = "Sonstige Flächen"
    var id: String { rawValue }
}

/// GP-O01 bis GP-O64, ohne den Nordpfeil (den zeigt der Plan von allein), dazu die Grundstücksgrenze.
/// Breite und Tiefe sind nur Startmaße. Bei Linien ist die Breite die Dicke und die Tiefe die Länge.
struct Objektart: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let gruppe: Objektgruppe
    let ebene: Ebenenart
    let form: Planform
    let breite: Double
    let tiefe: Double
    let farbe: Planfarbe
    /// `nil` = zählt in keiner Flächensumme, z. B. Baumkronen und Leitungen.
    let flaeche: Flaechenart?

    private init(_ id: String, _ name: String, _ gruppe: Objektgruppe, _ ebene: Ebenenart, _ form: Planform, _ breite: Double, _ tiefe: Double,
                 _ farbe: Planfarbe, _ flaeche: Flaechenart? = nil) {
        (self.id, self.name, self.gruppe, self.ebene, self.form) = (id, name, gruppe, ebene, form)
        (self.breite, self.tiefe, self.farbe, self.flaeche) = (breite, tiefe, farbe, flaeche)
    }

    static let alle: [Objektart] = [
        Objektart("grundstueck", "Grundstücksgrenze", .gebaeude, .grundstueck, .rechteck, 20, 20, .grau),
        Objektart("haus", "Haus", .gebaeude, .gebaeude, .rechteck, 10, 8, .rot, .gebaeude),
        Objektart("gartenhaus", "Gartenhaus", .gebaeude, .gebaeude, .rechteck, 3, 3, .braun, .gebaeude),
        Objektart("gewaechshaus", "Gewächshaus", .gebaeude, .gebaeude, .rechteck, 2.5, 3, .blau, .gebaeude),
        Objektart("garage", "Garage", .gebaeude, .gebaeude, .rechteck, 3, 6, .grau, .gebaeude),
        Objektart("carport", "Carport", .gebaeude, .gebaeude, .rechteck, 3, 5, .grau, .gebaeude),
        Objektart("schuppen", "Schuppen", .gebaeude, .gebaeude, .rechteck, 2, 3, .braun, .gebaeude),
        Objektart("mauer", "Mauer", .gebaeude, .grenzen, .linie, 0.25, 4, .grau),
        Objektart("zaun", "Zaun", .gebaeude, .grenzen, .linie, 0.1, 4, .braun),

        Objektart("weg", "Gerader Weg", .wege, .wege, .linie, 1, 4, .grau, .wege),
        Objektart("kurvenweg", "Kurvenweg", .wege, .wege, .linie, 1, 4, .grau, .wege),
        Objektart("treppe", "Treppe", .wege, .wege, .rechteck, 1.5, 1, .grau, .wege),
        Objektart("terrasse", "Terrasse", .wege, .wege, .rechteck, 4, 3, .orange, .wege),
        Objektart("sitzplatz", "Sitzplatz", .wege, .wege, .ellipse, 3, 3, .orange, .wege),
        Objektart("eingang", "Eingang", .wege, .wege, .rechteck, 1.5, 1, .orange, .wege),
        Objektart("tor", "Tor", .wege, .grenzen, .rechteck, 1.25, 0.25, .braun),
        Objektart("pergola", "Pergola", .wege, .ausstattung, .rechteck, 3, 3, .braun),

        Objektart("gemuesebeet", "Gemüsebeet", .beete, .beete, .rechteck, 1.25, 3, .braun, .beete),
        Objektart("staudenbeet", "Staudenbeet", .beete, .beete, .rechteck, 1.5, 3, .violett, .beete),
        Objektart("hochbeet", "Hochbeet", .beete, .beete, .rechteck, 1, 2, .braun, .beete),
        Objektart("fruehbeet", "Frühbeet", .beete, .beete, .rechteck, 1, 1.5, .blau, .beete),
        Objektart("kraeuterbeet", "Kräuterbeet", .beete, .beete, .rechteck, 1, 1.5, .gruen, .beete),
        Objektart("baumscheibe", "Baumscheibe", .beete, .beete, .ellipse, 1, 1, .braun, .beete),
        Objektart("pflanzgefaess", "Pflanzgefäß", .beete, .beete, .ellipse, 0.5, 0.5, .orange, .beete),
        Objektart("obstbeet", "Obstbeet", .beete, .beete, .rechteck, 1.5, 3, .rot, .beete),

        Objektart("laubbaum", "Laubbaum", .pflanzen, .gehoelze, .ellipse, 5, 5, .gruen),
        Objektart("nadelbaum", "Nadelbaum", .pflanzen, .gehoelze, .ellipse, 4, 4, .gruen),
        Objektart("obstbaum", "Obstbaum", .pflanzen, .gehoelze, .ellipse, 4, 4, .gruen),
        Objektart("strauch", "Strauch", .pflanzen, .gehoelze, .ellipse, 1.5, 1.5, .gruen),
        Objektart("hecke", "Hecke", .pflanzen, .gehoelze, .linie, 0.75, 4, .gruen),
        Objektart("kletterpflanze", "Kletterpflanze", .pflanzen, .pflanzen, .rechteck, 1, 0.25, .gruen),
        Objektart("solitaerstaude", "Solitäre Staude", .pflanzen, .pflanzen, .ellipse, 0.75, 0.75, .violett),
        Objektart("pflanzgruppe", "Pflanzgruppe", .pflanzen, .pflanzen, .ellipse, 1.5, 1, .violett),

        Objektart("rasen", "Rasen", .flaechen, .nutzflaechen, .rechteck, 6, 6, .gruen, .gruen),
        Objektart("wiese", "Wiese", .flaechen, .nutzflaechen, .rechteck, 6, 6, .gruen, .gruen),
        Objektart("wildnis", "Wildnisfläche", .flaechen, .nutzflaechen, .rechteck, 3, 3, .gruen, .sonstige),
        Objektart("kies", "Kiesfläche", .flaechen, .nutzflaechen, .rechteck, 3, 3, .grau, .sonstige),
        Objektart("mulch", "Mulchfläche", .flaechen, .nutzflaechen, .rechteck, 2, 2, .braun, .sonstige),
        Objektart("kompost", "Kompost", .flaechen, .nutzflaechen, .rechteck, 1, 1, .braun, .sonstige),
        Objektart("teich", "Teich", .flaechen, .wasser, .ellipse, 3, 2, .blau, .wasser),
        Objektart("bach", "Bachlauf", .flaechen, .wasser, .linie, 0.5, 4, .blau, .wasser),

        Objektart("wasserhahn", "Wasserhahn", .bewaesserung, .bewaesserung, .ellipse, 0.25, 0.25, .blau),
        Objektart("regentonne", "Regentonne", .bewaesserung, .bewaesserung, .ellipse, 0.75, 0.75, .blau),
        Objektart("zisterne", "Zisterne", .bewaesserung, .bewaesserung, .ellipse, 2, 2, .blau),
        Objektart("pumpe", "Pumpe", .bewaesserung, .bewaesserung, .rechteck, 0.5, 0.5, .blau),
        Objektart("ventil", "Ventil", .bewaesserung, .bewaesserung, .rechteck, 0.25, 0.25, .blau),
        Objektart("regner", "Regner", .bewaesserung, .bewaesserung, .ellipse, 0.25, 0.25, .blau),
        Objektart("tropfleitung", "Tropfleitung", .bewaesserung, .bewaesserung, .linie, 0.05, 3, .blau),
        Objektart("wasserleitung", "Wasserleitung", .bewaesserung, .bewaesserung, .linie, 0.05, 3, .blau),

        Objektart("bank", "Bank", .ausstattung, .ausstattung, .rechteck, 1.5, 0.5, .braun),
        Objektart("tisch", "Tisch", .ausstattung, .ausstattung, .rechteck, 1.5, 0.75, .braun),
        Objektart("grillplatz", "Grillplatz", .ausstattung, .ausstattung, .ellipse, 1.5, 1.5, .rot),
        Objektart("hochbeetabdeckung", "Hochbeetabdeckung", .ausstattung, .ausstattung, .rechteck, 1, 2, .grau),
        Objektart("rankhilfe", "Rankhilfe", .ausstattung, .ausstattung, .rechteck, 1, 0.1, .braun),
        Objektart("sonnenschirm", "Sonnenschirm", .ausstattung, .ausstattung, .ellipse, 3, 3, .gelb),
        Objektart("spielbereich", "Spielbereich", .ausstattung, .ausstattung, .rechteck, 3, 3, .gelb),
        Objektart("geraeteplatz", "Geräteplatz", .ausstattung, .ausstattung, .rechteck, 1, 1, .grau),

        Objektart("messpunkt", "Messpunkt", .technik, .bemassung, .ellipse, 0.2, 0.2, .rot),
        Objektart("bemassung", "Bemaßung", .technik, .bemassung, .linie, 0.04, 3, .rot),
        Objektart("text", "Text", .technik, .beschriftung, .rechteck, 2, 0.5, .grau),
        Objektart("sensor", "Sensor", .technik, .technik, .ellipse, 0.25, 0.25, .orange),
        Objektart("leuchte", "Leuchte", .technik, .technik, .ellipse, 0.25, 0.25, .gelb),
        Objektart("stromleitung", "Stromleitung", .technik, .technik, .linie, 0.05, 3, .orange),
        eigenes
    ]

    static let eigenes = Objektart("eigenes", "Eigenes Objekt", .technik, .ausstattung, .rechteck, 1, 1, .grau)

    private static let nachId = Dictionary(uniqueKeysWithValues: alle.map { ($0.id, $0) })
    static func mit(_ id: String) -> Objektart { nachId[id] ?? eigenes }

    func passt(zu suche: String) -> Bool {
        let s = sauber(suche)
        return s.isEmpty || name.localizedStandardContains(s) || gruppe.rawValue.localizedStandardContains(s)
    }

    /// Passende Art zu den Typen eines Beetes.
    static func fuer(_ beet: Beet) -> Objektart {
        let paare: [(BeetTyp, String)] = [(.hochbeet, "hochbeet"), (.fruehbeet, "fruehbeet"), (.topfgruppe, "pflanzgefaess"), (.kraeuter, "kraeuterbeet"),
                                          (.stauden, "staudenbeet"), (.rosen, "staudenbeet"), (.obst, "obstbeet")]
        return mit(paare.first { beet.beetTypen.contains($0.0) }?.1 ?? "gemuesebeet")
    }
}
