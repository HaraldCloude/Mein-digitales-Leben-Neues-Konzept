// Mein Wetter – Sicherung der eigenen Daten (DATA_MODEL.md 7): nur die Orte.
// Nicht enthalten: gespeichertes Wetter und Warnungen (Zwischenspeicher, wird neu geladen).

import Foundation
import LifeConnect
import SwiftData

enum OrteSicherung {
    /// Version des Datenmodells der eigenen Daten (EigeneDatenV1).
    static let datenVersion = 1

    struct GesicherterOrt: Codable, Equatable {
        var name: String
        var zusatz: String?
        var breitengrad: Double
        var laengengrad: Double
        var istWohnort: Bool
        var reihenfolge: Int
        var warngebiet: Int?
        var ohneWarngebiet: Bool
        var angelegtAm: Date
        /// Ab Mein Wetter 2.0; fehlt in älteren Sicherungen.
        var rolle: String?
        var pollenregion: Int?
    }

    struct Inhalt: Codable {
        var orte: [GesicherterOrt]
    }

    @MainActor static func exportieren(_ kontext: ModelContext) throws -> Data {
        let orte = try kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))
        let inhalt = Inhalt(orte: orte.map {
            GesicherterOrt(name: $0.name, zusatz: $0.zusatz, breitengrad: $0.breitengrad, laengengrad: $0.laengengrad,
                           istWohnort: $0.istWohnort, reihenfolge: $0.reihenfolge, warngebiet: $0.warngebiet,
                           ohneWarngebiet: $0.ohneWarngebiet, angelegtAm: $0.angelegtAm, rolle: $0.rolle,
                           pollenregion: $0.pollenregion)
        })
        let kodierer = JSONEncoder()
        kodierer.dateEncodingStrategy = .iso8601
        return try kodierer.encode(inhalt)
    }

    /// Ersetzt alle Orte (und leert den Zwischenspeicher) durch die gesicherten.
    @MainActor static func wiederherstellen(_ daten: Data, datenVersion: Int, in kontext: ModelContext) throws {
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        // Version 1 ist die einzige; spätere Versionen stellen hier ältere Sicherungen um.
        let inhalt = try leser.decode(Inhalt.self, from: daten)
        DatenLoeschen.alles(in: kontext)
        for (stelle, gesichert) in inhalt.orte.enumerated() {
            let ort = Ort(name: gesichert.name, zusatz: gesichert.zusatz,
                          koordinate: Koordinate(breitengrad: gesichert.breitengrad, laengengrad: gesichert.laengengrad),
                          istWohnort: gesichert.istWohnort, reihenfolge: stelle, angelegtAm: gesichert.angelegtAm)
            ort.warngebiet = gesichert.warngebiet
            ort.ohneWarngebiet = gesichert.ohneWarngebiet
            ort.rolle = gesichert.rolle
            ort.pollenregion = gesichert.pollenregion
            kontext.insert(ort)
        }
        // Genau ein Wohnort.
        let orte = try kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))
        if !orte.isEmpty && orte.filter(\.istWohnort).count != 1 {
            for (stelle, ort) in orte.enumerated() { ort.istWohnort = stelle == 0 }
        }
        try kontext.save()
    }
}
