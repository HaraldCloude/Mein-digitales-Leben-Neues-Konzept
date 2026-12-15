// Mein Wetter – füllt das eigene Wetterarchiv (Mein Wetter 2.0, Etappe W4, Konzept Bereich 9, D093).
//
// - Quelle: Messwerte der DWD-Stationen über Bright Sky (gleiche Quelle wie das Wetter, keine neue).
// - Rückwirkend bis zum 1. Januar des Vorjahres, damit es einen Vorjahresvergleich gibt.
// - Geladen wird in Abschnitten von höchstens 31 Tagen, nur was fehlt; die letzten 3 Tage werden
//   noch einmal geholt, weil Messwerte manchmal nachgeliefert werden.

import Foundation
import LifeConnect
import Observation
import SwiftData

@MainActor
@Observable
final class ArchivDienst {
    nonisolated static let abschnittTage = 31
    nonisolated static let nachholenTage = 3

    @ObservationIgnored private let anbieter: any Archivanbieter
    @ObservationIgnored private let jetzt: () -> Date
    /// Fortschritt beim Füllen, je Ort: geladene und alle Abschnitte.
    private(set) var fortschritt: [UUID: (fertig: Int, gesamt: Int)] = [:]
    @ObservationIgnored private var laufend: Set<UUID> = []

    init(anbieter: any Archivanbieter, jetzt: @escaping () -> Date = { Date() }) {
        self.anbieter = anbieter
        self.jetzt = jetzt
    }

    /// Erster Archivtag: 1. Januar des Vorjahres.
    nonisolated static func beginn(jetzt: Date, kalender: Calendar) -> Date {
        let jahr = kalender.component(.year, from: jetzt) - 1
        return kalender.date(from: DateComponents(year: jahr, month: 1, day: 1))!
    }

    /// Tageswerte aus Stundenwerten eines Tages.
    nonisolated static func tageswert(_ stunden: [Wetterstunde], tag: Date) -> Tageswert {
        let temperaturen = stunden.compactMap(\.temperatur)
        let regen = stunden.compactMap { $0.details?.niederschlag }
        let sonne = stunden.compactMap { $0.details?.sonnenschein }
        let boeen = stunden.compactMap { $0.details?.boeen }
        return Tageswert(tag: tag, hoechst: temperaturen.max(), tiefst: temperaturen.min(),
                         mittel: temperaturen.isEmpty ? nil : temperaturen.reduce(0, +) / Double(temperaturen.count),
                         regen: regen.isEmpty ? nil : regen.reduce(0, +),
                         sonne: sonne.isEmpty ? nil : sonne.reduce(0, +) / 60,
                         boee: boeen.max(), stunden: temperaturen.count)
    }

    /// Fehlende Zeiträume (als halboffene Abschnitte), neueste zuerst.
    nonisolated static func fehlendeAbschnitte(vorhanden: Set<Date>, von beginn: Date, bis ende: Date, kalender: Calendar) -> [Range<Date>] {
        var fehlend: [Date] = []
        var tag = beginn
        let nachholenAb = kalender.date(byAdding: .day, value: -nachholenTage, to: ende)!
        while tag < ende {
            if !vorhanden.contains(tag) || tag >= nachholenAb { fehlend.append(tag) }
            tag = kalender.date(byAdding: .day, value: 1, to: tag)!
        }
        // Aufeinanderfolgende Tage zu Abschnitten von höchstens 31 Tagen zusammenfassen.
        var abschnitte: [Range<Date>] = []
        var start: Date?
        var letzter: Date?
        var anzahl = 0
        for tag in fehlend {
            if let l = letzter, kalender.date(byAdding: .day, value: 1, to: l) == tag, anzahl < abschnittTage {
                letzter = tag
                anzahl += 1
            } else {
                if let s = start, let l = letzter { abschnitte.append(s..<kalender.date(byAdding: .day, value: 1, to: l)!) }
                start = tag
                letzter = tag
                anzahl = 1
            }
        }
        if let s = start, let l = letzter { abschnitte.append(s..<kalender.date(byAdding: .day, value: 1, to: l)!) }
        return abschnitte.reversed()
    }

    /// Ergänzt das Archiv eines Ortes bis gestern. Läuft je Ort nur einmal gleichzeitig.
    func ergaenzen(_ ort: Ort, kontext: ModelContext, kalender: Calendar = .current) async throws(WetterFehler) {
        let kennung = ort.kennung
        guard laufend.insert(kennung).inserted else { return }
        defer { laufend.remove(kennung); fortschritt[kennung] = nil }
        let koordinate = Koordinate(breitengrad: ort.breitengrad, laengengrad: ort.laengengrad)
        let heute = kalender.startOfDay(for: jetzt())
        let beginn = Self.beginn(jetzt: jetzt(), kalender: kalender)
        // Einmal laden statt je Tag nachzufragen (das Füllen läuft auf dem Hauptthread).
        var gespeichert = Dictionary(
            ((try? kontext.fetch(FetchDescriptor<Archivtag>(predicate: #Predicate { $0.ort == kennung }))) ?? []).map { ($0.tag, $0) },
            uniquingKeysWith: { a, _ in a })
        let vorhanden = Set(gespeichert.values.filter { $0.stunden >= 20 }.map(\.tag))
        let abschnitte = Self.fehlendeAbschnitte(vorhanden: vorhanden, von: beginn, bis: heute, kalender: kalender)
        fortschritt[kennung] = (0, abschnitte.count)
        for (nummer, abschnitt) in abschnitte.enumerated() {
            let stunden = try await anbieter.messwerte(fuer: koordinate, von: abschnitt.lowerBound, bis: abschnitt.upperBound)
            let jeTag = Dictionary(grouping: stunden) { kalender.startOfDay(for: $0.zeit) }
            for (tag, werte) in jeTag where tag >= abschnitt.lowerBound && tag < abschnitt.upperBound {
                let neu = Self.tageswert(werte, tag: tag)
                if let alt = gespeichert[tag] {
                    alt.uebernehmen(neu)
                } else {
                    let eintrag = Archivtag(ort: kennung, werte: neu)
                    kontext.insert(eintrag)
                    gespeichert[tag] = eintrag
                }
            }
            try? kontext.save()
            fortschritt[kennung] = (nummer + 1, abschnitte.count)
        }
    }

    func speichern(_ werte: Tageswert, ort: UUID, kontext: ModelContext) {
        let schluessel = Archivtag.schluessel(ort: ort, tag: werte.tag)
        if let vorhanden = try? kontext.fetch(FetchDescriptor<Archivtag>(predicate: #Predicate { $0.schluessel == schluessel })).first {
            vorhanden.uebernehmen(werte)
        } else {
            kontext.insert(Archivtag(ort: ort, werte: werte))
        }
    }

    /// Alle Tage eines Ortes, älteste zuerst.
    static func tage(_ ort: UUID, kontext: ModelContext) -> [Tageswert] {
        let abfrage = FetchDescriptor<Archivtag>(predicate: #Predicate { $0.ort == ort }, sortBy: [SortDescriptor(\.tag)])
        return ((try? kontext.fetch(abfrage)) ?? []).map(\.werte)
    }
}
