// Mein Garten – Geometrie für Gartenplan und Pflanzplan (Modulkonzept M02.02), Etappe MG10.
// Längen im Gartenplan in Metern, Ursprung oben links, y nach unten. Zoomen ändert nur die Darstellung, nie die Maße.

import CoreGraphics
import Foundation

struct Planpunkt: Codable, Hashable, Sendable {
    var x: Double
    var y: Double

    init(_ x: Double, _ y: Double) { (self.x, self.y) = (x, y) }
    init(_ p: CGPoint) { (x, y) = (p.x, p.y) }

    var cg: CGPoint { CGPoint(x: x, y: y) }
    func abstand(zu p: Planpunkt) -> Double { hypot(p.x - x, p.y - y) }
}

enum Planform: String, CaseIterable, Identifiable, Codable, Sendable {
    case rechteck, ellipse, polygon, linie

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .rechteck: "Rechteck"
        case .ellipse: "Kreis oder Ellipse"
        case .polygon: "Eigener Umriss"
        case .linie: "Linie"
        }
    }
}

/// Form und Lage eines Objekts. Mittelpunkt, Maße ohne Drehung und die Drehung im Uhrzeigersinn in Grad.
struct Umriss: Codable, Equatable, Sendable {
    var form = Planform.rechteck
    var x = 0.0
    var y = 0.0
    /// Bei einer Linie ihre Dicke, sonst die Breite.
    var breite = 1.0
    /// Bei einer Linie ohne Bedeutung.
    var tiefe = 1.0
    var drehung = 0.0
    /// Nur für Polygon und Linie, bezogen auf den Mittelpunkt und ohne Drehung.
    var punkte: [Planpunkt] = []

    /// Aus gezeichneten Punkten im Plan; der Mittelpunkt ist die Mitte des umgebenden Rechtecks.
    static func gezeichnet(_ p: [Planpunkt], als form: Planform, dicke: Double = 0.1) -> Umriss {
        let (x0, x1) = (p.map(\.x).min() ?? 0, p.map(\.x).max() ?? 0), (y0, y1) = (p.map(\.y).min() ?? 0, p.map(\.y).max() ?? 0)
        let mitte = Planpunkt((x0 + x1) / 2, (y0 + y1) / 2)
        return Umriss(form: form, x: mitte.x, y: mitte.y, breite: form == .linie ? dicke : x1 - x0, tiefe: y1 - y0, drehung: 0,
                      punkte: p.map { Planpunkt($0.x - mitte.x, $0.y - mitte.y) })
    }

    private var lage: CGAffineTransform { CGAffineTransform(translationX: x, y: y).rotated(by: drehung * .pi / 180) }

    /// Der Umriss im Plan, mit Drehung.
    var pfad: CGPath { pfad(lage) }
    /// Ohne Drehung um den Ursprung, für den Pflanzplan.
    var eigenerPfad: CGPath { pfad(.identity) }

    private func pfad(_ t: CGAffineTransform) -> CGPath {
        let rahmen = CGRect(x: -breite / 2, y: -tiefe / 2, width: breite, height: tiefe)
        let p = CGMutablePath()
        switch form {
        case .rechteck: p.addRect(rahmen, transform: t)
        case .ellipse: p.addEllipse(in: rahmen, transform: t)
        case .polygon:
            p.addLines(between: punkte.map(\.cg), transform: t)
            p.closeSubpath()
        case .linie:
            p.addLines(between: punkte.map(\.cg), transform: t)
            return p.copy(strokingWithWidth: max(breite, 0.01), lineCap: .butt, lineJoin: .miter, miterLimit: 4)
        }
        return p
    }

    /// Eckpunkte von Polygon oder Linie im Plan.
    var punkteImPlan: [Planpunkt] { punkte.map { Planpunkt($0.cg.applying(lage)) } }
    var rahmen: CGRect { pfad.boundingBoxOfPath }

    // MARK: Maße

    /// m², waagrecht gemessen. Für eine Linie die Fläche, die sie mit ihrer Dicke bedeckt.
    var flaeche: Double {
        switch form {
        case .rechteck: breite * tiefe
        case .ellipse: .pi * breite * tiefe / 4
        case .polygon: abs(Geometrie.flaeche(punkte))
        case .linie: Geometrie.flaeche(pfad)
        }
    }

    /// Umfang; bei einer Linie ihre Länge.
    var umfang: Double {
        switch form {
        case .rechteck: return 2 * (breite + tiefe)
        case .ellipse:
            let (a, b) = (breite / 2, tiefe / 2)
            return .pi * (3 * (a + b) - ((3 * a + b) * (a + 3 * b)).squareRoot())      // Näherung nach Ramanujan
        case .polygon: return Geometrie.laenge(punkte + punkte.prefix(1))
        case .linie: return Geometrie.laenge(punkte)
        }
    }

    /// „1,2 × 2 m“, bei Linien die Länge.
    var masse: String {
        form == .linie ? "\(Zahleneingabe.text(umfang)) m lang" : "\(Zahleneingabe.text(breite)) × \(Zahleneingabe.text(tiefe)) m"
    }

    /// Ändert Breite und Länge; ein eigener Umriss wächst mit.
    mutating func anpassen(breite b: Double, tiefe t: Double) {
        if form == .polygon, breite > 0, tiefe > 0 { punkte = punkte.map { Planpunkt($0.x * b / breite, $0.y * t / tiefe) } }
        (breite, tiefe) = (b, t)
    }

    /// Streckt eine Linie auf die neue Länge.
    mutating func anpassen(laenge: Double) {
        guard form == .linie, umfang > 0 else { return }
        let f = laenge / umfang
        punkte = punkte.map { Planpunkt($0.x * f, $0.y * f) }
    }

    // MARK: Lage

    /// Verschiebt so, dass linker und oberer Rand auf dem Raster liegen. Die Mitte bleibt im Plan.
    func verschoben(um dx: Double, _ dy: Double, raster: Double?, in plan: CGSize) -> Umriss {
        var neu = self
        let r = rahmen
        func lage(_ wert: Double) -> Double { raster.map { (wert / $0).rounded() * $0 } ?? wert }
        neu.x += lage(r.minX + dx) - r.minX
        neu.y += lage(r.minY + dy) - r.minY
        neu.x = min(max(neu.x, 0), plan.width)
        neu.y = min(max(neu.y, 0), plan.height)
        return neu
    }

    /// Liegt der Punkt auf dem Objekt oder höchstens so weit daneben?
    func trifft(_ p: Planpunkt, spielraum: Double) -> Bool {
        let flaeche = pfad
        if flaeche.contains(p.cg) { return true }
        return flaeche.copy(strokingWithWidth: spielraum * 2, lineCap: .round, lineJoin: .round, miterLimit: 1).contains(p.cg)
    }
}

enum Geometrie {
    /// Mit Vorzeichen, je nach Umlaufsinn.
    static func flaeche(_ p: [Planpunkt]) -> Double {
        guard p.count > 2 else { return 0 }
        return p.indices.reduce(0) { s, i in
            let a = p[i], b = p[(i + 1) % p.count]
            return s + a.x * b.y - b.x * a.y
        } / 2
    }

    static func laenge(_ p: some Collection<Planpunkt>) -> Double { zip(p, p.dropFirst()).reduce(0) { $0 + $1.0.abstand(zu: $1.1) } }

    /// Fläche eines beliebigen Pfades. Überlappungen zählen einmal, Löcher nicht mit.
    static func flaeche(_ pfad: CGPath) -> Double {
        var summe = 0.0, ecken: [Planpunkt] = []
        func abschliessen() { summe += flaeche(ecken); ecken = [] }
        pfad.normalized(using: .winding).flattened(threshold: 0.001).applyWithBlock { e in
            switch e.pointee.type {
            case .moveToPoint: abschliessen(); ecken = [Planpunkt(e.pointee.points[0])]
            case .addLineToPoint: ecken.append(Planpunkt(e.pointee.points[0]))
            default: break
            }
        }
        abschliessen()
        return abs(summe)
    }

    static func vereinigung(_ pfade: [CGPath]) -> CGPath? {
        pfade.dropFirst().reduce(pfade.first) { $0?.union($1) }
    }

    /// Kreuzen sich zwei Seiten, ist der Umriss keine eindeutige Fläche.
    static func kreuztSich(_ p: [Planpunkt]) -> Bool {
        let n = p.count
        guard n > 3 else { return false }
        func seite(_ a: Planpunkt, _ b: Planpunkt, _ c: Planpunkt) -> Double { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }
        for i in 0..<n {
            for j in (i + 1)..<n where j != i + 1 && (j + 1) % n != i {
                let (a, b, c, d) = (p[i], p[(i + 1) % n], p[j], p[(j + 1) % n])
                if seite(a, b, c) * seite(a, b, d) < 0, seite(c, d, a) * seite(c, d, b) < 0 { return true }
            }
        }
        return false
    }

    static func eingerastet(_ p: Planpunkt, raster: Double?) -> Planpunkt {
        guard let raster else { return p }
        return Planpunkt((p.x / raster).rounded() * raster, (p.y / raster).rounded() * raster)
    }
}
