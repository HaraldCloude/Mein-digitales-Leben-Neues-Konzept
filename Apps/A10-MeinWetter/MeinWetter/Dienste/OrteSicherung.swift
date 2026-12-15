// Mein Wetter – Sicherung der eigenen Daten (DATA_MODEL.md 7): Orte; ab Mein Wetter 2.0 (W4) auch
// Kachel-Auswahl, Sport-Grenzwerte, eigene Schwellen und das Wetterarchiv.
// Nicht enthalten: gespeichertes Wetter und Warnungen (Zwischenspeicher, wird neu geladen).
// Ältere Sicherungen ohne die neuen Teile bleiben lesbar; dann bleiben die Einstellungen des Geräts unverändert.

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

    /// Schwelle mit Bezug auf die Stelle des Ortes in der Liste (Kennungen ändern sich beim Wiederherstellen).
    struct GesicherteSchwelle: Codable, Equatable {
        var art: SchwellenArt
        var wert: Int
        var ortStelle: Int?
    }

    struct GesicherteEinstellungen: Codable, Equatable {
        var kacheln: String?
        var sport: [String: Grenzwerte]?
        var schwellen: [GesicherteSchwelle]?
    }

    struct GesicherterTag: Codable, Equatable {
        var ortStelle: Int
        var werte: Tageswert
    }

    struct Inhalt: Codable {
        var orte: [GesicherterOrt]
        /// Ab Mein Wetter 2.0 (W4); fehlen in älteren Sicherungen.
        var einstellungen: GesicherteEinstellungen?
        var archiv: [GesicherterTag]?
    }

    @MainActor static func exportieren(_ kontext: ModelContext, dienste: AppDienste? = nil) throws -> Data {
        let kodierer = JSONEncoder()
        kodierer.dateEncodingStrategy = .iso8601
        return try kodierer.encode(inhalt(kontext, dienste: dienste))
    }

    @MainActor static func inhalt(_ kontext: ModelContext, dienste: AppDienste?) throws -> Inhalt {
        let orte = try kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))
        let stelle = Dictionary(uniqueKeysWithValues: orte.enumerated().map { ($1.kennung, $0) })
        var inhalt = Inhalt(orte: orte.map {
            GesicherterOrt(name: $0.name, zusatz: $0.zusatz, breitengrad: $0.breitengrad, laengengrad: $0.laengengrad,
                           istWohnort: $0.istWohnort, reihenfolge: $0.reihenfolge, warngebiet: $0.warngebiet,
                           ohneWarngebiet: $0.ohneWarngebiet, angelegtAm: $0.angelegtAm, rolle: $0.rolle,
                           pollenregion: $0.pollenregion)
        })
        if let dienste {
            inhalt.einstellungen = GesicherteEinstellungen(
                kacheln: dienste.kacheln.auswahl.text,
                sport: Dictionary(uniqueKeysWithValues: dienste.sport.grenzwerte.map { ($0.key.rawValue, $0.value) }),
                schwellen: dienste.schwellen.liste.compactMap { s in
                    // Schwellen gelöschter Orte fallen weg.
                    if let ort = s.ort, stelle[ort] == nil { return nil }
                    return GesicherteSchwelle(art: s.art, wert: s.wert, ortStelle: s.ort.flatMap { stelle[$0] })
                })
        }
        let tage = try kontext.fetch(FetchDescriptor<Archivtag>(sortBy: [SortDescriptor(\.tag)]))
        inhalt.archiv = tage.compactMap { tag in stelle[tag.ort].map { GesicherterTag(ortStelle: $0, werte: tag.werte) } }
        return inhalt
    }

    /// Ersetzt alle Orte (und leert den Zwischenspeicher) durch die gesicherten.
    @MainActor static func wiederherstellen(_ daten: Data, datenVersion: Int, in kontext: ModelContext,
                                            dienste: AppDienste? = nil) throws {
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        // Version 1 ist die einzige; spätere Versionen stellen hier ältere Sicherungen um.
        let inhalt = try leser.decode(Inhalt.self, from: daten)
        DatenLoeschen.alles(in: kontext)
        var kennungen: [UUID] = []
        for (stelle, gesichert) in inhalt.orte.enumerated() {
            let ort = Ort(name: gesichert.name, zusatz: gesichert.zusatz,
                          koordinate: Koordinate(breitengrad: gesichert.breitengrad, laengengrad: gesichert.laengengrad),
                          istWohnort: gesichert.istWohnort, reihenfolge: stelle, angelegtAm: gesichert.angelegtAm)
            ort.warngebiet = gesichert.warngebiet
            ort.ohneWarngebiet = gesichert.ohneWarngebiet
            ort.rolle = gesichert.rolle
            ort.pollenregion = gesichert.pollenregion
            kontext.insert(ort)
            kennungen.append(ort.kennung)
        }
        func kennung(_ stelle: Int?) -> UUID? { stelle.flatMap { kennungen.indices.contains($0) ? kennungen[$0] : nil } }
        for tag in inhalt.archiv ?? [] {
            guard let ort = kennung(tag.ortStelle) else { continue }
            kontext.insert(Archivtag(ort: ort, werte: tag.werte))
        }
        if let dienste, let einstellungen = inhalt.einstellungen {
            if let text = einstellungen.kacheln { dienste.kacheln.auswahl = KachelAuswahl(text: text) }
            for (name, werte) in einstellungen.sport ?? [:] {
                if let art = Sportart(rawValue: name) { dienste.sport.setze(werte, fuer: art) }
            }
            if let schwellen = einstellungen.schwellen {
                dienste.schwellen.ersetzen(schwellen.compactMap { s in
                    if s.ortStelle != nil && kennung(s.ortStelle) == nil { return nil }
                    return Schwelle(art: s.art, wert: s.wert, ort: kennung(s.ortStelle))
                })
            }
        }
        // Genau ein Wohnort.
        let orte = try kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))
        if !orte.isEmpty && orte.filter(\.istWohnort).count != 1 {
            for (stelle, ort) in orte.enumerated() { ort.istWohnort = stelle == 0 }
        }
        try kontext.save()
    }
}
