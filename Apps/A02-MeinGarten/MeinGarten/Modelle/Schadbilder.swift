// Mein Garten – Sammlung häufiger Schadbilder (M02.09), Etappe MG12. Quelle: deutschsprachige Wikipedia, Texte zusammengefasst.

import Foundation

/// Häufige Schädlinge, Krankheiten und Mangelerscheinungen als Nachschlagehilfe. Keine Diagnose: Die App vergleicht nur Symptome.
enum Schadbilder {
    struct Eintrag: Decodable, Identifiable, Equatable, Sendable {
        let id: String
        let name: String
        let botanisch: String?
        let art: Ursachenart
        let symptome: [Symptom]
        let pflanzen: String
        let merkmal: String
        let wikipedia: String
        let wikipediaStand: Int

        /// Genau die Fassung des Artikels, aus der die Angaben stammen.
        var quelleAdresse: URL? {
            var teile = URLComponents(string: "https://de.wikipedia.org/w/index.php")
            teile?.queryItems = [URLQueryItem(name: "oldid", value: String(wikipediaStand))]
            return teile?.url
        }
        var quelle: String { "Wikipedia: \(wikipedia)" }

        func passt(zu suche: String) -> Bool {
            let s = suche.trimmingCharacters(in: .whitespaces)
            return s.isEmpty || [name, botanisch ?? "", pflanzen, merkmal].contains { $0.localizedStandardContains(s) }
        }

        var verdacht: Verdacht { Verdacht(name: name, art: art, quelle: quelle) }
    }

    static let lizenz = "Angaben aus der deutschsprachigen Wikipedia (CC BY-SA 4.0), von Claude zusammengefasst. Nur eine Nachschlagehilfe, keine Diagnose."

    static let eintraege: [Eintrag] = {
        struct Datei: Decodable { let eintraege: [Eintrag] }
        guard let adresse = Bundle.main.url(forResource: "Schadbilder", withExtension: "json"),
              let datei = try? JSONDecoder().decode(Datei.self, from: Data(contentsOf: adresse)) else { return [] }
        return datei.eintraege.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }()

    /// Einträge mit mindestens einem gemeinsamen Symptom, die mit den meisten Treffern zuerst. „Sonstiges“ zählt nicht.
    static func aehnlich(zu symptome: Set<Symptom>, aus liste: [Eintrag] = eintraege, hoechstens: Int = 3) -> [Eintrag] {
        let gesucht = symptome.subtracting([.sonstiges])
        guard !gesucht.isEmpty else { return [] }
        let gezaehlt: [(eintrag: Eintrag, treffer: Int)] = liste.map { e in (e, gesucht.intersection(e.symptome).count) }
        let sortiert = gezaehlt.filter { $0.treffer > 0 }.sorted { a, b in
            if a.treffer != b.treffer { return a.treffer > b.treffer }
            return a.eintrag.name.localizedStandardCompare(b.eintrag.name) == .orderedAscending
        }
        return Array(sortiert.prefix(hoechstens).map(\.eintrag))
    }
}
