// Mein Wetter – gespeicherte Orte verwalten (NAVIGATION.md 3.3).
//
// Regeln:
// - Der erste Ort wird automatisch Wohnort. Genau ein Ort ist Wohnort.
// - Wird der Wohnort entfernt, wird der nächste Ort in der Liste Wohnort.
// - Mit einem Ort werden auch sein Wetter- und Warnstand gelöscht.
// - Ein Ort, der schon gespeichert ist (gleiche gerundete Lage), wird nicht doppelt angelegt.

import Foundation
import LifeConnect
import SwiftData
import SwiftUI // für Array.move(fromOffsets:toOffset:)

@MainActor
struct OrteDienst {
    let kontext: ModelContext
    var jetzt: () -> Date = { Date() }

    /// Alle Orte nach Reihenfolge.
    func orte() -> [Ort] {
        (try? kontext.fetch(FetchDescriptor<Ort>(sortBy: [SortDescriptor(\.reihenfolge)]))) ?? []
    }

    /// Wohnort zuerst, dann die übrigen nach Reihenfolge (Reihenfolge beim Wischen).
    func orteZumWischen() -> [Ort] {
        let alle = orte()
        return alle.filter(\.istWohnort) + alle.filter { !$0.istWohnort }
    }

    @discardableResult
    func hinzufuegen(_ treffer: Ortstreffer) -> Ort {
        let vorhanden = orte()
        if let gleich = vorhanden.first(where: { $0.koordinate.gerundet == treffer.koordinate.gerundet }) {
            return gleich
        }
        let ort = Ort(name: treffer.name, zusatz: treffer.zusatz, koordinate: treffer.koordinate,
                      istWohnort: vorhanden.isEmpty,
                      reihenfolge: (vorhanden.map(\.reihenfolge).max() ?? -1) + 1,
                      angelegtAm: jetzt())
        kontext.insert(ort)
        try? kontext.save()
        return ort
    }

    func entfernen(_ ort: Ort) {
        let warWohnort = ort.istWohnort
        let kennung = ort.kennung.uuidString
        try? kontext.delete(model: Wetterstand.self, where: #Predicate { $0.ortKennung == kennung })
        try? kontext.delete(model: Warnstand.self, where: #Predicate { $0.ortKennung == kennung })
        let ortKennung = ort.kennung
        try? kontext.delete(model: Archivtag.self, where: #Predicate { $0.ort == ortKennung })   // Archiv des Ortes (W4)
        kontext.delete(ort)
        if warWohnort, let naechster = orte().first(where: { $0.kennung != ort.kennung }) {
            naechster.istWohnort = true
        }
        try? kontext.save()
    }

    func alsWohnort(_ ort: Ort) {
        for anderer in orte() { anderer.istWohnort = (anderer.kennung == ort.kennung) }
        try? kontext.save()
    }

    /// Verschiebt Orte wie in einer Liste (Positionen wie bei `onMove`).
    /// Legt die Rolle fest (`nil` = keine).
    func setzeRolle(_ rolle: OrtRolle?, fuer ort: Ort) {
        ort.ortRolle = rolle
        try? kontext.save()
    }

    /// Merkt sich die Teilregion für den Pollenflug.
    func setzePollenregion(_ region: Int, fuerKennung kennung: UUID) {
        guard let ort = orte().first(where: { $0.kennung == kennung }) else { return }
        ort.pollenregion = region
        try? kontext.save()
    }

    func verschieben(von quellen: IndexSet, nach ziel: Int) {
        var liste = orte()
        liste.move(fromOffsets: quellen, toOffset: ziel)
        for (position, ort) in liste.enumerated() { ort.reihenfolge = position }
        try? kontext.save()
    }
}
