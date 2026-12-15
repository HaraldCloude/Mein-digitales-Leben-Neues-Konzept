// Mein Garten – welche Mitteilungen das Gerät wann zeigt (Konzept Abschnitt 4), Etappe MG2.
// Höchstens eine Mitteilung am Tag mit allen fälligen Arbeiten, auch den überfälligen.

import Foundation
import LifeConnect
import LifeNotify
import LifeTime

enum Erinnerungsplan {
    static let gruppe = "gartenarbeit"
    /// So viele Tage im Voraus wird jeden Tag mit fälligen Arbeiten erinnert; danach nur noch an den Tagen,
    /// an denen etwas neu fällig wird. Sobald die App wieder offen war, wird neu geplant.
    static let tageVoraus = 30
    /// Apple behält höchstens 64 geplante Mitteilungen je App.
    static let hoechstens = 60

    struct Arbeit: Equatable {
        var titel: String
        var faelligAm: Date
    }

    static func berechnen(_ arbeiten: [Arbeit], uhrzeitMinuten: Int, jetzt: Date,
                          zeit: Zeitangaben = Zeitangaben()) -> [GeplanteMitteilung] {
        let kalender = zeit.kalender
        let heute = kalender.startOfDay(for: jetzt)
        let sortiert = arbeiten.sorted { ($0.faelligAm, $0.titel) < ($1.faelligAm, $1.titel) }
        var tage = Set((0..<tageVoraus).compactMap { kalender.date(byAdding: .day, value: $0, to: heute) })
        tage.formUnion(sortiert.map { kalender.startOfDay(for: $0.faelligAm) }.filter { $0 > heute })

        return tage.sorted().lazy.compactMap { tag -> GeplanteMitteilung? in
            let faellig = sortiert.filter { kalender.startOfDay(for: $0.faelligAm) <= tag }
            var punkt = kalender.dateComponents([.year, .month, .day], from: tag)
            (punkt.hour, punkt.minute) = (uhrzeitMinuten / 60, uhrzeitMinuten % 60)
            guard !faellig.isEmpty, let zeitpunkt = kalender.date(from: punkt), zeitpunkt > jetzt else { return nil }
            return GeplanteMitteilung(
                mitteilung: LokaleMitteilung(
                    kennung: "\(punkt.year!)-\(punkt.month!)-\(punkt.day!)", appName: AppKennung.meinGarten.name,
                    titel: faellig.count == 1 ? "Eine Gartenarbeit ist fällig" : "\(faellig.count) Gartenarbeiten sind fällig",
                    text: text(faellig.map(\.titel)),
                    sprungziel: Sprungziel(app: .meinGarten, bereich: Bereich.arbeiten.rawValue).adresse),
                zeitpunkt: punkt)
        }
        .prefix(hoechstens).map(\.self)
    }

    /// „Gießen, Düngen, Jäten und 2 weitere“
    static func text(_ titel: [String]) -> String {
        let rest = titel.count - 3
        return titel.prefix(3).joined(separator: ", ") + (rest > 0 ? " und \(rest) weitere" : "")
    }
}
