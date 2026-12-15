// Mein Garten – Austausch mit Mein Wetter und Mein Leben über die Austauschablage (Konzept Abschnitt 5), Etappe MG3.

import Foundation
import LifeConnect
import LifeTime

/// Gießempfehlung und Frost, wie Mein Wetter sie für Orte mit der Rolle „Garten“ ablegt. Mein Garten liest nur.
enum GartenWetter: Equatable {
    /// Diese Version der App hat keinen Zugang zur Austauschablage.
    case keinZugang
    /// Mein Wetter hat heute noch nichts gemeldet.
    case nichtAktuell
    case aktuell([GartenKurzinfo])

    /// Die Empfehlung gilt für den Tag, an dem Mein Wetter sie berechnet hat.
    static func lesen(_ ablage: any Austauschablage, jetzt: Date = Date(), zeit: Zeitangaben = Zeitangaben()) -> GartenWetter {
        guard ablage.istVerfuegbar else { return .keinZugang }
        let infos = (ablage.lesenAlle().first { $0.appNummer == AppKennung.meinWetter.nummer }?.garten ?? [])
            .filter { zeit.kalender.isDate($0.stand, inSameDayAs: jetzt) }
            .sorted { $0.ort < $1.ort }
        return infos.isEmpty ? .nichtAktuell : .aktuell(infos)
    }

    var infos: [GartenKurzinfo] {
        if case .aktuell(let infos) = self { infos } else { [] }
    }

    var frost: Bool { infos.contains { $0.frost != nil } }

    /// Angaben für einen Garten: die seines Wetterorts, ohne Zuordnung alle.
    func infos(fuer garten: Garten?) -> [GartenKurzinfo] {
        guard let ort = garten?.wetterort else { return infos }
        return infos.filter { $0.ort == ort }
    }

    func frost(fuer garten: Garten?) -> Bool { infos(fuer: garten).contains { $0.frost != nil } }
}

/// Was Mein Garten an Mein Leben meldet.
enum Aufgabenmeldung {
    /// Auch die Arbeiten der nächsten Tage gehen mit: So stimmt „Heute“ in Mein Leben auch an Tagen,
    /// an denen Mein Garten nicht geöffnet wurde. Mein Leben zeigt davon nur Fälliges.
    static let tageVoraus = 14

    static func aufgaben(_ arbeiten: [Gartenarbeit], jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> [Tagesaufgabe] {
        let grenze = zeit.kalender.date(byAdding: .day, value: tageVoraus, to: zeit.kalender.startOfDay(for: jetzt)) ?? jetzt
        return arbeiten.filter { !$0.abgeschlossen && !$0.ruht && $0.faelligAm < grenze }
            .sorted { ($0.faelligAm, $0.titel) < ($1.faelligAm, $1.titel) }
            .map { arbeit in
                Tagesaufgabe(id: arbeit.kennung.uuidString,
                             titel: arbeit.wofuer.map { "\(arbeit.titel) (\($0))" } ?? arbeit.titel,
                             faelligAm: arbeit.faelligAm, sprungziel: Sprungziel(app: .meinGarten, bereich: Bereich.arbeiten.rawValue))
            }
    }

    static func melden(_ aufgaben: [Tagesaufgabe], ablage: any Austauschablage, jetzt: Date = Date()) {
        guard ablage.istVerfuegbar else { return }
        try? ablage.schreiben(Meldungen(app: .meinGarten, geschriebenAm: jetzt, aufgaben: aufgaben))
    }
}
