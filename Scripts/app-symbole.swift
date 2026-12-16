// Zeichnet die Symbole für den Home-Bildschirm (O14, Phase P12) und legt sie als „AppIcon“ in die App.
//
// Aufruf im Projektordner:   swift Scripts/app-symbole.swift
//
// - Nur Apple-Bordmittel (Core Graphics), keine Bilddateien von außen, keine SF Symbols
//   (Apples Lizenz erlaubt SF Symbols nicht in App-Symbolen).
// - Quadratisch und randlos: iOS, iPadOS und macOS 26 runden die Ecken selbst ab.
// - Farben wie die Erkennungsfarbe der App (DESIGN.md 2): Mein Leben Indigo, Mein Garten Grün, Mein Wetter Blau.
// - Überschreibt nur die Ordner `<App>/Assets.xcassets/AppIcon.appiconset`.

import AppKit
import CoreGraphics
import Foundation

let kante: CGFloat = 1024

func farbe(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func zeichne(_ inhalt: (CGContext) -> Void) -> CGImage {
    let kontext = CGContext(data: nil, width: Int(kante), height: Int(kante), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    // Ursprung oben links, wie in Grafikprogrammen.
    kontext.translateBy(x: 0, y: kante)
    kontext.scaleBy(x: 1, y: -1)
    inhalt(kontext)
    return kontext.makeImage()!
}

func verlauf(_ k: CGContext, oben: UInt32, unten: UInt32) {
    let v = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [farbe(oben), farbe(unten)] as CFArray,
                       locations: [0, 1])!
    k.drawLinearGradient(v, start: .zero, end: CGPoint(x: 0, y: kante), options: [])
}

func kreis(_ k: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    k.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
}

/// Mein Wetter: gelbe Sonne hinter einer weißen Wolke auf Blau.
let meinWetter = zeichne { k in
    verlauf(k, oben: 0x4DA8FF, unten: 0x0A5FD0)
    // Sonne mit Strahlen
    let sonne = CGPoint(x: 640, y: 380)
    k.setStrokeColor(farbe(0xFFD43B))
    k.setLineWidth(34)
    k.setLineCap(.round)
    for i in 0..<8 {
        let winkel = CGFloat(i) * .pi / 4
        k.move(to: CGPoint(x: sonne.x + cos(winkel) * 205, y: sonne.y + sin(winkel) * 205))
        k.addLine(to: CGPoint(x: sonne.x + cos(winkel) * 265, y: sonne.y + sin(winkel) * 265))
    }
    k.strokePath()
    k.setFillColor(farbe(0xFFD43B))
    kreis(k, sonne.x, sonne.y, 160)
    k.fillPath()
    // Wolke mit leichtem Schatten
    k.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: farbe(0x003A80, 0.35))
    k.setFillColor(farbe(0xFFFFFF))
    kreis(k, 390, 610, 150)
    kreis(k, 560, 540, 190)
    kreis(k, 720, 640, 125)
    k.addPath(CGPath(roundedRect: CGRect(x: 240, y: 600, width: 605, height: 165), cornerWidth: 82, cornerHeight: 82,
                     transform: nil))
    k.fillPath()
}

/// Mein Leben: aufgehende Sonne über dem Horizont auf Indigo (wie der Bereich „Heute“).
let meinLeben = zeichne { k in
    verlauf(k, oben: 0x8476FF, unten: 0x3F2FC2)
    let mitte = CGPoint(x: 512, y: 640)
    let warm = farbe(0xFFF3D1)
    // Strahlen
    k.setStrokeColor(warm)
    k.setLineWidth(38)
    k.setLineCap(.round)
    for i in 1..<6 {
        let winkel = .pi + CGFloat(i) * .pi / 6
        k.move(to: CGPoint(x: mitte.x + cos(winkel) * 250, y: mitte.y + sin(winkel) * 250))
        k.addLine(to: CGPoint(x: mitte.x + cos(winkel) * 330, y: mitte.y + sin(winkel) * 330))
    }
    k.strokePath()
    // Halbe Sonne
    k.saveGState()
    k.clip(to: CGRect(x: 0, y: 0, width: kante, height: mitte.y))
    k.setFillColor(farbe(0xFFD43B))
    kreis(k, mitte.x, mitte.y, 200)
    k.fillPath()
    k.restoreGState()
    // Horizont
    k.setFillColor(warm)
    k.addPath(CGPath(roundedRect: CGRect(x: 190, y: 665, width: 644, height: 46), cornerWidth: 23, cornerHeight: 23,
                     transform: nil))
    k.addPath(CGPath(roundedRect: CGRect(x: 320, y: 760, width: 384, height: 40), cornerWidth: 20, cornerHeight: 20,
                     transform: nil))
    k.fillPath()
}

/// Mein Garten: Keimling mit zwei Blättern auf Erde, auf Grün.
let meinGarten = zeichne { k in
    verlauf(k, oben: 0x5FD068, unten: 0x1B8A3A)
    let hell = farbe(0xFFFFFF)
    // Erdhügel
    k.saveGState()
    k.clip(to: CGRect(x: 0, y: 0, width: kante, height: 780))
    k.setFillColor(farbe(0x6B4A2B))
    k.addEllipse(in: CGRect(x: 232, y: 670, width: 560, height: 220))
    k.fillPath()
    k.restoreGState()
    // Stängel
    k.setStrokeColor(hell)
    k.setLineWidth(40)
    k.setLineCap(.round)
    k.move(to: CGPoint(x: 512, y: 680))
    k.addQuadCurve(to: CGPoint(x: 512, y: 440), control: CGPoint(x: 496, y: 560))
    k.strokePath()
    // Zwei Blätter
    k.setFillColor(hell)
    k.move(to: CGPoint(x: 512, y: 470))
    k.addQuadCurve(to: CGPoint(x: 240, y: 270), control: CGPoint(x: 270, y: 480))
    k.addQuadCurve(to: CGPoint(x: 512, y: 470), control: CGPoint(x: 500, y: 250))
    k.move(to: CGPoint(x: 512, y: 440))
    k.addQuadCurve(to: CGPoint(x: 800, y: 200), control: CGPoint(x: 780, y: 440))
    k.addQuadCurve(to: CGPoint(x: 512, y: 440), control: CGPoint(x: 520, y: 190))
    k.fillPath()
}

// MARK: - Speichern als Asset-Katalog

let groessenMac: [(punkte: Int, faktor: Int)] = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2),
                                                 (512, 1), (512, 2)]

func png(_ bild: CGImage, kante neu: Int) -> Data {
    let ziel = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: neu, pixelsHigh: neu, bitsPerSample: 8,
                                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: ziel)
    NSGraphicsContext.current?.imageInterpolation = .high
    NSImage(cgImage: bild, size: NSSize(width: kante, height: kante))
        .draw(in: NSRect(x: 0, y: 0, width: neu, height: neu))
    NSGraphicsContext.restoreGraphicsState()
    return ziel.representation(using: .png, properties: [:])!
}

/// Ohne Transparenz-Kanal: App Store Connect lehnt iPhone-Symbole mit Transparenz-Kanal ab.
func pngDeckend(_ bild: CGImage) -> Data {
    NSBitmapImageRep(cgImage: bild).representation(using: .png, properties: [:])!
}

func speichere(_ bild: CGImage, app: String) throws {
    let wurzel = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let katalog = wurzel.appending(path: "Apps").appending(path: app.ordner).appending(path: app.name)
        .appending(path: "Assets.xcassets")
    let satz = katalog.appending(path: "AppIcon.appiconset")
    try FileManager.default.createDirectory(at: satz, withIntermediateDirectories: true)
    try Data(#"{"info":{"author":"xcode","version":1}}"#.utf8).write(to: katalog.appending(path: "Contents.json"))

    var bilder: [[String: String]] = []
    try pngDeckend(bild).write(to: satz.appending(path: "AppIcon-1024.png"))
    bilder.append(["filename": "AppIcon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"])
    for (punkte, faktor) in groessenMac {
        let datei = "AppIcon-mac-\(punkte)@\(faktor)x.png"
        try png(bild, kante: punkte * faktor).write(to: satz.appending(path: datei))
        bilder.append(["filename": datei, "idiom": "mac", "scale": "\(faktor)x", "size": "\(punkte)x\(punkte)"])
    }
    let inhalt: [String: Any] = ["images": bilder, "info": ["author": "xcode", "version": 1]]
    try JSONSerialization.data(withJSONObject: inhalt, options: [.prettyPrinted, .sortedKeys])
        .write(to: satz.appending(path: "Contents.json"))
    print("AppIcon geschrieben: \(satz.path)")
}

extension String {
    var ordner: String {
        switch self {
        case "MeinLeben": "A01-MeinLeben"
        case "MeinGarten": "A02-MeinGarten"
        default: "A10-MeinWetter"
        }
    }
    var name: String { self }
}

do {
    try speichere(meinLeben, app: "MeinLeben")
    try speichere(meinGarten, app: "MeinGarten")
    try speichere(meinWetter, app: "MeinWetter")
} catch {
    print("Fehler: \(error)")
    exit(1)
}
