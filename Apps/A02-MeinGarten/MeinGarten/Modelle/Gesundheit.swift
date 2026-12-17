// Mein Garten – Pflanzengesundheit (Modulkonzept M02.09), Etappe MG12.
// Symptome sind Beschreibungen, keine Diagnose. Die App stellt keine Diagnose, nennt keine Mengen und keine Wartezeiten
// und wendet nichts an. Vorbeugende und nichtchemische Maßnahmen stehen vorn.

import Foundation
import SwiftData

enum Symptom: String, CaseIterable, Identifiable, Codable, Sendable {
    case gelbeBlaetter, flecken, belag, frass, verformt, welk, klebrig, gespinst, tiere, faeulnis, fruechte, kuemmer, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gelbeBlaetter: "Gelbe oder blasse Blätter"
        case .flecken: "Flecken auf Blättern"
        case .belag: "Weißer oder grauer Belag"
        case .frass: "Löcher oder Fraßspuren"
        case .verformt: "Eingerollte oder verformte Blätter"
        case .welk: "Welk"
        case .klebrig: "Klebrige Blätter"
        case .gespinst: "Gespinste"
        case .tiere: "Tiere zu sehen"
        case .faeulnis: "Faule Stellen"
        case .fruechte: "Schäden an Früchten"
        case .kuemmer: "Wächst schlecht"
        case .sonstiges: "Sonstiges"
        }
    }
}

/// Von wenig nach viel.
enum Ausbreitung: Int, CaseIterable, Identifiable, Codable, Sendable, Comparable {
    case einzeln = 1, teil, ganz, mehrere, beet

    var id: Int { rawValue }
    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    var bezeichnung: String {
        switch self {
        case .einzeln: "Einzelne Blätter oder Triebe"
        case .teil: "Ein Teil der Pflanze"
        case .ganz: "Die ganze Pflanze"
        case .mehrere: "Mehrere Pflanzen"
        case .beet: "Das ganze Beet"
        }
    }
}

enum Ursachenart: String, CaseIterable, Identifiable, Codable, Sendable {
    case krankheit, schaedling, stress, unbekannt

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .krankheit: "Krankheit"
        case .schaedling: "Schädling"
        case .stress: "Wetter, Standort oder Nährstoffe"
        case .unbekannt: "Weiß ich nicht"
        }
    }
}

enum Verdachtsstand: String, CaseIterable, Identifiable, Codable, Sendable {
    case vermutet, bestaetigt, verworfen

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .vermutet: "Vermutet"
        case .bestaetigt: "Bestätigt"
        case .verworfen: "Verworfen"
        }
    }
}

/// In der Reihenfolge, in der man sie prüfen sollte (integrierter Pflanzenschutz).
enum Massnahmenart: Int, CaseIterable, Identifiable, Codable, Sendable {
    case vorbeugen = 1, hygiene, standort, mechanisch, biologisch, chemisch

    var id: Int { rawValue }

    var bezeichnung: String {
        switch self {
        case .vorbeugen: "Vorbeugen"
        case .hygiene: "Befallenes entfernen, sauber arbeiten"
        case .standort: "Standort oder Pflege ändern"
        case .mechanisch: "Mechanisch, z. B. absammeln oder Netz"
        case .biologisch: "Biologisch, z. B. Nützlinge"
        case .chemisch: "Pflanzenschutzmittel"
        }
    }
}

enum Wirkung: String, CaseIterable, Identifiable, Codable, Sendable {
    case geholfen, etwas, nicht, unklar

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .geholfen: "Hat geholfen"
        case .etwas: "Hat etwas geholfen"
        case .nicht: "Hat nicht geholfen"
        case .unklar: "Noch unklar"
        }
    }
}

enum Fallausgang: String, CaseIterable, Identifiable, Codable, Sendable {
    case gesund, eingedaemmt, verloren, unklar

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gesund: "Wieder gesund"
        case .eingedaemmt: "Eingedämmt"
        case .verloren: "Pflanze verloren"
        case .unklar: "Unklar"
        }
    }
}

enum Verlaufstrend: Equatable {
    case breitetSichAus, gleich, gehtZurueck

    var bezeichnung: String {
        switch self {
        case .breitetSichAus: "Breitet sich aus"
        case .gleich: "Unverändert"
        case .gehtZurueck: "Geht zurück"
        }
    }
}

struct Beobachtung: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var datum = Date.now
    var symptome: [Symptom] = []
    var ausbreitung: Ausbreitung?
    var notiz = ""

    func gueltig(jetzt: Date = .now) -> Bool {
        (!symptome.isEmpty || !notiz.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) && datum <= jetzt.addingTimeInterval(60)
    }

    var symptomText: String { symptome.isEmpty ? "ohne Symptom" : symptome.map(\.bezeichnung).joined(separator: ", ") }
}

struct Verdacht: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var name = ""
    var art = Ursachenart.unbekannt
    var stand = Verdachtsstand.vermutet
    /// Woher der Verdacht kommt, z. B. ein Buch, eine Webseite oder die Gärtnerei.
    var quelle = ""
    var notiz = ""
    var datum = Date.now

    var gueltig: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

struct Massnahme: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var art = Massnahmenart.vorbeugen
    var text = ""
    var erledigtAm: Date?
    var wirkung: Wirkung?
    var nebenwirkung = ""
    /// Nur bei Pflanzenschutzmitteln: Die Angaben kommen vom Etikett und aus der Zulassung, nie von der App.
    var zulassungGeprueft = false
    var etikettGelesen = false
    /// So, wie es auf dem Etikett steht, z. B. „7 Tage“ oder „entfällt“. Leer heißt unbekannt.
    var wartezeit = ""
    var angelegtAm = Date.now

    var gueltig: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var wartezeitBekannt: Bool { !wartezeit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    /// Ein Pflanzenschutzmittel lässt sich erst als erledigt eintragen, wenn Zulassung, Etikett und Wartezeit geprüft sind.
    var freigegeben: Bool { art != .chemisch || (zulassungGeprueft && etikettGelesen && wartezeitBekannt) }
    var fehlendePruefungen: [String] {
        guard art == .chemisch else { return [] }
        return [zulassungGeprueft ? nil : "Zulassung für diese Pflanze", etikettGelesen ? nil : "Etikett", wartezeitBekannt ? nil : "Wartezeit"].compactMap(\.self)
    }
}

struct Fallwerte: Codable, Equatable, Sendable {
    var id = UUID()
    var titel = ""
    var pflanze: UUID?
    var beet: UUID?
    /// Name von Pflanze und Beet beim Anlegen; bleibt lesbar, wenn beide gelöscht werden.
    var ortName = ""
    var begonnenAm = Date.now
    var abgeschlossenAm: Date?
    var ausgang: Fallausgang?
    var beobachtungen: [Beobachtung] = []
    var verdachte: [Verdacht] = []
    var massnahmen: [Massnahme] = []
    /// Kennung der Gartenarbeit „Nachkontrolle“, falls angelegt.
    var nachkontrolle: UUID?
    var notiz = ""

    var offen: Bool { abgeschlossenAm == nil }
    var gueltig: Bool { !titel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    /// Neueste zuerst.
    var verlauf: [Beobachtung] { beobachtungen.sorted { $0.datum > $1.datum } }
    var symptome: Set<Symptom> { Set(beobachtungen.flatMap(\.symptome)) }
    /// Vorbeugendes zuerst, innerhalb einer Art die älteste zuerst.
    var massnahmenGeordnet: [Massnahme] { massnahmen.sorted { ($0.art.rawValue, $0.angelegtAm) < ($1.art.rawValue, $1.angelegtAm) } }
    var bestaetigt: Verdacht? { verdachte.first { $0.stand == .bestaetigt } }

    /// Vergleicht die letzten beiden Beobachtungen mit Angabe zur Ausbreitung.
    var trend: Verlaufstrend? {
        let mit = beobachtungen.filter { $0.ausbreitung != nil }.sorted { $0.datum < $1.datum }
        guard mit.count >= 2, let neu = mit.last?.ausbreitung, let vorher = mit.dropLast().last?.ausbreitung else { return nil }
        return neu > vorher ? .breitetSichAus : neu < vorher ? .gehtZurueck : .gleich
    }

    /// Regeln aus dem Konzept, als Hinweise auf der Seite des Falls.
    var hinweise: [String] {
        var h: [String] = []
        let chemisch = massnahmen.filter { $0.art == .chemisch }
        if !chemisch.isEmpty, !massnahmen.contains(where: { $0.art != .chemisch }) {
            h.append("Prüfe zuerst vorbeugende, mechanische oder biologische Möglichkeiten.")
        }
        for m in chemisch where !m.freigegeben {
            h.append("„\(m.text)“: noch nicht geprüft: \(m.fehlendePruefungen.joined(separator: ", ")). Erst danach lässt sich das Mittel als angewendet eintragen.")
        }
        if chemisch.contains(where: { !$0.wartezeitBekannt }) {
            h.append("Wartezeit unbekannt: Vor der Ernte auf dem Etikett nachsehen.")
        }
        if offen, !verdachte.isEmpty, bestaetigt == nil {
            h.append("Die Ursache ist nicht bestätigt. Bei Unsicherheit hilft eine Gärtnerei oder der Pflanzenschutzdienst.")
        }
        if offen, let letzte = massnahmen.compactMap(\.erledigtAm).max(), !beobachtungen.contains(where: { $0.datum > letzte }) {
            h.append("Nach der letzten Maßnahme gibt es noch keine Beobachtung. Schau nach, ob sie gewirkt hat.")
        }
        return h
    }

    /// Kurz für Listen, z. B. „Gelbe Blätter, Welk · Breitet sich aus“.
    var zusammenfassung: String {
        let s = Symptom.allCases.filter(symptome.contains).map(\.bezeichnung)
        let teile = [s.isEmpty ? nil : s.joined(separator: ", "), bestaetigt?.name ?? verdachte.first(where: { $0.stand == .vermutet }).map { "Verdacht: \($0.name)" },
                     offen ? trend?.bezeichnung : ausgang?.bezeichnung]
        return teile.compactMap(\.self).joined(separator: " · ")
    }
}

@Model
final class Gesundheitsfall {
    var kennung: UUID = UUID()
    var titel: String = ""
    /// Fallwerte als JSON.
    var daten: Data = Data()
    var angelegtAm: Date = Date.now

    init(_ werte: Fallwerte, angelegtAm: Date = .now) {
        self.angelegtAm = angelegtAm
        self.werte = werte
    }

    var werte: Fallwerte {
        get { (try? JSONDecoder().decode(Fallwerte.self, from: daten)) ?? Fallwerte(id: kennung, titel: titel) }
        set { (kennung, titel, daten) = (newValue.id, newValue.titel, (try? JSONEncoder().encode(newValue)) ?? daten) }
    }
}

/// Fotos zu einem Gesundheitsfall oder einem Tagebucheintrag; wie alle Fotos der App verkleinert und ohne Aufnahmeort.
@Model
final class Gartenbild {
    var kennung: UUID = UUID()
    var aufgenommenAm: Date = Date.now
    @Attribute(.externalStorage) var bild: Data = Data()
    /// Kennung des Falls oder Eintrags.
    var zu: UUID = UUID()

    init(kennung: UUID = UUID(), aufgenommenAm: Date = .now, bild: Data, zu: UUID) {
        (self.kennung, self.aufgenommenAm, self.bild, self.zu) = (kennung, aufgenommenAm, bild, zu)
    }
}
