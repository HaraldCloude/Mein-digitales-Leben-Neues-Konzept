// Mein Wetter – Kachel „Regenradar und Warnkarte“ und die Karte dazu (Mein Wetter 2.0, Etappe W5, Konzept Bereiche 3 und 4).
// Das Radar zeichnet die App selbst aus den Rasterwerten; die Warnkarte sind fertige Kartenkacheln des DWD.

import LifeConnect
import MapKit
import SwiftUI

/// Regenstärke in mm/h und ihre Farbe (angelehnt an übliche Radarskalen).
enum Regenstufe: CaseIterable {
    case leicht, maessig, stark, sehrStark, extrem

    init?(mmJeStunde wert: Double) {
        switch wert {
        case ..<0.1: return nil
        case ..<1: self = .leicht
        case ..<5: self = .maessig
        case ..<10: self = .stark
        case ..<30: self = .sehrStark
        default: self = .extrem
        }
    }

    var name: String {
        switch self {
        case .leicht: "leicht"
        case .maessig: "mäßig"
        case .stark: "stark"
        case .sehrStark: "sehr stark"
        case .extrem: "extrem"
        }
    }

    var farbe: (r: Double, g: Double, b: Double) {
        switch self {
        case .leicht: (0.55, 0.78, 1.0)
        case .maessig: (0.15, 0.45, 0.95)
        case .stark: (0.98, 0.85, 0.1)
        case .sehrStark: (0.98, 0.5, 0.05)
        case .extrem: (0.85, 0.05, 0.1)
        }
    }

    var color: Color { Color(red: farbe.r, green: farbe.g, blue: farbe.b) }
}

struct RadarKachel: View {
    let koordinate: Koordinate
    let name: String
    let umwelt: UmweltDienst
    @State private var ergebnis: Result<Radarbild, UmweltDienst.Fehler>?
    @State private var offen = false

    var body: some View {
        Group {
            switch ergebnis {
            case nil:
                ProgressView()
            case .failure(.abgeschaltet) where umwelt.quellen.warnkarteAn:
                Text("Das Regenradar ist in den Einstellungen ausgeschaltet.").foregroundStyle(.secondary)
                knopf
            case .failure(let fehler):
                UmweltHinweis(fehler: fehler)
            case .success(let bild):
                let text = Self.zusammenfassung(bild, jetzt: Date())
                Label(text, systemImage: text.hasPrefix("Kein") ? "sun.max" : "cloud.rain")
                    .font(.headline)
                    .accessibilityIdentifier("radar-zusammenfassung")
                knopf
                Text(Radarbild.quelle).font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("kachel-radar")
            }
        }
        .task(id: koordinate) { await laden() }
    }

    private var knopf: some View {
        Button("Karte öffnen", systemImage: "map") { offen = true }
            .accessibilityIdentifier("radar-oeffnen")
            .sheet(isPresented: $offen) {
                NavigationStack {
                    KartenAnsicht(koordinate: koordinate, name: name, umwelt: umwelt, bild: try? ergebnis?.get())
                }
            }
    }

    private func laden() async {
        do { ergebnis = .success(try await umwelt.regenradar(um: koordinate)) }
        catch { ergebnis = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar)) }
    }

    /// „Kein Regen in den nächsten zwei Stunden.“, „Es regnet gerade (mäßig).“ oder „Regen ab etwa 21:35 Uhr.“
    static func zusammenfassung(_ bild: Radarbild, jetzt: Date) -> String {
        guard let beginn = bild.regenBeginn(ab: jetzt) else {
            return "Kein Regen in den nächsten zwei Stunden."
        }
        if beginn <= jetzt.addingTimeInterval(300) {
            let aktuell = bild.aufnahmen.last { $0.zeit <= jetzt.addingTimeInterval(300) }.map(bild.regenAmOrt) ?? 0
            return "Es regnet gerade (\(Regenstufe(mmJeStunde: aktuell)?.name ?? "leicht"))."
        }
        return "Regen ab etwa \(beginn.formatted(date: .omitted, time: .shortened)) Uhr."
    }
}

/// Vollbild-Karte: Radar zum Abspielen, Warngebiete darüber.
struct KartenAnsicht: View {
    let koordinate: Koordinate
    let name: String
    let umwelt: UmweltDienst
    @State var bild: Radarbild?
    @State private var index = 0
    @State private var spielt = false
    @State private var zeigeWarnungen = true
    @Environment(\.dismiss) private var schliessen

    private var warnkarteMoeglich: Bool { umwelt.quellen.warnkarteAn && umwelt.warnkachel != nil }

    var body: some View {
        VStack(spacing: 0) {
            RadarKarte(mitte: koordinate, bild: umwelt.quellen.radarAn ? bild : nil, index: index,
                       warnkachel: warnkarteMoeglich && zeigeWarnungen ? umwelt.warnkachel : nil)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Karte mit Regenradar\(warnkarteMoeglich && zeigeWarnungen ? " und Warngebieten" : "")")
                .accessibilityIdentifier("radar-karte")
            steuerung
        }
        .navigationTitle(name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Fertig") { schliessen() }.accessibilityIdentifier("karte-fertig")
            }
        }
        .task {
            if bild == nil, let neu = try? await umwelt.regenradar(um: koordinate) { bild = neu }
            index = startIndex
        }
        .task(id: spielt) {
            guard spielt, let anzahl = bild?.aufnahmen.count, anzahl > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(450))
                index = (index + 1) % anzahl
            }
        }
    }

    /// Erste Aufnahme ab jetzt (Übergang Messung → Vorhersage).
    private var startIndex: Int {
        guard let bild else { return 0 }
        return bild.aufnahmen.lastIndex { $0.zeit <= Date() } ?? 0
    }

    @ViewBuilder private var steuerung: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let bild, !bild.aufnahmen.isEmpty {
                let zeit = bild.aufnahmen[min(index, bild.aufnahmen.count - 1)].zeit
                HStack {
                    Button(spielt ? "Anhalten" : "Abspielen", systemImage: spielt ? "pause.fill" : "play.fill") { spielt.toggle() }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("radar-abspielen")
                    Text(zeit.formatted(date: .omitted, time: .shortened))
                        .monospacedDigit().font(.headline)
                    Text(zeit > Date() ? "Vorhersage" : "gemessen")
                        .font(.caption).foregroundStyle(.secondary)
                        .accessibilityIdentifier("radar-zeitart")
                }
                Slider(value: Binding(get: { Double(index) }, set: { index = Int($0.rounded()); spielt = false }),
                       in: 0...Double(max(bild.aufnahmen.count - 1, 1)), step: 1)
                    .accessibilityLabel("Zeitpunkt")
                    .accessibilityValue(zeit.formatted(date: .omitted, time: .shortened))
                    .accessibilityIdentifier("radar-zeit")
                HStack(spacing: 10) {
                    ForEach(Regenstufe.allCases, id: \.self) { stufe in
                        HStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 2).fill(stufe.color).frame(width: 12, height: 12)
                            Text(stufe.name).font(.caption2)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            } else if !umwelt.quellen.radarAn {
                Text("Das Regenradar ist in den Einstellungen ausgeschaltet.").font(.footnote).foregroundStyle(.secondary)
            }
            if warnkarteMoeglich {
                Toggle("Warngebiete zeigen", isOn: $zeigeWarnungen)
                    .accessibilityIdentifier("karte-warnungen")
            }
            Text([umwelt.quellen.radarAn ? Radarbild.quelle : nil, warnkarteMoeglich ? DWDWarnkarte.quelle : nil, "Karte: Apple Karten"]
                .compactMap { $0 }.joined(separator: " · "))
                .font(.caption2).foregroundStyle(.secondary)
        }
        .padding()
    }
}

// MARK: - MapKit-Karte (UIKit und AppKit)

/// Overlay, das die Rasterwerte einer Aufnahme selbst zeichnet.
final class RadarOverlay: NSObject, MKOverlay, @unchecked Sendable {
    let bild: Radarbild
    var index: Int
    let boundingMapRect: MKMapRect
    let coordinate: CLLocationCoordinate2D

    init(bild: Radarbild, index: Int) {
        self.bild = bild
        self.index = index
        let punkte = [(-0.5, -0.5), (Double(bild.spalten) - 0.5, -0.5), (-0.5, Double(bild.zeilen) - 0.5),
                      (Double(bild.spalten) - 0.5, Double(bild.zeilen) - 0.5)]
            .map { bild.koordinate(spalte: $0.0, zeile: $0.1) }
            .map { MKMapPoint(CLLocationCoordinate2D(latitude: $0.breitengrad, longitude: $0.laengengrad)) }
        let xs = punkte.map(\.x), ys = punkte.map(\.y)
        boundingMapRect = MKMapRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        coordinate = boundingMapRect.origin.coordinate
    }
}

final class RadarRenderer: MKOverlayRenderer {
    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        guard let overlay = overlay as? RadarOverlay, overlay.bild.aufnahmen.indices.contains(overlay.index) else { return }
        let bild = overlay.bild
        let werte = bild.aufnahmen[overlay.index].werte
        context.setAlpha(0.7)
        for (zeile, reihe) in werte.enumerated() {
            for (spalte, wert) in reihe.enumerated() where wert > 0 {
                guard let stufe = Regenstufe(mmJeStunde: Double(wert) / 100 * 12) else { continue }
                let ecken = [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)].map { d -> CGPoint in
                    let k = bild.koordinate(spalte: Double(spalte) + d.0, zeile: Double(zeile) + d.1)
                    return point(for: MKMapPoint(CLLocationCoordinate2D(latitude: k.breitengrad, longitude: k.laengengrad)))
                }
                let farbe = stufe.farbe
                context.setFillColor(red: farbe.r, green: farbe.g, blue: farbe.b, alpha: 1)
                context.beginPath()
                context.addLines(between: ecken)
                context.closePath()
                context.fillPath()
            }
        }
    }
}

/// Kacheln der DWD-Warnkarte.
final class WarnOverlay: MKTileOverlay, @unchecked Sendable {
    private let adresse: @Sendable (Int, Int, Int) -> URL

    init(adresse: @escaping @Sendable (Int, Int, Int) -> URL) {
        self.adresse = adresse
        super.init(urlTemplate: nil)
        canReplaceMapContent = false
        minimumZ = 5
        maximumZ = 12
    }

    override func url(forTilePath pfad: MKTileOverlayPath) -> URL {
        adresse(pfad.x, pfad.y, pfad.z)
    }
}

final class KartenKoordinator: NSObject, MKMapViewDelegate {
    var radar: RadarOverlay?
    var radarRenderer: RadarRenderer?
    var warnungen: WarnOverlay?
    var zentriert = false

    func mapView(_ karte: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        if let tiles = overlay as? MKTileOverlay {
            let renderer = MKTileOverlayRenderer(tileOverlay: tiles)
            renderer.alpha = 0.55
            return renderer
        }
        if overlay is RadarOverlay {
            let renderer = RadarRenderer(overlay: overlay)
            radarRenderer = renderer
            return renderer
        }
        return MKOverlayRenderer(overlay: overlay)
    }

    @MainActor func aktualisieren(_ karte: MKMapView, mitte: Koordinate, bild: Radarbild?, index: Int,
                                  warnkachel: (@Sendable (Int, Int, Int) -> URL)?) {
        if !zentriert {
            let zentrum = CLLocationCoordinate2D(latitude: mitte.breitengrad, longitude: mitte.laengengrad)
            karte.setRegion(MKCoordinateRegion(center: zentrum, latitudinalMeters: 70_000, longitudinalMeters: 70_000), animated: false)
            let nadel = MKPointAnnotation()
            nadel.coordinate = zentrum
            karte.addAnnotation(nadel)
            zentriert = true
        }
        // Warnkarte unter dem Radar.
        if let warnkachel, warnungen == nil {
            let overlay = WarnOverlay(adresse: warnkachel)
            warnungen = overlay
            karte.insertOverlay(overlay, at: 0, level: .aboveRoads)
        } else if warnkachel == nil, let alt = warnungen {
            karte.removeOverlay(alt)
            warnungen = nil
        }
        if let bild {
            if radar?.bild != bild {
                if let alt = radar { karte.removeOverlay(alt) }
                let neu = RadarOverlay(bild: bild, index: index)
                radar = neu
                karte.addOverlay(neu, level: .aboveRoads)
            } else if let radar, radar.index != index {
                radar.index = index
                radarRenderer?.setNeedsDisplay()
            }
        } else if let alt = radar {
            karte.removeOverlay(alt)
            radar = nil
        }
    }
}

#if os(macOS)
struct RadarKarte: NSViewRepresentable {
    let mitte: Koordinate
    let bild: Radarbild?
    let index: Int
    let warnkachel: (@Sendable (Int, Int, Int) -> URL)?

    func makeCoordinator() -> KartenKoordinator { KartenKoordinator() }

    func makeNSView(context: Context) -> MKMapView {
        let karte = MKMapView()
        karte.delegate = context.coordinator
        return karte
    }

    func updateNSView(_ karte: MKMapView, context: Context) {
        context.coordinator.aktualisieren(karte, mitte: mitte, bild: bild, index: index, warnkachel: warnkachel)
    }
}
#else
struct RadarKarte: UIViewRepresentable {
    let mitte: Koordinate
    let bild: Radarbild?
    let index: Int
    let warnkachel: (@Sendable (Int, Int, Int) -> URL)?

    func makeCoordinator() -> KartenKoordinator { KartenKoordinator() }

    func makeUIView(context: Context) -> MKMapView {
        let karte = MKMapView()
        karte.delegate = context.coordinator
        return karte
    }

    func updateUIView(_ karte: MKMapView, context: Context) {
        context.coordinator.aktualisieren(karte, mitte: mitte, bild: bild, index: index, warnkachel: warnkachel)
    }
}
#endif
