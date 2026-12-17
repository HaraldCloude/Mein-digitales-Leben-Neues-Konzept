// Mein Garten – Pflanzplan eines Beetes (Modulkonzept M02.03), Etappe MG10.
// Geplante Plätze sind kein Bestand: Was wirklich im Beet steht, führen Pflanzen und Anbauplan.

import CoreGraphics
import Foundation
import SwiftData

/// Gleiche Pflanzen, die zusammen geplant sind, mit allen Plätzen.
@Model
final class Pflanzgruppe {
    var kennung: UUID = UUID()
    var name: String = ""
    var sorte: String = ""
    /// Kennung des gewählten Steckbriefs; leer = die App sucht nach dem Namen.
    var steckbrief: String = ""
    /// Abstand zur gleichen Pflanze in cm; `nil` = unbekannt.
    var abstand: Double?
    /// Gilt für dieses Jahr, mehrjährige Pflanzen auch für alle späteren.
    var jahr: Int = 0
    var mehrjaehrig: Bool = false
    var notiz: String = ""
    /// [Planpunkt] als JSON: cm ab der Beetmitte, ohne die Drehung des Beetes.
    var plaetze: Data = Data()
    var angelegtAm: Date = Date.now
    var beet: Beet?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var werte: Pflanzwerte {
        get {
            Pflanzwerte(id: kennung, name: name, sorte: sorte, steckbrief: steckbrief, abstand: abstand, jahr: jahr, mehrjaehrig: mehrjaehrig,
                        notiz: notiz, plaetze: (try? JSONDecoder().decode([Planpunkt].self, from: plaetze)) ?? [])
        }
        set {
            (name, sorte, steckbrief, abstand) = (newValue.name, newValue.sorte, newValue.steckbrief, newValue.abstand)
            (jahr, mehrjaehrig, notiz) = (newValue.jahr, newValue.mehrjaehrig, newValue.notiz)
            plaetze = (try? JSONEncoder().encode(newValue.plaetze)) ?? Data()
        }
    }
}

struct Pflanzwerte: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    var sorte = ""
    var steckbrief = ""
    var abstand: Double?
    var jahr = 0
    var mehrjaehrig = false
    var notiz = ""
    var plaetze: [Planpunkt] = []

    func gilt(_ j: Int) -> Bool { mehrjaehrig ? jahr <= j : jahr == j }
    var bezeichnung: String { sorte.isEmpty ? name : "\(name) (\(sorte))" }
    func steckbrief(in bibliothek: Bibliothek) -> Steckbrief? { bibliothek[steckbrief] ?? bibliothek.finde(name) }
}

// MARK: - Plätze berechnen

/// Reihen in einem Beet. Alle Längen in cm; der Randabstand gilt bis zur Pflanzenmitte.
struct Pflanzmuster: Equatable {
    /// Abstand in der Reihe.
    var pflanzabstand = 30.0
    var reihenabstand = 30.0
    var rand = 15.0
    /// Reihen laufen von oben nach unten statt von links nach rechts.
    var laengs = false
    /// Jede zweite Reihe um einen halben Abstand verschoben.
    var versetzt = false

    /// Mehr Plätze berechnet die App nicht auf einmal.
    static let hoechstens = 1000

    /// max(0, floor((L − 2r) / a) + 1) aus dem Modulkonzept; ohne Rundungsfehler bei glatten Maßen.
    static func anzahl(laenge: Double, rand: Double, abstand: Double) -> Int {
        guard abstand > 0, laenge >= 2 * rand else { return 0 }
        return Int(min(((laenge - 2 * rand) / abstand + 1e-6).rounded(.down) + 1, Double(hoechstens) + 1))
    }

    /// Alle Plätze im Beet, Reihe für Reihe. Außerhalb des Umrisses und zu nah am Rand entfällt ein Platz.
    func plaetze(in beet: Umriss) -> [Planpunkt] {
        let (b, t) = (beet.breite * 100, beet.tiefe * 100)
        let (lang, quer) = laengs ? (t, b) : (b, t)
        let reihen = Self.anzahl(laenge: quer, rand: rand, abstand: reihenabstand)
        guard reihen > 0, Self.anzahl(laenge: lang, rand: rand, abstand: pflanzabstand) > 0 else { return [] }
        var ergebnis: [Planpunkt] = []
        for r in 0..<reihen {
            let einzug = versetzt && r % 2 == 1 ? pflanzabstand / 2 : 0
            let n = Self.anzahl(laenge: lang - einzug, rand: rand, abstand: pflanzabstand)
            for i in 0..<n {
                let a = rand + einzug + Double(i) * pflanzabstand - lang / 2, q = rand + Double(r) * reihenabstand - quer / 2
                let p = laengs ? Planpunkt(q, a) : Planpunkt(a, q)
                if beet.form == .rechteck || Self.innen(p, beet, rand: rand) { ergebnis.append(p) }
                if ergebnis.count == Self.hoechstens { return ergebnis }
            }
        }
        return ergebnis
    }

    /// Liegt der Platz im Beet, mit dem Randabstand rundherum?
    static func innen(_ p: Planpunkt, _ beet: Umriss, rand: Double = 0) -> Bool {
        let pfad = beet.eigenerPfad
        guard rand > 0 else { return Umriss(form: beet.form, breite: beet.breite, tiefe: beet.tiefe, punkte: beet.punkte).trifft(Planpunkt(p.x / 100, p.y / 100), spielraum: 0.001) }
        guard pfad.contains(CGPoint(x: p.x / 100, y: p.y / 100)) else { return false }
        return (0..<16).allSatisfy { i in
            let w = Double(i) * .pi / 8
            return pfad.contains(CGPoint(x: (p.x + cos(w) * (rand - 0.01)) / 100, y: (p.y + sin(w) * (rand - 0.01)) / 100))
        }
    }

    /// Lässt Plätze aus, an denen schon etwas zu nah steht, und nimmt höchstens so viele wie gewünscht.
    func freiePlaetze(in beet: Umriss, neben gruppen: [Pflanzwerte], hoechstens n: Int? = nil) -> [Planpunkt] {
        let eigen = min(pflanzabstand, reihenabstand)
        let frei = plaetze(in: beet).filter { p in
            !gruppen.contains { g in
                let noetig = g.abstand.map { (eigen + $0) / 2 } ?? eigen / 2
                return g.plaetze.contains { $0.abstand(zu: p) < noetig - 0.5 }
            }
        }
        return Array(frei.prefix(n ?? .max))
    }
}

// MARK: - Prüfen

/// Hinweise zum Pflanzplan. Sie verbieten nichts.
struct Pflanzpruefung: Equatable {
    struct Enge: Equatable, Identifiable {
        let a: String
        let b: String
        /// Kleinster gefundener und empfohlener Abstand in cm.
        var abstand: Double
        let noetig: Double
        var stellen = 1
        var id: String { "\(a)|\(b)" }

        var text: String {
            let wer = a == b ? "\(a) steht" : "\(a) und \(b) stehen"
            return "\(wer) \(stellen == 1 ? "an einer Stelle" : "an \(stellen) Stellen") zu eng: \(Zahleneingabe.text(abstand.rounded())) statt \(Zahleneingabe.text(noetig.rounded())) cm."
        }
    }

    private(set) var zuEng: [Enge] = []
    /// Namen mit Plätzen außerhalb des Beetes.
    private(set) var ausserhalb: [String] = []
    /// Ohne eingetragenen Abstand, deshalb nicht geprüft.
    private(set) var ohneAbstand: [String] = []

    init(_ gruppen: [Pflanzwerte], in beet: Umriss) {
        ohneAbstand = gruppen.filter { $0.abstand == nil && !$0.plaetze.isEmpty }.map(\.bezeichnung)
        ausserhalb = gruppen.filter { g in g.plaetze.contains { !Pflanzmuster.innen($0, beet) } }.map(\.bezeichnung)
        let bekannt = gruppen.compactMap { g in g.abstand.map { (g, $0) } }
        for (i, (a, abstandA)) in bekannt.enumerated() {
            for (j, (b, abstandB)) in bekannt.enumerated() where j >= i {
                let noetig = (abstandA + abstandB) / 2
                var naechster = Double.infinity, stellen = 0
                for (m, p) in a.plaetze.enumerated() {
                    for q in i == j ? a.plaetze[(m + 1)...] : b.plaetze[...] {
                        let d = p.abstand(zu: q)
                        // Ein halber Zentimeter Spielraum für gerundete Plätze.
                        if d < noetig - 0.5 { (naechster, stellen) = (min(naechster, d), stellen + 1) }
                    }
                }
                if stellen > 0 { zuEng.append(Enge(a: a.bezeichnung, b: b.bezeichnung, abstand: naechster, noetig: noetig, stellen: stellen)) }
            }
        }
    }

    var leer: Bool { zuEng.isEmpty && ausserhalb.isEmpty && ohneAbstand.isEmpty }
}

extension Steckbrief {
    /// Die eigene Angabe „30 cm“ oder „30–40 cm“ als Zahl; bei einer Spanne der größere Wert. `nil` = keine klare Angabe.
    var abstandInCm: Double? {
        guard let text = abstand?.replacing(",", with: "."),
              let treffer = text.wholeMatch(of: /\s*(?:(\d+(?:\.\d+)?)\s*(?:-|–|bis|x|×)\s*)?(\d+(?:\.\d+)?)\s*(cm|m)\s*/) else { return nil }
        let zahlen = [treffer.1.map(String.init), String(treffer.2)].compactMap { $0.flatMap(Double.init) }
        return zahlen.max().map { $0 * (treffer.3 == "m" ? 100 : 1) }.flatMap { (1...2000).contains($0) ? $0 : nil }
    }
}
