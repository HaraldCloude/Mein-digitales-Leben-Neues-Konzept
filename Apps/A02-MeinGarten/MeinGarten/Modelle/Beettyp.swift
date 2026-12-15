// Mein Garten – Beettypen und Beetvorlagen (Modulkonzept M02.03), Etappe MG4.

import Foundation

/// Beettypen MB-T01 bis MB-T24. Bauform, Nutzung und Standort sind verschiedene Merkmale und gelten zugleich.
enum BeetTyp: String, Mehrfachauswahl, Sendable {
    case hochbeet, fruehbeet, gewaechshaus, folientunnel, huegelbeet, schluesselloch, topfgruppe
    case gemuese, kraeuter, stauden, obst, rosen, mischbeet, steingarten, praerie, waldgarten
    case sonnenbeet, halbschattenbeet, schattenbeet, feuchtbeet, trockenbeet, sandbeet, moorbeet
    /// Aus MG1 übernommen, damit vorhandene Angaben erhalten bleiben.
    case rasen
    case individuell

    enum Merkmal: String, CaseIterable, Identifiable {
        case bauform = "Bauform", nutzung = "Nutzung", standort = "Standort", weiteres = "Weiteres"
        var id: String { rawValue }
        var typen: [BeetTyp] { BeetTyp.allCases.filter { $0.merkmal == self } }
    }

    var merkmal: Merkmal {
        switch self {
        case .hochbeet, .fruehbeet, .gewaechshaus, .folientunnel, .huegelbeet, .schluesselloch, .topfgruppe: .bauform
        case .gemuese, .kraeuter, .stauden, .obst, .rosen, .mischbeet, .steingarten, .praerie, .waldgarten: .nutzung
        case .sonnenbeet, .halbschattenbeet, .schattenbeet, .feuchtbeet, .trockenbeet, .sandbeet, .moorbeet: .standort
        case .rasen, .individuell: .weiteres
        }
    }

    var bezeichnung: String {
        switch self {
        case .hochbeet: "Hochbeet"
        case .fruehbeet: "Frühbeet"
        case .gewaechshaus: "Gewächshausbeet"
        case .folientunnel: "Folientunnelbeet"
        case .huegelbeet: "Hügelbeet"
        case .schluesselloch: "Schlüssellochbeet"
        case .topfgruppe: "Topfgruppe"
        case .gemuese: "Gemüsebeet"
        case .kraeuter: "Kräuterbeet"
        case .stauden: "Staudenbeet"
        case .obst: "Obstbeet"
        case .rosen: "Rosenbeet"
        case .mischbeet: "Mischbeet"
        case .steingarten: "Steingartenbeet"
        case .praerie: "Präriebeet"
        case .waldgarten: "Waldgartenbeet"
        case .sonnenbeet: "Sonnenbeet"
        case .halbschattenbeet: "Halbschattenbeet"
        case .schattenbeet: "Schattenbeet"
        case .feuchtbeet: "Feuchtbeet"
        case .trockenbeet: "Trockenbeet"
        case .sandbeet: "Sandbeet"
        case .moorbeet: "Moorbeet"
        case .rasen: "Rasen"
        case .individuell: "Individuell"
        }
    }

    /// Übernahme der Art aus MG1 bis MG3. „Beet“ sagte nichts Genaueres aus.
    static func ausAlterArt(_ art: String) -> Set<BeetTyp> {
        switch art {
        case "hochbeet": [.hochbeet]
        case "gewaechshaus": [.gewaechshaus]
        case "topf": [.topfgruppe]
        case "rasen": [.rasen]
        case "sonstiges": [.individuell]
        default: []
        }
    }
}

/// Mitgelieferte Vorlagen MB-VL01 bis MB-VL23. Sie füllen nur Felder vor und empfehlen keine Pflanzen.
/// MB-VL24 „Leere Vorlage“ ist das Formular ohne Vorlage.
struct MitgelieferteVorlage: Identifiable, Hashable {
    var name: String
    var typen: Set<BeetTyp> = []
    var lage: BeetLage?
    var ziel = ""

    var id: String { name }

    static let alle: [MitgelieferteVorlage] = [
        .init(name: "Gemüse-Reihenbeet", typen: [.gemuese], ziel: "Gemüse in Reihen"),
        .init(name: "Gemüse-Mischbeet", typen: [.gemuese, .mischbeet], ziel: "Gemüse gemischt"),
        .init(name: "Salatbeet", typen: [.gemuese], ziel: "Salat"),
        .init(name: "Wurzelgemüsebeet", typen: [.gemuese], ziel: "Wurzelgemüse"),
        .init(name: "Kohlbeet", typen: [.gemuese], ziel: "Kohl"),
        .init(name: "Hülsenfruchtbeet", typen: [.gemuese], ziel: "Hülsenfrüchte"),
        .init(name: "Tomatenbeet", typen: [.gemuese], ziel: "Tomaten"),
        .init(name: "Kürbisbeet", typen: [.gemuese], ziel: "Kürbis"),
        .init(name: "Kräuterbeet", typen: [.kraeuter], ziel: "Kräuter"),
        .init(name: "Hochbeet Gemüse", typen: [.hochbeet, .gemuese], ziel: "Gemüse"),
        .init(name: "Frühbeet", typen: [.fruehbeet]),
        .init(name: "Gewächshausbeet", typen: [.gewaechshaus]),
        .init(name: "Sonnenstauden", typen: [.stauden, .sonnenbeet], lage: .sonne, ziel: "Stauden"),
        .init(name: "Halbschattenstauden", typen: [.stauden, .halbschattenbeet], lage: .halbschatten, ziel: "Stauden"),
        .init(name: "Schattenstauden", typen: [.stauden, .schattenbeet], lage: .schatten, ziel: "Stauden"),
        .init(name: "Hosta-Farn-Beet", typen: [.stauden, .schattenbeet], lage: .schatten, ziel: "Hosta und Farne"),
        .init(name: "Trockenstauden", typen: [.stauden, .trockenbeet], ziel: "Stauden"),
        .init(name: "Feuchtstauden", typen: [.stauden, .feuchtbeet], ziel: "Stauden"),
        .init(name: "Präriebeet", typen: [.praerie]),
        .init(name: "Insektenfreundliches Beet", ziel: "Insektenfreundlich"),
        .init(name: "Rosenbegleitbeet", typen: [.rosen, .stauden], ziel: "Rosen mit Begleitstauden"),
        .init(name: "Obstunterpflanzung", typen: [.obst], ziel: "Unterpflanzung von Obst"),
        .init(name: "Pflegeleichtes Beet", ziel: "Pflegeleicht"),
    ]
}
