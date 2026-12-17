// Mein Garten – Gesundheitsfälle, Gartentagebuch, ihre Fotos und die Ereignisse für Rückblicke, Etappe MG12.

import Foundation
import LifeTime
import SwiftData

extension GartenDienst {
    enum Tagebuchfehler: Error { case ungueltig, nichtFreigegeben }

    // MARK: Gesundheit

    func faelle() throws -> [Gesundheitsfall] { try kontext.fetch(FetchDescriptor<Gesundheitsfall>(sortBy: [SortDescriptor(\.angelegtAm, order: .reverse)])) }

    @discardableResult
    func sichern(_ werte: Fallwerte, in vorhanden: Gesundheitsfall? = nil) throws -> Gesundheitsfall {
        guard werte.gueltig else { throw Tagebuchfehler.ungueltig }
        // Ein Pflanzenschutzmittel gilt erst als angewendet, wenn alles geprüft ist.
        guard !werte.massnahmen.contains(where: { $0.erledigtAm != nil && !$0.freigegeben }) else { throw Tagebuchfehler.nichtFreigegeben }
        var w = werte
        w.ortName = try ortName(pflanze: w.pflanze, beet: w.beet) ?? w.ortName
        return try speichernd {
            if let vorhanden {
                vorhanden.werte = w
                return vorhanden
            }
            let neu = Gesundheitsfall(w)
            kontext.insert(neu)
            return neu
        }
    }

    func aendern(_ fall: Gesundheitsfall, _ aenderung: (inout Fallwerte) -> Void) throws {
        var w = fall.werte
        aenderung(&w)
        try sichern(w, in: fall)
    }

    func loeschen(_ fall: Gesundheitsfall) throws {
        try speichernd {
            try bilderEntfernen(zu: fall.kennung)
            kontext.delete(fall)
        }
    }

    /// Legt eine einmalige Gartenarbeit „Nachkontrolle“ an. Die Arbeit gehört danach den Arbeiten und lässt sich dort ändern.
    func nachkontrolle(_ fall: Gesundheitsfall, am tag: Date) throws {
        let w = fall.werte
        var e = ArbeitEntwurf(zuordnung: w.pflanze.map(Zuordnung.pflanze) ?? w.beet.map(Zuordnung.beet) ?? .ueberall)
        (e.art, e.titel, e.rhythmus, e.faelligAm) = (.kontrollieren, "Nachkontrolle: \(w.titel)", .einmalig, tag)
        let arbeit = try sichern(e)
        try aendern(fall) { $0.nachkontrolle = arbeit.kennung }
    }

    private func ortName(pflanze: UUID?, beet: UUID?) throws -> String? {
        if let pflanze, let p = try pflanzen().first(where: { $0.kennung == pflanze }) { return [p.name, p.beet?.name].compactMap(\.self).joined(separator: " · ") }
        if let beet, let b = try beete().first(where: { $0.kennung == beet }) { return b.name }
        return pflanze == nil && beet == nil ? "" : nil
    }

    // MARK: Tagebuch

    func eintraege() throws -> [Tagebucheintrag] { try kontext.fetch(FetchDescriptor<Tagebucheintrag>(sortBy: [SortDescriptor(\.datum, order: .reverse), SortDescriptor(\.angelegtAm, order: .reverse)])) }

    /// Ändert sich Titel, Text oder Schlagwörter, bleibt die vorige Fassung erhalten.
    @discardableResult
    func sichern(_ werte: Eintragswerte, in vorhanden: Tagebucheintrag? = nil, jetzt: Date = .now) throws -> Tagebucheintrag {
        guard !werte.leer else { throw Tagebuchfehler.ungueltig }
        var w = werte
        w.bezugName = try bezugName(w.bezug) ?? w.bezugName
        return try speichernd {
            if let vorhanden {
                let alt = vorhanden.werte
                if (alt.titel, alt.text, alt.schlagwoerter) != (w.titel, w.text, w.schlagwoerter) {
                    vorhanden.fassungen.append(Fassung(geaendertAm: vorhanden.geaendertAm ?? vorhanden.angelegtAm, titel: alt.titel, text: alt.text, schlagwoerter: alt.schlagwoerter))
                }
                vorhanden.werte = w
                vorhanden.geaendertAm = jetzt
                return vorhanden
            }
            let neu = Tagebucheintrag(w, angelegtAm: jetzt)
            kontext.insert(neu)
            return neu
        }
    }

    func inDenPapierkorb(_ eintrag: Tagebucheintrag, jetzt: Date = .now) throws { try speichernd { eintrag.geloeschtAm = jetzt } }
    func zurueckholen(_ eintrag: Tagebucheintrag) throws { try speichernd { eintrag.geloeschtAm = nil } }

    func endgueltigLoeschen(_ eintraege: [Tagebucheintrag]) throws {
        try speichernd {
            for e in eintraege {
                try bilderEntfernen(zu: e.kennung)
                kontext.delete(e)
            }
        }
    }

    /// Beim Start: Einträge, die länger als 30 Tage im Papierkorb liegen.
    func papierkorbAufraeumen(jetzt: Date = .now) throws {
        let alt = try eintraege().filter { $0.geloeschtAm.map { Papierkorb.abgelaufen(geloeschtAm: $0, jetzt: jetzt) } ?? false }
        if !alt.isEmpty { try endgueltigLoeschen(alt) }
    }

    private func bezugName(_ bezug: Tagebuchbezug) throws -> String? {
        switch bezug {
        case .keiner: return ""
        case .garten(let k): return try gaerten().first { $0.kennung == k }?.name
        case .beet(let k): return try beete().first { $0.kennung == k }?.name
        case .pflanze(let k): return try pflanzen().first { $0.kennung == k }.map { p in [p.name, p.beet?.name].compactMap(\.self).joined(separator: " · ") }
        }
    }

    // MARK: Fotos

    func bilder(zu kennung: UUID) throws -> [Gartenbild] {
        try kontext.fetch(FetchDescriptor<Gartenbild>(predicate: #Predicate { $0.zu == kennung }, sortBy: [SortDescriptor(\.aufgenommenAm)]))
    }

    func fotosHinzufuegen(_ fotos: [Fotowerkzeug.Foto], zu kennung: UUID) throws {
        try speichernd {
            for foto in fotos { kontext.insert(Gartenbild(aufgenommenAm: foto.aufgenommenAm ?? .now, bild: foto.daten, zu: kennung)) }
        }
    }

    func loeschen(_ bild: Gartenbild) throws { try speichernd { kontext.delete(bild) } }

    private func bilderEntfernen(zu kennung: UUID) throws {
        for b in try bilder(zu: kennung) { kontext.delete(b) }
    }

    // MARK: Ereignisse für Rückblicke

    /// Nur Erledigtes und Gemessenes, nichts Geplantes.
    func ereignisse(in intervall: DateInterval) throws -> [Gartenereignis] {
        func drin(_ d: Date) -> Bool { intervall.start <= d && d < intervall.end }
        var e: [Gartenereignis] = []
        for x in try erledigungen() where drin(x.erledigtAm) {
            e.append(.init(art: .arbeit, datum: x.erledigtAm, text: [x.titel, x.wofuer].compactMap(\.self).joined(separator: " · ") + (x.teilweise ? " (teilweise)" : "")))
        }
        for x in try ernten() where drin(x.datum) {
            e.append(.init(art: .ernte, datum: x.datum, text: "\(x.name) \(x.mengeneinheit.text(x.menge))"))
        }
        for x in try beobachtungen() where drin(x.beginn) {
            e.append(.init(art: .bluete, datum: x.beginn, text: "\(x.pflanze?.name ?? "Pflanze") blüht"))
        }
        for x in try anzuchten() where drin(x.gesaetAm) {
            e.append(.init(art: .aussaat, datum: x.gesaetAm, text: [x.name, x.sorte.isEmpty ? nil : x.sorte].compactMap(\.self).joined(separator: " ") + " gesät"))
        }
        for x in try wasser() where drin(x.datum) {
            e.append(.init(art: .wasser, datum: x.datum, text: "\(x.wasserart.bezeichnung) \(x.mengeText)" + (x.ort.isEmpty ? "" : " · \(x.ort)")))
        }
        for x in try gaben() where drin(x.datum) {
            e.append(.init(art: .duengung, datum: x.datum, text: [x.name, x.mengeText, x.beet?.name ?? (x.beetName.isEmpty ? nil : x.beetName)].compactMap(\.self).joined(separator: " · ")))
        }
        for fall in try faelle() {
            let w = fall.werte
            if drin(w.begonnenAm) { e.append(.init(art: .gesundheit, datum: w.begonnenAm, text: "\(w.titel) bemerkt")) }
            if let ende = w.abgeschlossenAm, drin(ende) { e.append(.init(art: .gesundheit, datum: ende, text: "\(w.titel) abgeschlossen: \(w.ausgang?.bezeichnung ?? "ohne Angabe")")) }
        }
        return e.sorted { ($0.datum, $0.text) < ($1.datum, $1.text) }
    }
}
