// Mein Leben – Entwurf für die Eingabe einer Aufgabe (Etappe ML2).

import Foundation
import LifeTime

struct AufgabeEntwurf: Equatable {
    enum Rhythmus: String, CaseIterable, Identifiable {
        case einmalig, tage, wochen, wochentage, monate, jaehrlich

        var id: String { rawValue }

        var bezeichnung: String {
            switch self {
            case .einmalig: "Einmalig"
            case .tage: "Alle … Tage"
            case .wochen: "Alle … Wochen"
            case .wochentage: "An Wochentagen"
            case .monate: "Alle … Monate"
            case .jaehrlich: "Jedes Jahr"
            }
        }

        /// Größter wählbarer Abstand; `nil`, wenn es keinen gibt.
        var hoechsterAbstand: Int? {
            switch self {
            case .tage: 365
            case .wochen: 52
            case .monate: 24
            case .einmalig, .wochentage, .jaehrlich: nil
            }
        }
    }

    var titel = ""
    var notiz = ""
    var kategorie = Aufgabenkategorie.sonstiges
    var prioritaet = Prioritaet.normal
    var dauer = 15
    var mitTermin = false
    var faelligAm = Date()
    var rhythmus = Rhythmus.einmalig
    var abstand = 1
    var wochentage: Set<Int> = []
    var abErledigung = false
    var checkliste: [Checkpunkt] = []

    init(titel: String = "", faelligAm: Date? = nil) {
        self.titel = titel
        mitTermin = faelligAm != nil
        self.faelligAm = faelligAm ?? Date()
    }

    init(_ aufgabe: Aufgabe) {
        titel = aufgabe.titel
        notiz = aufgabe.notiz
        kategorie = aufgabe.art
        prioritaet = aufgabe.stufe
        dauer = aufgabe.dauer
        mitTermin = aufgabe.faelligAm != nil
        faelligAm = aufgabe.faelligAm ?? Date()
        abErledigung = aufgabe.abErledigung
        checkliste = aufgabe.checkliste
        wiederholung = aufgabe.rhythmus
    }

    var wiederholung: Wiederholung {
        get {
            switch rhythmus {
            case .einmalig: .einmalig
            case .tage: .tage(abstand)
            case .wochen: .wochen(abstand)
            case .wochentage: .wochentage(wochentage)
            case .monate: .monate(abstand)
            case .jaehrlich: .jaehrlich
            }
        }
        set {
            switch newValue {
            case .einmalig: rhythmus = .einmalig
            case .tage(let n): (rhythmus, abstand) = (.tage, n)
            case .wochen(let n): (rhythmus, abstand) = (.wochen, n)
            case .wochentage(let tage): (rhythmus, wochentage) = (.wochentage, tage)
            case .monate(let n): (rhythmus, abstand) = (.monate, n)
            case .jaehrlich: rhythmus = .jaehrlich
            }
        }
    }

    private var endgueltigerTitel: String { titel.trimmingCharacters(in: .whitespacesAndNewlines) }
    var gueltig: Bool { !endgueltigerTitel.isEmpty && (rhythmus != .wochentage || !wochentage.isEmpty) }

    /// Eine Wiederholung braucht einen ersten Termin.
    var brauchtTermin: Bool { rhythmus != .einmalig }

    /// Füllt die Felder aus einer Vorlage; Termin und schon Eingetipptes zum Termin bleiben.
    mutating func uebernehmen(_ vorlage: Katalogvorlage) {
        titel = vorlage.titel
        kategorie = vorlage.kategorie
    }

    mutating func uebernehmen(_ vorlage: Aufgabenvorlage) {
        titel = vorlage.titel
        notiz = vorlage.notiz
        kategorie = Aufgabenkategorie(rawValue: vorlage.kategorie) ?? .sonstiges
        prioritaet = Prioritaet(rawValue: vorlage.prioritaet) ?? .normal
        dauer = vorlage.dauer
        wiederholung = Wiederholung(rawValue: vorlage.wiederholung) ?? .einmalig
        abErledigung = vorlage.abErledigung
        checkliste = vorlage.schritte.map { Checkpunkt(titel: $0) }
        if brauchtTermin { mitTermin = true }
    }

    func uebertragen(auf aufgabe: Aufgabe, zeit: Zeitangaben) {
        aufgabe.titel = endgueltigerTitel
        aufgabe.notiz = notiz
        aufgabe.kategorie = kategorie.rawValue
        aufgabe.prioritaet = prioritaet.rawValue
        aufgabe.dauer = dauer
        aufgabe.abErledigung = abErledigung && rhythmus.hoechsterAbstand != nil
        aufgabe.checkliste = checkliste.compactMap {
            var punkt = $0
            punkt.titel = punkt.titel.trimmingCharacters(in: .whitespacesAndNewlines)
            return punkt.titel.isEmpty ? nil : punkt
        }
        guard mitTermin || brauchtTermin else {
            (aufgabe.faelligAm, aufgabe.serienbeginn, aufgabe.wiederholung) = (nil, nil, Wiederholung.einmalig.rawValue)
            return
        }
        // Nur bei neuem Termin oder Rhythmus beginnt der Takt neu; ein einmal verschobener Termin verschiebt ihn nicht.
        let tag = zeit.tagesmitte(faelligAm)
        if aufgabe.faelligAm != tag || aufgabe.rhythmus != wiederholung || aufgabe.serienbeginn == nil {
            aufgabe.faelligAm = zeit.ersterTermin(wiederholung, ab: faelligAm)
            aufgabe.serienbeginn = aufgabe.faelligAm
        }
        aufgabe.wiederholung = wiederholung.rawValue
    }
}
