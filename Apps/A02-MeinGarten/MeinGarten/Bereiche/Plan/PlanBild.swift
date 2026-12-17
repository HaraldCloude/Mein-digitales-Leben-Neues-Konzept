// Mein Garten – zeichnet den Gartenplan; gleich auf der Planseite und in der kleinen Vorschau beim Garten, Etappe MG10.

import SwiftUI

struct PlanBild {
    let groesse: CGSize
    let nord: Double
    let objekte: [Planwerte]
    var auswahl: UUID?
    /// `nil` = ohne Raster.
    var raster: Double?
    var beschriftung = true
    var masse = false
    /// Gerade gezeichnete oder gemessene Punkte.
    var punkte: [Planpunkt] = []
    var geschlossen = false

    func zeichnen(_ k: inout GraphicsContext, _ a: Abbildung) {
        let blatt = Path(CGRect(origin: .zero, size: groesse)).applying(a.transformation)
        k.fill(blatt, with: .color(.green.opacity(0.06)))
        if let raster { rasterZeichnen(&k, a, raster, blatt) }
        k.stroke(blatt, with: .color(.secondary), lineWidth: 1)
        for o in objekte { zeichnen(o, &k, a) }
        if beschriftung { for o in objekte { beschriften(o, &k, a) } }
        if !punkte.isEmpty { linienzug(&k, a) }
        nordpfeil(&k, blatt.boundingRect)
    }

    private func rasterZeichnen(_ k: inout GraphicsContext, _ a: Abbildung, _ raster: Double, _ blatt: Path) {
        // Zu dichte Linien werden zusammengefasst: 25 cm, 1 m, 5 m, 10 m …
        guard let schritt = [raster, 1, 5, 10, 50, 100].first(where: { $0 >= raster && $0 * a.massstab >= 9 }) else { return }
        var linien = Path()
        for i in 0...Int(groesse.width / schritt) {
            let x = Double(i) * schritt
            linien.move(to: a.punkt(Planpunkt(x, 0)))
            linien.addLine(to: a.punkt(Planpunkt(x, groesse.height)))
        }
        for i in 0...Int(groesse.height / schritt) {
            let y = Double(i) * schritt
            linien.move(to: a.punkt(Planpunkt(0, y)))
            linien.addLine(to: a.punkt(Planpunkt(groesse.width, y)))
        }
        k.stroke(linien, with: .color(.secondary.opacity(0.18)), lineWidth: 0.5)
    }

    private func zeichnen(_ o: Planwerte, _ k: inout GraphicsContext, _ a: Abbildung) {
        let farbe = o.planfarbe.farbe
        let pfad = Path(o.umriss.pfad).applying(a.transformation)
        switch o.art {
        case "grundstueck":
            k.stroke(pfad, with: .color(.primary), style: StrokeStyle(lineWidth: 2, dash: [10, 4, 2, 4]))
        case "text":
            break
        case "bemassung":
            k.fill(pfad, with: .color(farbe))
            for p in [o.umriss.punkteImPlan.first, o.umriss.punkteImPlan.last].compactMap(\.self) { punkt(p, farbe, &k, a) }
        default:
            // Kronen und Schirme liegen über anderem und bleiben durchscheinend.
            k.fill(pfad, with: .color(farbe.opacity(o.objektart.ebene == .gehoelze && o.umriss.form != .linie ? 0.25 : 0.4)))
            k.stroke(pfad, with: .color(farbe), lineWidth: o.umriss.form == .linie ? 0.75 : 1.25)
            // Dünne Leitungen und kleine Punkte wären sonst kaum zu sehen.
            if o.umriss.form == .linie, o.umriss.breite * a.massstab < 2 {
                var linie = Path()
                linie.addLines(o.umriss.punkteImPlan.map(a.punkt))
                k.stroke(linie, with: .color(farbe), style: StrokeStyle(lineWidth: 2, dash: o.art == "tropfleitung" ? [4, 3] : []))
            }
        }
        if o.id == auswahl {
            let rahmen = pfad.boundingRect.insetBy(dx: -5, dy: -5)
            k.stroke(Path(roundedRect: rahmen, cornerRadius: 4), with: .color(.accentColor), style: StrokeStyle(lineWidth: 2.5, dash: o.gesperrt ? [4, 3] : []))
        }
    }

    private func beschriften(_ o: Planwerte, _ k: inout GraphicsContext, _ a: Abbildung) {
        let r = o.umriss.rahmen.applying(a.transformation)
        let mitte = CGPoint(x: r.midX, y: r.midY)
        let immer = o.id == auswahl || ["text", "bemassung"].contains(o.art)
        let text = o.art == "bemassung" ? "\(Zahleneingabe.text(o.umriss.umfang)) m"
            : masse && o.objektart.flaeche != nil ? "\(o.bezeichnung)\n\(o.umriss.masse)" : o.bezeichnung
        let bild = k.resolve(Text(text).font(.caption).foregroundStyle(.primary))
        let platz = bild.measure(in: CGSize(width: 160, height: 60))
        // Passt der Name nicht auf das Objekt, erscheint er erst beim Vergrößern oder Antippen.
        guard immer || (platz.width <= max(r.width, 30) * 1.15 && platz.height <= max(r.height, 14) * 1.6) else { return }
        if o.art == "grundstueck", o.id != auswahl { return }
        let feld = CGRect(x: mitte.x - platz.width / 2 - 3, y: mitte.y - platz.height / 2 - 1, width: platz.width + 6, height: platz.height + 2)
        k.fill(Path(roundedRect: feld, cornerRadius: 3), with: .style(.background.opacity(0.7)))
        k.draw(bild, in: CGRect(x: mitte.x - platz.width / 2, y: mitte.y - platz.height / 2, width: platz.width, height: platz.height))
    }

    private func linienzug(_ k: inout GraphicsContext, _ a: Abbildung) {
        var linie = Path()
        linie.addLines(punkte.map(a.punkt))
        if geschlossen, punkte.count > 2 { linie.closeSubpath(); k.fill(linie, with: .color(.accentColor.opacity(0.15))) }
        k.stroke(linie, with: .color(.accentColor), lineWidth: 2)
        for p in punkte { punkt(p, .accentColor, &k, a) }
    }

    private func punkt(_ p: Planpunkt, _ farbe: Color, _ k: inout GraphicsContext, _ a: Abbildung) {
        let m = a.punkt(p)
        k.fill(Path(ellipseIn: CGRect(x: m.x - 4, y: m.y - 4, width: 8, height: 8)), with: .color(farbe))
    }

    private func nordpfeil(_ k: inout GraphicsContext, _ blatt: CGRect) {
        let rand = k.clipBoundingRect
        var n = k
        // Rechts oben im sichtbaren Teil.
        n.translateBy(x: min(blatt.maxX, rand.maxX) - 20, y: max(blatt.minY, rand.minY) + 22)
        n.rotate(by: .degrees(nord))
        var pfeil = Path()
        pfeil.move(to: CGPoint(x: 0, y: -15))
        pfeil.addLine(to: CGPoint(x: 6, y: 5))
        pfeil.addLine(to: CGPoint(x: 0, y: 1))
        pfeil.addLine(to: CGPoint(x: -6, y: 5))
        pfeil.closeSubpath()
        n.fill(Path(ellipseIn: CGRect(x: -18, y: -18, width: 36, height: 36)), with: .style(.background.opacity(0.85)))
        n.fill(pfeil, with: .color(.primary))
        n.draw(Text("N").font(.system(size: 10, weight: .bold)), at: CGPoint(x: 0, y: 11))
    }
}

/// Kleine Vorschau ohne Bedienung.
struct PlanVorschau: View {
    let garten: Garten

    var body: some View {
        if let groesse = garten.planGroesse {
            let verborgen = Set(garten.ebenen.filter { !$0.sichtbar }.map(\.id))
            let bild = PlanBild(groesse: groesse, nord: garten.planNord, objekte: garten.planwerte.filter { !verborgen.contains($0.ebene) })
            Canvas { k, flaeche in bild.zeichnen(&k, Abbildung(welt: groesse, flaeche: flaeche, ausschnitt: Ausschnitt(), rand: 4)) }
                .frame(height: 180)
                .accessibilityHidden(true)
        }
    }
}
