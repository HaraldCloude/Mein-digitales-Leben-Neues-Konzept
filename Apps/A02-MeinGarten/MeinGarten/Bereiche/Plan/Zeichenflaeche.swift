// Mein Garten – Zeichenfläche mit Zoom und Verschieben für Gartenplan und Pflanzplan, Etappe MG10.

import LifeDesign
import SwiftUI

/// Ausschnitt: 1 = der ganze Plan passt hinein.
struct Ausschnitt: Equatable {
    var zoom = 1.0
    var verschiebung = CGSize.zero

    static let stufen = 1.0...40.0
}

/// Rechnet zwischen Plan (Meter oder Zentimeter) und Bildschirm um.
struct Abbildung: Equatable {
    /// Punkte auf dem Bildschirm je Einheit im Plan.
    let massstab: Double
    let ursprung: CGPoint

    init(welt: CGSize, flaeche: CGSize, ausschnitt: Ausschnitt, rand: Double = 20) {
        let passend = max(min((flaeche.width - 2 * rand) / max(welt.width, 0.001), (flaeche.height - 2 * rand) / max(welt.height, 0.001)), 0.001)
        massstab = passend * ausschnitt.zoom
        ursprung = CGPoint(x: flaeche.width / 2 - welt.width * massstab / 2 + ausschnitt.verschiebung.width,
                           y: flaeche.height / 2 - welt.height * massstab / 2 + ausschnitt.verschiebung.height)
    }

    var transformation: CGAffineTransform { CGAffineTransform(a: massstab, b: 0, c: 0, d: massstab, tx: ursprung.x, ty: ursprung.y) }
    func punkt(_ p: Planpunkt) -> CGPoint { p.cg.applying(transformation) }
    func welt(_ p: CGPoint) -> Planpunkt { Planpunkt((p.x - ursprung.x) / massstab, (p.y - ursprung.y) / massstab) }
    func welt(_ s: CGSize) -> CGSize { CGSize(width: s.width / massstab, height: s.height / massstab) }

    /// Länge für die Maßstabsleiste: 1, 2 oder 5 mal Zehnerpotenz, 50 bis 125 Punkte lang.
    var leiste: Double {
        let ziel = 50 / massstab
        let zehner = pow(10, (log10(ziel)).rounded(.down))
        return [1, 2, 5, 10].map { $0 * zehner }.first { $0 >= ziel * 0.999 } ?? 10 * zehner
    }
}

/// Wischen verschiebt den Ausschnitt; beginnt es auf einem gewählten Objekt, verschiebt es das Objekt.
struct Zeichenflaeche<Elemente: View>: View {
    let welt: CGSize
    /// „m“ oder „cm“
    let einheit: String
    @Binding var ausschnitt: Ausschnitt
    let zeichnen: (inout GraphicsContext, Abbildung) -> Void
    var greifbar: (Planpunkt, Double) -> Bool = { _, _ in false }
    var tippen: (Planpunkt, Double) -> Void = { _, _ in }
    /// Strecke im Plan seit Beginn; `true` = losgelassen.
    var ziehen: (CGSize, Bool) -> Void = { _, _ in }
    /// Schaltflächen für VoiceOver, weil eine Zeichnung selbst nicht vorlesbar ist.
    @ViewBuilder var elemente: (Abbildung) -> Elemente

    @State private var beginn: Ausschnitt?
    @State private var ziehtObjekt: Bool?

    var body: some View {
        GeometryReader { g in
            let abbildung = Abbildung(welt: welt, flaeche: g.size, ausschnitt: ausschnitt)
            Canvas { kontext, _ in zeichnen(&kontext, abbildung) }
                .contentShape(.rect)
                .gesture(SpatialTapGesture().onEnded { tippen(abbildung.welt($0.location), 14 / abbildung.massstab) })
                .simultaneousGesture(wischen(abbildung, g.size))
                .simultaneousGesture(spreizen(g.size))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)          // sonst verdeckt die Schrift die Zeichnung
                .accessibilityHidden(true)
                .overlay { ZStack { elemente(abbildung) }.allowsHitTesting(false) }
                .overlay(alignment: .bottomLeading) { leiste(abbildung).padding(10).allowsHitTesting(false) }
        }
        .clipped()
    }

    private func wischen(_ a: Abbildung, _ flaeche: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6).onChanged { w in
            let objekt = ziehtObjekt ?? greifbar(a.welt(w.startLocation), 22 / a.massstab)
            ziehtObjekt = objekt
            if objekt { ziehen(a.welt(w.translation), false); return }
            let b = beginn ?? ausschnitt
            beginn = b
            ausschnitt.verschiebung = CGSize(width: b.verschiebung.width + w.translation.width, height: b.verschiebung.height + w.translation.height)
            ausschnitt = ausschnitt.begrenzt(welt: welt, flaeche: flaeche)
        }
        .onEnded { w in
            if ziehtObjekt == true { ziehen(a.welt(w.translation), true) }
            (ziehtObjekt, beginn) = (nil, nil)
        }
    }

    /// Der Punkt zwischen den Fingern bleibt stehen.
    private func spreizen(_ flaeche: CGSize) -> some Gesture {
        MagnifyGesture().onChanged { w in
            guard ziehtObjekt != true else { return }
            let b = beginn ?? ausschnitt
            beginn = b
            ausschnitt = b.gezoomt(w.magnification, um: CGPoint(x: w.startLocation.x - flaeche.width / 2, y: w.startLocation.y - flaeche.height / 2))
                .begrenzt(welt: welt, flaeche: flaeche)
        }
        .onEnded { _ in beginn = nil }
    }

    private func leiste(_ a: Abbildung) -> some View {
        let laenge = a.leiste
        return VStack(alignment: .leading, spacing: 2) {
            Text("\(Zahleneingabe.text(laenge)) \(einheit)").font(.caption)
            Rectangle().frame(width: laenge * a.massstab, height: 2)
        }
        .padding(6)
        .background(.background.opacity(0.85), in: .rect(cornerRadius: 6))
        .accessibilityHidden(true)
    }
}

extension Ausschnitt {
    /// - Parameter um: Punkt, der stehen bleibt, gemessen ab der Mitte der Fläche.
    func gezoomt(_ faktor: Double, um p: CGPoint = .zero) -> Ausschnitt {
        let neu = min(max(zoom * faktor, Self.stufen.lowerBound), Self.stufen.upperBound), f = neu / zoom
        // Ganz herausgezoomt steht der Plan wieder in der Mitte.
        if neu == Self.stufen.lowerBound { return Ausschnitt() }
        return Ausschnitt(zoom: neu, verschiebung: CGSize(width: p.x - (p.x - verschiebung.width) * f, height: p.y - (p.y - verschiebung.height) * f))
    }
}

extension Ausschnitt {
    /// Der Plan lässt sich nie ganz aus dem Bild schieben; vergrößert bleibt etwas Luft, damit kein Rand unter den Knöpfen klemmt.
    func begrenzt(welt: CGSize, flaeche: CGSize, luft: Double = 60) -> Ausschnitt {
        guard zoom > Self.stufen.lowerBound else { return Ausschnitt() }
        let m = Abbildung(welt: welt, flaeche: flaeche, ausschnitt: self).massstab
        func grenze(_ wert: Double, _ plan: Double, _ platz: Double) -> Double {
            let g = max((plan * m - platz) / 2, 0) + luft
            return min(max(wert, -g), g)
        }
        return Ausschnitt(zoom: zoom, verschiebung: CGSize(width: grenze(verschiebung.width, welt.width, flaeche.width),
                                                           height: grenze(verschiebung.height, welt.height, flaeche.height)))
    }
}

/// Unsichtbare Schaltfläche für VoiceOver, genau dort, wo das Objekt gezeichnet ist.
struct PlanElement: View {
    let titel: String
    let rahmen: CGRect
    var gewaehlt = false
    let aktion: () -> Void

    var body: some View {
        Color.clear
            .frame(width: max(rahmen.width, 24), height: max(rahmen.height, 24))
            .accessibilityElement()
            .accessibilityLabel(titel)
            .accessibilityAddTraits(gewaehlt ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, aktion)
            .position(x: rahmen.midX, y: rahmen.midY)
    }
}

/// Verkleinern, ganzer Plan, vergrößern.
struct ZoomKnoepfe: View {
    @Binding var ausschnitt: Ausschnitt

    var body: some View {
        HStack(spacing: 0) {
            knopf("Verkleinern", "minus.magnifyingglass", "zoom-kleiner") { ausschnitt = ausschnitt.gezoomt(1 / 1.5) }
                .disabled(ausschnitt.zoom <= Ausschnitt.stufen.lowerBound)
            knopf("Ganzen Plan zeigen", "arrow.up.left.and.arrow.down.right", "zoom-ganz") { ausschnitt = Ausschnitt() }
            knopf("Vergrößern", "plus.magnifyingglass", "zoom-groesser") { ausschnitt = ausschnitt.gezoomt(1.5) }
                .disabled(ausschnitt.zoom >= Ausschnitt.stufen.upperBound)
        }
        .background(.background.opacity(0.9), in: .rect(cornerRadius: 10))
    }

    private func knopf(_ titel: String, _ symbol: String, _ kennung: String, _ aktion: @escaping () -> Void) -> some View {
        SymbolKnopf(titel: titel, symbol: symbol, kennung: kennung, aktion: aktion)
    }
}

/// Symbol mit mindestens 44 Punkten Tippfläche.
struct SymbolKnopf: View {
    let titel: String
    let symbol: String
    let kennung: String
    let aktion: () -> Void

    var body: some View {
        Button(action: aktion) {
            Label(titel, systemImage: symbol).labelStyle(.iconOnly).font(.body).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .help(titel)
        .accessibilityIdentifier(kennung)
    }
}

extension Planfarbe {
    var farbe: Color {
        switch self {
        case .rot: .red
        case .orange: .orange
        case .gelb: .yellow
        case .gruen: .green
        case .blau: .blue
        case .violett: .purple
        case .braun: .brown
        case .grau: .gray
        }
    }
}
