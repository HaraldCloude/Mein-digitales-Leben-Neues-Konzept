// LifeConnect – Ortssuche per Name über Apples eingebaute Suche (PACKAGES.md 4.2, „Ortssuche: Apple“).

import Foundation
import MapKit

/// Ein Suchtreffer.
public struct Ortstreffer: Sendable, Hashable, Identifiable {
    public var name: String
    /// Zusatz zur Unterscheidung, z. B. „Brandenburg, Deutschland“.
    public var zusatz: String?
    public var koordinate: Koordinate

    public var id: String { "\(name)|\(koordinate.breitengrad)|\(koordinate.laengengrad)" }

    public init(name: String, zusatz: String?, koordinate: Koordinate) {
        self.name = name
        self.zusatz = zusatz
        self.koordinate = koordinate
    }
}

public protocol Ortssuche: Sendable {
    func suche(_ text: String) async throws -> [Ortstreffer]
}

/// Sucht mit MapKit nach Orten (Städte, Gemeinden, Adressen).
public struct AppleOrtssuche: Ortssuche {
    public init() {}

    public func suche(_ text: String) async throws -> [Ortstreffer] {
        let suchtext = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard suchtext.count >= 2 else { return [] }
        let anfrage = MKLocalSearch.Request()
        anfrage.naturalLanguageQuery = suchtext
        anfrage.resultTypes = .address
        let antwort = try await MKLocalSearch(request: anfrage).start()
        var gesehen = Set<String>()
        return antwort.mapItems.compactMap { eintrag -> Ortstreffer? in
            let lage = eintrag.location.coordinate
            let name = eintrag.name ?? suchtext
            // Zusatz nur, wenn er etwas sagt, was der Name nicht schon sagt.
            let zusatz = eintrag.addressRepresentations?.cityWithContext.flatMap { $0 == name ? nil : $0 }
            let treffer = Ortstreffer(
                name: name,
                zusatz: zusatz,
                koordinate: Koordinate(breitengrad: lage.latitude, laengengrad: lage.longitude)
            )
            return gesehen.insert(treffer.id).inserted ? treffer : nil
        }
    }
}
