// Mein Wetter – Statistik aus dem Archiv (Etappe W4, Konzept Bereich 9).
// Kenntage nach DWD: Frosttag (Tiefst < 0 °C), Eistag (Höchst < 0 °C), Sommertag (Höchst ≥ 25 °C),
// heißer Tag (Höchst ≥ 30 °C). Regentag ab 1 mm; Trockenphase = Tage mit weniger als 1 mm in Folge.

import Foundation

struct Archivstatistik: Equatable {
    var tage: Int
    var mittelHoechst: Double?
    var mittelTiefst: Double?
    var hoechst: Double?
    var tiefst: Double?
    var regen: Double?
    var sonne: Double?
    var regentage: Int
    var frosttage: Int
    var eistage: Int
    var sommertage: Int
    var heisseTage: Int
    var laengsteTrockenphase: Int

    static let regentagAb = 1.0

    init(_ werte: [Tageswert], kalender: Calendar = .current) {
        let sortiert = werte.sorted { $0.tag < $1.tag }
        tage = sortiert.count
        let hoechste = sortiert.compactMap(\.hoechst)
        let tiefste = sortiert.compactMap(\.tiefst)
        mittelHoechst = hoechste.isEmpty ? nil : hoechste.reduce(0, +) / Double(hoechste.count)
        mittelTiefst = tiefste.isEmpty ? nil : tiefste.reduce(0, +) / Double(tiefste.count)
        hoechst = hoechste.max()
        tiefst = tiefste.min()
        let regenwerte = sortiert.compactMap(\.regen)
        regen = regenwerte.isEmpty ? nil : regenwerte.reduce(0, +)
        let sonnenwerte = sortiert.compactMap(\.sonne)
        sonne = sonnenwerte.isEmpty ? nil : sonnenwerte.reduce(0, +)
        regentage = regenwerte.filter { $0 >= Self.regentagAb }.count
        frosttage = tiefste.filter { $0 < 0 }.count
        eistage = hoechste.filter { $0 < 0 }.count
        sommertage = hoechste.filter { $0 >= 25 }.count
        heisseTage = hoechste.filter { $0 >= 30 }.count
        // Längste Folge trockener Tage; ein fehlender Tag oder fehlender Wert unterbricht die Folge.
        var laengste = 0
        var aktuell = 0
        var vorher: Date?
        for tag in sortiert {
            let lueckenlos = vorher.map { kalender.date(byAdding: .day, value: 1, to: $0) == tag.tag } ?? true
            if let r = tag.regen, r < Self.regentagAb {
                aktuell = lueckenlos ? aktuell + 1 : 1
            } else {
                aktuell = 0
            }
            laengste = max(laengste, aktuell)
            vorher = tag.tag
        }
        laengsteTrockenphase = laengste
    }

    /// Tage eines Monats bzw. Jahres.
    static func monat(_ werte: [Tageswert], jahr: Int, monat: Int, kalender: Calendar = .current) -> [Tageswert] {
        werte.filter { kalender.component(.year, from: $0.tag) == jahr && kalender.component(.month, from: $0.tag) == monat }
    }

    static func jahr(_ werte: [Tageswert], jahr: Int, kalender: Calendar = .current) -> [Tageswert] {
        werte.filter { kalender.component(.year, from: $0.tag) == jahr }
    }

    /// Gleicher Zeitraum im Vorjahr: nur bis zum selben Tag, damit ein angefangener Monat fair verglichen wird.
    static func vorjahr(von zeitraum: [Tageswert], alle: [Tageswert], kalender: Calendar = .current) -> [Tageswert] {
        let tage = Set(zeitraum.compactMap { kalender.date(byAdding: .year, value: -1, to: $0.tag) })
        return alle.filter { tage.contains($0.tag) }
    }
}
