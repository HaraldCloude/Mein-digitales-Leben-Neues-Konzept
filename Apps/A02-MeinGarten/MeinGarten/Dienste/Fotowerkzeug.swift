// Mein Garten – Fotos verkleinern und von allen Zusatzangaben wie dem Aufnahmeort befreien, Etappe MG5.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Fotowerkzeug {
    struct Foto: Equatable, Sendable {
        var daten: Data
        var aufgenommenAm: Date?
    }

    static let laengsteSeite = 1600

    /// Neues JPEG nur aus den Bildpunkten. Das Aufnahmedatum liest die App vorher aus; der Ort geht nicht mit.
    static func verkleinern(_ original: Data) -> Foto? {
        guard let quelle = CGImageSourceCreateWithData(original as CFData, nil), let bild = bild(quelle, laengsteSeite) else { return nil }
        let ziel = NSMutableData()
        guard let ausgabe = CGImageDestinationCreateWithData(ziel, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(ausgabe, bild, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        guard CGImageDestinationFinalize(ausgabe) else { return nil }
        return Foto(daten: ziel as Data, aufgenommenAm: aufnahmedatum(quelle))
    }

    static func bild(_ daten: Data, laengsteSeite: Int) -> CGImage? {
        CGImageSourceCreateWithData(daten as CFData, nil).flatMap { bild($0, laengsteSeite) }
    }

    private static func bild(_ quelle: CGImageSource, _ kante: Int) -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(quelle, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: kante
        ] as CFDictionary)
    }

    private static func aufnahmedatum(_ quelle: CGImageSource) -> Date? {
        let angaben = CGImageSourceCopyPropertiesAtIndex(quelle, 0, nil) as? [CFString: Any]
        let exif = angaben?[kCGImagePropertyExifDictionary] as? [CFString: Any]
        guard let text = exif?[kCGImagePropertyExifDateTimeOriginal] as? String else { return nil }
        let leser = DateFormatter()
        leser.locale = Locale(identifier: "en_US_POSIX")
        leser.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return leser.date(from: text)
    }
}
