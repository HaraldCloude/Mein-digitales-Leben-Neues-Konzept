// Mein Wetter – Export (Mein Wetter 2.0, Etappe W4, Konzept Bereich 11).
// Archiv als CSV (für Numbers und Excel, deutsches Format: Semikolon, Dezimalkomma) und Orte als JSON.
// Der Export ist NICHT verschlüsselt; die Einstellungen weisen darauf hin.

import CoreTransferable
import Foundation
import SwiftData
import UniformTypeIdentifiers

enum Export {
    private static func zahl(_ wert: Double?, stellen: Int = 1) -> String {
        guard let wert else { return "" }
        return wert.formatted(.number.precision(.fractionLength(stellen)).grouping(.never).locale(Locale(identifier: "de_DE")))
    }

    private static func feld(_ text: String) -> String {
        text.contains(";") || text.contains("\"") ? "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : text
    }

    /// Eine Zeile je Ort und Tag, älteste zuerst.
    @MainActor static func archivCSV(_ kontext: ModelContext, kalender: Calendar = .current) -> String {
        let orte = (try? kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))) ?? []
        let tage = (try? kontext.fetch(FetchDescriptor<Archivtag>(sortBy: [SortDescriptor(\.tag)]))) ?? []
        let datum = DateFormatter()
        datum.calendar = kalender
        datum.timeZone = kalender.timeZone
        datum.dateFormat = "yyyy-MM-dd"
        var zeilen = ["Ort;Datum;Höchst °C;Tiefst °C;Mittel °C;Regen mm;Sonne Std.;Stärkste Böe km/h;Stunden mit Werten"]
        for ort in orte {
            for tag in tages(tage, ort: ort.kennung) {
                zeilen.append([feld(ort.name), datum.string(from: tag.tag), zahl(tag.hoechst), zahl(tag.tiefst), zahl(tag.mittel),
                               zahl(tag.regen), zahl(tag.sonne), zahl(tag.boee, stellen: 0), String(tag.stunden)]
                    .joined(separator: ";"))
            }
        }
        return zeilen.joined(separator: "\r\n") + "\r\n"
    }

    private static func tages(_ alle: [Archivtag], ort: UUID) -> [Archivtag] { alle.filter { $0.ort == ort } }

    /// Orte als lesbares JSON (dieselben Felder wie in der Sicherung, ohne Einstellungen und Archiv).
    @MainActor static func orteJSON(_ kontext: ModelContext) throws -> Data {
        var inhalt = try OrteSicherung.inhalt(kontext, dienste: nil)
        inhalt.archiv = nil
        let kodierer = JSONEncoder()
        kodierer.dateEncodingStrategy = .iso8601
        kodierer.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try kodierer.encode(inhalt)
    }
}

/// Eine Datei zum Teilen (Dateien-App, AirDrop, Mail).
struct ExportDatei: Transferable {
    let name: String
    let daten: Data

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .data) { datei in
            let ordner = FileManager.default.temporaryDirectory.appendingPathComponent("Export-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            let url = ordner.appendingPathComponent(datei.name)
            try datei.daten.write(to: url)
            return SentTransferredFile(url)
        }
    }
}
