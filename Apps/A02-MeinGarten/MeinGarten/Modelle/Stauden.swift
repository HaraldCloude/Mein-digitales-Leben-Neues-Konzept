// Mein Garten – Stauden (Modulkonzept M02.06): Blütenfarben, Laub, Blühbeobachtungen und eigene Kombinationen, Etappe MG11.
// Eine Kombination ist ein Entwurf: Bestand, Beete und Pflanzplan ändern sich dadurch nie.

import Foundation
import SwiftData

enum Bluetenfarbe: String, CaseIterable, Identifiable, Codable, Sendable {
    case weiss, gelb, orange, rot, rosa, purpur, violett, blau, gruen, braun

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .weiss: "weiß"
        case .gruen: "grün"
        default: rawValue
        }
    }

    private var woerter: [String] {
        switch self {
        case .weiss: ["weiß", "weiss", "creme"]
        case .gelb: ["gelb", "gold"]
        case .rosa: ["rosa", "pink"]
        case .violett: ["violett", "lila"]
        case .gruen: ["grün"]
        default: [rawValue]
        }
    }

    /// Alle genannten Farben in der Reihenfolge des Textes.
    static func lesen(_ text: String) -> [Bluetenfarbe] {
        let t = text.lowercased()
        return allCases.compactMap { f in f.woerter.compactMap { t.firstRange(of: $0)?.lowerBound }.min().map { (f, $0) } }
            .sorted { $0.1 < $1.1 }.map(\.0)
    }

    static func text(_ farben: [Bluetenfarbe]) -> String? { farben.isEmpty ? nil : farben.map(\.bezeichnung).joined(separator: ", ") }
}

enum Laubart: String, CaseIterable, Identifiable, Codable, Sendable {
    case immergruen, wintergruen, sommergruen

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .immergruen: "immergrün"
        case .wintergruen: "wintergrün"
        case .sommergruen: "sommergrün"
        }
    }

    static func lesen(_ text: String) -> Laubart? { allCases.first { text.lowercased().contains($0.bezeichnung) } }
}

extension Steckbrief {
    private static let farngattungen: Set<String> = ["adiantum", "asplenium", "athyrium", "blechnum", "cyrtomium", "cystopteris", "dryopteris", "gymnocarpium",
                                                     "matteuccia", "onoclea", "osmunda", "phegopteris", "polypodium", "polystichum", "thelypteris"]

    var gattung: String { botanisch.lowercased().split(whereSeparator: \.isWhitespace).first.map(String.init) ?? "" }
    /// Farne blühen nie; eine fehlende Blütezeit ist dort keine Lücke im Wissen.
    var istFarn: Bool { Self.farngattungen.contains(gattung) || (botanisch.isEmpty && name.lowercased().hasSuffix("farn")) }

    /// Angenommene Stückzahl je m²: die eigene Angabe, sonst aus dem eigenen Pflanzabstand im Quadrat gerechnet.
    var dichteAngenommen: (wert: Double, herkunft: String)? {
        if let dichte { return (dichte, "laut Steckbrief") }
        return abstandInCm.map { ((1_000_000 / ($0 * $0)).rounded() / 100, "aus \(Zahleneingabe.text($0)) cm Pflanzabstand") }
    }
}

// MARK: - Beobachtete Blüte

/// Von wann bis wann eine Pflanze wirklich geblüht hat. Die Blütezeit im Steckbrief bleibt davon unberührt.
@Model
final class Bluehbeobachtung {
    var kennung: UUID = UUID()
    var beginn: Date = Date.now
    /// `nil` = blüht noch oder Ende nicht notiert.
    var ende: Date?
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var pflanze: Pflanze?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var jahr: Int { Calendar.current.component(.year, from: beginn) }

    /// Ohne Ende gilt sie im laufenden Jahr als blühend.
    func bluehtNoch(_ jetzt: Date = Date()) -> Bool { ende == nil && jahr == Calendar.current.component(.year, from: jetzt) }

    /// Monate des Jahres, in denen sie geblüht hat. Ohne Ende zählt ein früheres Jahr nur den ersten Monat, das laufende bis heute.
    func monate(in jahr: Int, jetzt: Date = Date()) -> Set<Int> {
        let k = Calendar.current
        func nummer(_ d: Date) -> Int { k.component(.year, from: d) * 12 + k.component(.month, from: d) - 1 }
        let von = nummer(beginn), bis = max(von, ende.map(nummer) ?? (bluehtNoch(jetzt) ? nummer(jetzt) : von))
        return Set((von...bis).filter { $0 / 12 == jahr }.map { $0 % 12 + 1 })
    }

    /// „3. Juni bis 10. August“
    var zeitraum: String {
        func text(_ d: Date) -> String { d.formatted(.dateTime.day().month(.wide)) }
        if let ende { return Calendar.current.isDate(beginn, inSameDayAs: ende) ? text(beginn) : "\(text(beginn)) bis \(text(ende))" }
        return "ab \(text(beginn))"
    }
}

struct BluehEntwurf: Equatable {
    var beginn = Date()
    var verblueht = false
    var ende = Date()
    var notiz = ""

    init() {}

    init(_ b: Bluehbeobachtung) { (beginn, verblueht, ende, notiz) = (b.beginn, b.ende != nil, b.ende ?? Date(), b.notiz) }

    /// Nicht in der Zukunft, Ende nicht vor dem Beginn und höchstens ein Jahr später.
    var gueltig: Bool {
        let k = Calendar.current, von = k.startOfDay(for: beginn), bis = k.startOfDay(for: ende)
        return von <= Date() && (!verblueht || (bis >= von && bis <= Date() && bis.timeIntervalSince(von) < 366 * 86_400))
    }

    func uebertragen(auf b: Bluehbeobachtung) { (b.beginn, b.ende, b.notiz) = (beginn, verblueht ? ende : nil, sauber(notiz)) }
}

// MARK: - Kombinationen

/// Die Aufgabe einer Pflanze in einer Kombination, keine Eigenschaft der Art.
enum Gestaltungsrolle: String, CaseIterable, Identifiable, Codable, Sendable {
    case leit, begleit, fuell, boden, struktur, streu, saison, andere

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .leit: "Leitstaude"
        case .begleit: "Begleitstaude"
        case .fuell: "Füllstaude"
        case .boden: "Bodendecker"
        case .struktur: "Strukturpflanze"
        case .streu: "Streupflanze"
        case .saison: "Saisonakzent"
        case .andere: "Andere Aufgabe"
        }
    }

    var erklaerung: String {
        switch self {
        case .leit: "fällt auf und gibt den Ton an"
        case .begleit: "umspielt die Leitstaude"
        case .fuell: "schließt Lücken, oft nur in den ersten Jahren"
        case .boden: "bedeckt niedrig den Boden"
        case .struktur: "gibt dem Beet Halt, auch außerhalb der Blüte"
        case .streu: "steht einzeln verteilt dazwischen"
        case .saison: "hat ihren Auftritt nur kurz"
        case .andere: "was du festlegst"
        }
    }
}

struct Mischungsteil: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    /// Kennung des Steckbriefs.
    var steckbrief = ""
    var rolle = Gestaltungsrolle.begleit
    /// Anteil an der Fläche in Prozent.
    var anteil: Double?
    /// Eigene Annahme, Stück je m²; `nil` = die aus dem Steckbrief.
    var dichte: Double?
    /// Feste Stückzahl statt der Rechnung, z. B. für Streupflanzen.
    var stueck: Int?

    func steckbrief(in bibliothek: Bibliothek) -> Steckbrief? { bibliothek[steckbrief] ?? bibliothek.finde(name) }

    /// Fläche × Anteil × Dichte, aufgerundet. `stueck` ist `nil`, wenn eine Zahl fehlt; dann sagt der Text, welche.
    func rechnung(flaeche: Double?, _ s: Steckbrief?) -> (stueck: Int?, text: String) {
        if let stueck { return (stueck, "fest eingetragen") }
        guard let flaeche else { return (nil, "Für die Stückzahl fehlt die Fläche.") }
        guard let anteil else { return (nil, "Für die Stückzahl fehlt der Anteil an der Fläche.") }
        guard let d = dichte.map({ (wert: $0, herkunft: "eigene Annahme") }) ?? s?.dichteAngenommen else { return (nil, "Für die Stückzahl fehlt, wie viele auf einen m² kommen.") }
        let genau = flaeche * anteil / 100 * d.wert, rund = Int((genau - 1e-6).rounded(.up))
        let z = Zahleneingabe.text
        let gerundet = abs(genau - Double(rund)) < 0.005 ? "\(rund)" : "\(z(genau)), aufgerundet \(rund)"
        return (rund, "\(z(flaeche)) m² × \(z(anteil)) % × \(z(d.wert)) Stück je m² (\(d.herkunft)) = \(gerundet)")
    }
}

/// Alle Angaben einer Kombination. Neue Felder müssen freiwillig (`?`) sein, damit ältere Daten lesbar bleiben.
struct Mischungswerte: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    var notiz = ""
    /// Kennung der Gestaltungsidee; leer = ohne.
    var idee = ""
    var flaeche: Double?
    var licht: Lichtbedarf?
    var wasser: Wasserbedarf?
    /// Von allen Seiten zu sehen, dann gehört das Hohe in die Mitte statt nach hinten.
    var rundum = false
    var beet: UUID?
    var teile: [Mischungsteil] = []

    var gestaltungsidee: Gestaltungsidee? { Gestaltungsidee.alle.first { $0.id == idee } }
    var anteile: Double { teile.compactMap(\.anteil).reduce(0, +) }

    /// Summe der bekannten Stückzahlen; `fehlt` zählt Pflanzen ohne Ergebnis.
    func stueckzahl(in bibliothek: Bibliothek) -> (summe: Int, fehlt: Int) {
        let zahlen = teile.map { $0.rechnung(flaeche: flaeche, $0.steckbrief(in: bibliothek)).stueck }
        return (zahlen.compactMap(\.self).reduce(0, +), zahlen.filter { $0 == nil }.count)
    }

    /// Von niedrig nach hoch; ohne bekannte Höhe getrennt.
    func hoehen(in bibliothek: Bibliothek) -> (bekannt: [(name: String, hoehe: Laenge)], unbekannt: [String]) {
        let paare = teile.map { ($0.name, $0.steckbrief(in: bibliothek)?.hoehe) }
        return (paare.compactMap { n, h in h.map { (name: n, hoehe: $0) } }.sorted { ($0.hoehe.bis, $0.name) < ($1.hoehe.bis, $1.name) },
                paare.filter { $0.1 == nil }.map(\.0))
    }
}

@Model
final class Staudenmischung {
    var kennung: UUID = UUID()
    var name: String = ""
    /// Mischungswerte als JSON.
    var daten: Data = Data()
    var angelegtAm: Date = Date.now

    init(_ werte: Mischungswerte, angelegtAm: Date = .now) {
        self.angelegtAm = angelegtAm
        self.werte = werte
    }

    var werte: Mischungswerte {
        get { (try? JSONDecoder().decode(Mischungswerte.self, from: daten)) ?? Mischungswerte(id: kennung, name: name) }
        set { (kennung, name, daten) = (newValue.id, newValue.name, (try? JSONEncoder().encode(newValue)) ?? daten) }
    }
}

struct MischungEntwurf: Equatable {
    private var basis: Mischungswerte
    var name: String
    var flaeche: String
    var notiz: String

    init(_ werte: Mischungswerte = Mischungswerte()) {
        (basis, name, notiz) = (werte, werte.name, werte.notiz)
        flaeche = werte.flaeche.map(Zahleneingabe.text) ?? ""
    }

    var licht: Lichtbedarf? { get { basis.licht } set { basis.licht = newValue } }
    var wasser: Wasserbedarf? { get { basis.wasser } set { basis.wasser = newValue } }
    var rundum: Bool { get { basis.rundum } set { basis.rundum = newValue } }
    var beet: UUID? { get { basis.beet } set { basis.beet = newValue } }
    var idee: String { basis.idee }

    /// Die Idee schlägt Name und Standort vor; was schon eingetragen ist, bleibt.
    mutating func waehlen(idee id: String) {
        if name == basis.gestaltungsidee?.name { name = "" }
        basis.idee = id
        guard let idee = basis.gestaltungsidee else { return }
        if sauber(name).isEmpty { name = idee.name }
        if licht == nil, idee.suche.licht.count == 1 { licht = idee.suche.licht.first }
        if wasser == nil, idee.suche.wasser.count == 1 { wasser = idee.suche.wasser.first }
    }

    /// Übernimmt Fläche und Lage des Beetes, wo noch nichts steht.
    mutating func waehlen(beet neu: Beet?) {
        beet = neu?.kennung
        if sauber(flaeche).isEmpty, let g = neu?.groesse { flaeche = Zahleneingabe.text(g) }
        if licht == nil { licht = neu?.beetLage?.licht }
    }

    var flaecheGueltig: Bool { sauber(flaeche).isEmpty || Zahleneingabe.lesen(flaeche).map { $0 > 0 && $0 <= 100_000 } == true }
    var gueltig: Bool { !sauber(name).isEmpty && flaecheGueltig }

    var werte: Mischungswerte {
        var w = basis
        (w.name, w.notiz, w.flaeche) = (sauber(name), sauber(notiz), Zahleneingabe.lesen(flaeche))
        return w
    }
}

struct TeilEntwurf: Equatable {
    private var basis: Mischungsteil
    var rolle: Gestaltungsrolle
    var fest: Bool
    var anteil: String
    var dichte: String
    var stueck: String

    init(_ t: Mischungsteil) {
        (basis, rolle, fest) = (t, t.rolle, t.stueck != nil)
        (anteil, dichte) = (t.anteil.map(Zahleneingabe.text) ?? "", t.dichte.map(Zahleneingabe.text) ?? "")
        stueck = t.stueck.map(String.init) ?? ""
    }

    private static func zahl(_ text: String, bis: Double) -> Double?? {
        if sauber(text).isEmpty { return .some(nil) }
        return Zahleneingabe.lesen(text).flatMap { $0 > 0 && $0 <= bis ? .some($0) : nil }
    }

    var anteilGueltig: Bool { fest || Self.zahl(anteil, bis: 100) != nil }
    var dichteGueltig: Bool { fest || Self.zahl(dichte, bis: 100) != nil }
    var stueckGueltig: Bool { !fest || Int(sauber(stueck)).map { (1...99_999).contains($0) } == true }
    var gueltig: Bool { anteilGueltig && dichteGueltig && stueckGueltig }

    var werte: Mischungsteil {
        var t = basis
        t.rolle = rolle
        t.stueck = fest ? Int(sauber(stueck)) : nil
        t.anteil = fest ? nil : Self.zahl(anteil, bis: 100) ?? nil
        t.dichte = fest ? nil : Self.zahl(dichte, bis: 100) ?? nil
        return t
    }
}

// MARK: - Suchen und Ideen

extension BeetLage {
    var licht: Lichtbedarf {
        switch self {
        case .sonne: .sonnig
        case .halbschatten: .halbschattig
        case .schatten: .schattig
        }
    }
}

/// Merkmale, nach denen die App Stauden sucht. Eine leere Menge heißt „egal“.
struct Staudensuche: Equatable, Sendable {
    var licht: Set<Lichtbedarf> = []
    var wasser: Set<Wasserbedarf> = []
    var farben: Set<Bluetenfarbe> = []
    var monate: Set<Int> = []
    var laub: Set<Laubart> = []
    /// Höchstens so hoch, in cm.
    var hoechstens: Int?
    /// Botanische Familien oder Gattungen, klein geschrieben; „farn“ meint alle Farne.
    var verwandt: Set<String> = []

    enum Urteil { case passt, teilsUnbekannt, passtNicht }

    var leer: Bool { self == Staudensuche() }

    /// Fehlt eine gesuchte Angabe, behauptet die App nicht, dass die Pflanze passt.
    func urteil(_ s: Steckbrief) -> Urteil {
        var fehlt = false, nein = false
        func pruefen(_ egal: Bool, _ ja: Bool?) {
            guard !egal else { return }
            if let ja { nein = nein || !ja } else { fehlt = true }
        }
        pruefen(licht.isEmpty, s.licht.map(licht.contains))
        pruefen(wasser.isEmpty, s.wasser.map(wasser.contains))
        pruefen(farben.isEmpty, s.istFarn ? false : s.bluetenfarben.map { !farben.isDisjoint(with: $0) })
        pruefen(monate.isEmpty, s.istFarn ? false : s.bluete.map { b in monate.contains(where: b.enthaelt) })
        pruefen(laub.isEmpty, s.laub.map(laub.contains))
        pruefen(hoechstens == nil, s.hoehe.map { $0.bis <= hoechstens ?? .max })
        pruefen(verwandt.isEmpty, verwandt.contains(s.gattung) || verwandt.contains(s.familie?.lowercased() ?? "") || (s.istFarn && verwandt.contains("farn")))
        return nein ? .passtNicht : fehlt ? .teilsUnbekannt : .passt
    }
}

/// Eine Gestaltungsidee beschreibt, wonach man sucht. Sie ist keine geprüfte Pflanzenliste.
struct Gestaltungsidee: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let text: String
    let suche: Staudensuche

    private init(_ id: String, _ name: String, _ text: String, _ suche: Staudensuche = Staudensuche()) { (self.id, self.name, self.text, self.suche) = (id, name, text, suche) }

    static let alle: [Gestaltungsidee] = [
        .init("prachtbeet", "Sonniges Prachtbeet", "Wenige Leitstauden in Gruppen, dazu Begleiter, die vorher und nachher blühen.", .init(licht: [.sonnig], wasser: [.maessig])),
        .init("trockene-sonne", "Trockene Sonne", "Für Plätze, die im Sommer schnell austrocknen.", .init(licht: [.sonnig], wasser: [.trocken])),
        .init("praerie", "Präriebeet", "Gräser und hohe Blütenstauden, locker gemischt statt in festen Gruppen.", .init(licht: [.sonnig], verwandt: ["poaceae", "asteraceae"])),
        .init("kiesbeet", "Kiesbeet", "Lockere Pflanzung auf durchlässigem Boden, zwischen den Pflanzen bleibt Platz.", .init(licht: [.sonnig], wasser: [.trocken])),
        .init("steingarten", "Steingarten", "Niedrige Stauden zwischen Steinen, höchstens etwa 30 cm hoch.", .init(licht: [.sonnig], wasser: [.trocken], hoechstens: 30)),
        .init("lange-bluete", "Blüte ohne Pause", "Von März bis Oktober soll immer etwas blühen. Die Übersicht zeigt, welche Monate noch fehlen.", .init(monate: Set(3...10))),
        .init("gehoelzrand", "Am Gehölzrand", "Der Übergang zwischen Bäumen oder Sträuchern und Wiese, nicht zu trocken.", .init(licht: [.halbschattig], wasser: [.maessig])),
        .init("gehoelzrand-trocken", "Trockener Gehölzrand", "Unter Bäumen nehmen Wurzeln viel Wasser weg.", .init(licht: [.halbschattig], wasser: [.trocken])),
        .init("trockener-schatten", "Trockener Schatten", "Ein schwieriger Platz: wenig Licht und wenig Wasser.", .init(licht: [.schattig], wasser: [.trocken])),
        .init("feuchter-schatten", "Feuchter Schatten", "Schattige Stellen, an denen der Boden selten austrocknet.", .init(licht: [.schattig], wasser: [.feucht])),
        .init("funkien-farne", "Funkien und Farne", "Große Blätter neben feinen Wedeln; hier wirkt das Laub mehr als die Blüte.", .init(verwandt: ["hosta", "farn"])),
        .init("waldstauden", "Wie im Wald", "Pflanzen, die auch in der Natur unter Bäumen wachsen.", .init(licht: [.schattig, .halbschattig], wasser: [.maessig])),
        .init("weiss", "Weißes Beet", "Nur weiße Blüten, dazu viel Grün.", .init(farben: [.weiss])),
        .init("blau-violett", "Blau und Violett", "Kühle Farben, die ineinander übergehen.", .init(farben: [.blau, .violett])),
        .init("warm", "Warme Farben", "Gelb, Orange und Rot.", .init(farben: [.gelb, .orange, .rot])),
        .init("ton-in-ton", "Ton in Ton", "Verwandte Farben von Rosa über Purpur bis Violett.", .init(farben: [.rosa, .purpur, .violett])),
        .init("kontrast", "Farbkontrast", "Blau und Violett neben Gelb und Orange.", .init(farben: [.blau, .violett, .gelb, .orange])),
        .init("fruehling", "Frühling", "Blüten von März bis Mai.", .init(monate: [3, 4, 5])),
        .init("sommer", "Sommer", "Blüten von Juni bis August.", .init(monate: [6, 7, 8])),
        .init("herbst", "Herbst", "Blüten von September bis November.", .init(monate: [9, 10, 11])),
        .init("graeser", "Gräserbeet", "Halme und Horste geben dem Beet auch ohne Blüte eine Form.", .init(verwandt: ["poaceae", "juncaceae", "cyperaceae"])),
        .init("gruen-im-winter", "Grün im Winter", "Pflanzen, die ihr Laub im Winter behalten.", .init(laub: [.immergruen, .wintergruen]))
    ]
}
