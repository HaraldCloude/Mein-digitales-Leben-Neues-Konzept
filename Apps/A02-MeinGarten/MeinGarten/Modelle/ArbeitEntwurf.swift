// Mein Garten – Entwurf für die Eingabe einer Gartenarbeit, Etappe MG2.

import Foundation
import LifeTime

/// Wofür eine Arbeit gilt.
enum Zuordnung: Hashable {
    /// Keine Zuordnung, gilt für alle Gärten.
    case ueberall
    case garten(UUID)
    case bereich(UUID)
    case beet(UUID)
    case pflanze(UUID)
}

struct ArbeitEntwurf: Equatable {
    enum Rhythmus: String, CaseIterable, Identifiable {
        case einmalig, tage, wochen, wochentage, jaehrlich

        var id: String { rawValue }

        var bezeichnung: String {
            switch self {
            case .einmalig: "Einmalig"
            case .tage: "Alle … Tage"
            case .wochen: "Alle … Wochen"
            case .wochentage: "An Wochentagen"
            case .jaehrlich: "Jedes Jahr"
            }
        }
    }

    var titel = ""
    var art = ArbeitsArt.giessen
    var zuordnung = Zuordnung.ueberall
    var faelligAm = Date()
    var rhythmus = Rhythmus.einmalig
    var abstand = 3
    var wochentage: Set<Int> = []
    var erinnern = true
    var vorlage = ""
    var anleitung = ""
    /// Geschätzte Minuten; leer = keine Schätzung.
    var minuten = ""

    init(zuordnung: Zuordnung = .ueberall) { self.zuordnung = zuordnung }

    init(_ vorlage: Arbeitsvorlage, zuordnung: Zuordnung = .ueberall) {
        self.zuordnung = zuordnung
        waehlen(vorlage)
    }

    /// Übernimmt Titel, Art, Schritte und Dauer. Termin, Ort und Wiederholung bleiben.
    mutating func waehlen(_ neu: Arbeitsvorlage) {
        (vorlage, titel, art, anleitung, minuten) = (neu.id, neu.name, neu.art, neu.anleitung, String(neu.geplanteMinuten))
    }

    init(_ arbeit: Gartenarbeit) {
        (vorlage, anleitung, minuten) = (arbeit.vorlage, arbeit.anleitung, arbeit.geplanteMinuten.map(String.init) ?? "")
        titel = arbeit.titel
        art = arbeit.arbeitsArt
        if let pflanze = arbeit.pflanze { zuordnung = .pflanze(pflanze.kennung) }
        else if let beet = arbeit.beet { zuordnung = .beet(beet.kennung) }
        else if let bereich = arbeit.bereich { zuordnung = .bereich(bereich.kennung) }
        else if let garten = arbeit.garten { zuordnung = .garten(garten.kennung) }
        faelligAm = arbeit.faelligAm
        erinnern = arbeit.erinnern
        switch arbeit.rhythmus {
        case .einmalig: rhythmus = .einmalig
        case .tage(let n): (rhythmus, abstand) = (.tage, n)
        case .wochen(let n): (rhythmus, abstand) = (.wochen, n)
        case .wochentage(let tage): (rhythmus, wochentage) = (.wochentage, tage)
        case .jaehrlich: rhythmus = .jaehrlich
        case .monate: rhythmus = .einmalig          // bietet Mein Garten nicht an
        }
    }

    var wiederholung: Wiederholung {
        switch rhythmus {
        case .einmalig: .einmalig
        case .tage: .tage(abstand)
        case .wochen: .wochen(abstand)
        case .wochentage: .wochentage(wochentage)
        case .jaehrlich: .jaehrlich
        }
    }

    /// Ohne eigenen Titel zählt die Art („Gießen“); nur „Sonstiges“ braucht einen.
    var endgueltigerTitel: String {
        let eigener = titel.trimmingCharacters(in: .whitespacesAndNewlines)
        return eigener.isEmpty && art != .sonstiges ? art.bezeichnung : eigener
    }

    var minutenGelesen: Minuteneingabe { Minuteneingabe(minuten) }

    var gueltig: Bool { minutenGelesen.gueltig && !endgueltigerTitel.isEmpty && (rhythmus != .wochentage || !wochentage.isEmpty) }

    @MainActor func uebertragen(auf arbeit: Gartenarbeit, dienst: GartenDienst) throws {
        arbeit.titel = endgueltigerTitel
        arbeit.art = art.rawValue
        arbeit.faelligAm = dienst.zeit.ersterTermin(wiederholung, ab: faelligAm)
        arbeit.wiederholung = wiederholung.rawValue
        arbeit.erinnern = erinnern
        (arbeit.vorlage, arbeit.anleitung, arbeit.geplanteMinuten) = (vorlage, sauber(anleitung), minutenGelesen.wert)
        (arbeit.garten, arbeit.bereich, arbeit.beet, arbeit.pflanze) = (nil, nil, nil, nil)
        switch zuordnung {
        case .ueberall: break
        case .garten(let k): arbeit.garten = try dienst.gaerten().first { $0.kennung == k }
        case .bereich(let k): arbeit.bereich = try dienst.bereiche().first { $0.kennung == k }
        case .beet(let k): arbeit.beet = try dienst.beete().first { $0.kennung == k }
        case .pflanze(let k): arbeit.pflanze = try dienst.pflanzen().first { $0.kennung == k }
        }
    }
}

/// Ganze Minuten ab 1; leer ist erlaubt.
struct Minuteneingabe: Equatable {
    static let hoechstens = 24 * 60
    let wert: Int?
    let gueltig: Bool

    init(_ text: String) {
        let t = sauber(text)
        wert = Int(t).flatMap { (1...Self.hoechstens).contains($0) ? $0 : nil }
        gueltig = t.isEmpty || wert != nil
    }
}

/// Was beim Erledigen wirklich war.
struct AusfuehrungEntwurf: Equatable {
    var datum = Date()
    var teilweise = false
    var minuten = ""
    var personen = 1
    var notiz = ""

    /// Schlägt die gemessene Zeit vor; gilt erst nach „Sichern“.
    init(_ arbeit: Gartenarbeit, jetzt: Date = Date()) {
        datum = jetzt
        if arbeit.gemesseneZeit { minuten = String(min(Minuteneingabe.hoechstens, max(1, Int((arbeit.sekunden(jetzt) / 60).rounded())))) }
    }

    init(_ eintrag: Erledigung) {
        (datum, teilweise, personen, notiz) = (eintrag.erledigtAm, eintrag.teilweise, max(1, eintrag.personen), eintrag.notiz)
        minuten = eintrag.minuten.map(String.init) ?? ""
    }

    var minutenGelesen: Minuteneingabe { Minuteneingabe(minuten) }
    var gueltig: Bool { minutenGelesen.gueltig && personen >= 1 }

    func uebertragen(auf eintrag: Erledigung) {
        (eintrag.minuten, eintrag.personen, eintrag.notiz) = (minutenGelesen.wert, personen, sauber(notiz))
    }
}

struct VorlagenEntwurf: Equatable {
    var name = ""
    var art = ArbeitsArt.sonstiges
    var schritte = ""
    var werkzeug = ""
    var material = ""
    var sicherheit = ""
    var schnittrecht = false
    var frostfrei = false
    var minuten = String(Arbeitsvorlage.anfangsMinuten)

    init() {}

    init(_ vorlage: Arbeitsvorlage) {
        (name, art, minuten) = (vorlage.name, vorlage.art, String(vorlage.geplanteMinuten))
        (schritte, werkzeug) = (vorlage.anleitung, vorlage.werkzeug.joined(separator: "\n"))
        (material, sicherheit) = (vorlage.material.joined(separator: "\n"), vorlage.sicherheit.joined(separator: "\n"))
        (schnittrecht, frostfrei) = (vorlage.schnittrecht == true, vorlage.frostfrei == true)
    }

    var gueltig: Bool { !sauber(name).isEmpty && Minuteneingabe(minuten).gueltig }

    func uebertragen(auf v: EigeneArbeitsvorlage) {
        (v.name, v.art, v.schritte, v.werkzeug) = (sauber(name), art.rawValue, sauber(schritte), sauber(werkzeug))
        (v.material, v.sicherheit, v.schnittrecht, v.frostfrei) = (sauber(material), sauber(sicherheit), schnittrecht, frostfrei)
        v.minuten = Minuteneingabe(minuten).wert
    }
}
