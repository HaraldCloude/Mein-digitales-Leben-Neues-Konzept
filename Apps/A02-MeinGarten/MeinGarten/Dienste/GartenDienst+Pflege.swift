// Mein Garten – Arbeitsvorlagen, Zeitmessung und Ausführung, Etappe MG9.

import Foundation
import LifeTime
import SwiftData

extension GartenDienst {
    enum Pflegefehler: Error { case ungueltig }

    func eigeneVorlagen() throws -> [EigeneArbeitsvorlage] { try kontext.fetch(FetchDescriptor<EigeneArbeitsvorlage>(sortBy: [SortDescriptor(\.name)])) }

    @discardableResult
    func sichern(_ entwurf: VorlagenEntwurf, in vorhanden: EigeneArbeitsvorlage? = nil) throws -> EigeneArbeitsvorlage {
        guard entwurf.gueltig else { throw Pflegefehler.ungueltig }
        return try speichernd {
            let vorlage = vorhanden ?? EigeneArbeitsvorlage()
            if vorhanden == nil { kontext.insert(vorlage) }
            entwurf.uebertragen(auf: vorlage)
            return vorlage
        }
    }

    /// Schon eingetragene Arbeiten behalten ihre Schritte.
    func loeschen(_ vorlage: EigeneArbeitsvorlage) throws { try speichernd { kontext.delete(vorlage) } }

    // MARK: Zeitmessung

    func zeitStarten(_ arbeit: Gartenarbeit, jetzt: Date = Date()) throws {
        guard arbeit.zeitSeit == nil else { return }
        try speichernd { arbeit.zeitSeit = jetzt }
    }

    func zeitAnhalten(_ arbeit: Gartenarbeit, jetzt: Date = Date()) throws {
        try speichernd { (arbeit.zeitGesammelt, arbeit.zeitSeit) = (arbeit.sekunden(jetzt), nil) }
    }

    func zeitVerwerfen(_ arbeit: Gartenarbeit) throws { try speichernd { (arbeit.zeitGesammelt, arbeit.zeitSeit) = (0, nil) } }

    // MARK: Ausführung

    /// Trägt ein, was wirklich geschafft ist. „Teilweise“ lässt die Arbeit fällig; sonst wie Abhaken.
    @discardableResult
    func erledigen(_ arbeit: Gartenarbeit, _ entwurf: AusfuehrungEntwurf) throws -> UUID {
        guard entwurf.gueltig, !arbeit.abgeschlossen else { throw Pflegefehler.ungueltig }
        return try speichernd {
            let eintrag = verbuchen(arbeit, am: entwurf.datum, teilweise: entwurf.teilweise)
            entwurf.uebertragen(auf: eintrag)
            return eintrag.kennung
        }
    }

    /// Ohne zu speichern: Verlaufseintrag anlegen, Zeitmessung leeren und den nächsten Termin setzen.
    func verbuchen(_ arbeit: Gartenarbeit, am datum: Date, teilweise: Bool) -> Erledigung {
        let eintrag = Erledigung()
        kontext.insert(eintrag)
        (eintrag.titel, eintrag.wofuer, eintrag.art) = (arbeit.titel, arbeit.wofuer, arbeit.art)
        (eintrag.erledigtAm, eintrag.warFaelligAm, eintrag.geplanteMinuten) = (datum, arbeit.faelligAm, arbeit.geplanteMinuten)
        eintrag.teilweise = teilweise
        eintrag.arbeit = arbeit
        (arbeit.zeitSeit, arbeit.zeitGesammelt) = (nil, 0)
        if teilweise { return eintrag }
        if let naechster = zeit.naechsterTermin(arbeit.rhythmus, faellig: arbeit.faelligAm, erledigt: datum) {
            arbeit.faelligAm = naechster
        } else {
            arbeit.abgeschlossen = true
        }
        return eintrag
    }

    /// Dauer, Personen und Notiz nachtragen oder berichtigen. Tag und Umfang bleiben, weil der nächste Termin davon abhängt.
    func berichtigen(_ eintrag: Erledigung, _ entwurf: AusfuehrungEntwurf, jetzt: Date = Date()) throws {
        guard entwurf.gueltig else { throw Pflegefehler.ungueltig }
        guard (entwurf.minutenGelesen.wert, entwurf.personen, sauber(entwurf.notiz)) != (eintrag.minuten, eintrag.personen, eintrag.notiz) else { return }
        try speichernd {
            entwurf.uebertragen(auf: eintrag)
            eintrag.geaendertAm = jetzt
        }
    }
}

/// Summen für den Verlauf. Einträge ohne Dauer zählen nicht als null, sondern fehlen.
struct Arbeitszeit: Equatable {
    var erledigungen = 0
    var mitDauer = 0
    /// Verstrichene Zeit.
    var minuten = 0
    /// Zeit aller Beteiligten zusammen.
    var personenMinuten = 0
    var jeArt: [ArbeitsArt: Int] = [:]

    init(_ eintraege: [Erledigung]) {
        for e in eintraege {
            erledigungen += 1
            guard let dauer = e.minuten, let alle = e.personenMinuten else { continue }
            mitDauer += 1
            minuten += dauer
            personenMinuten += alle
            jeArt[e.arbeitsArt ?? .sonstiges, default: 0] += dauer
        }
    }
}

// MARK: - Urlaubsvertretung

/// Was in einem Zeitraum anfällt, als Text zum Weitergeben. Die App verschickt nichts und speichert den Plan nicht.
struct Vertretungsplan {
    struct Posten: Identifiable {
        let id: UUID
        let titel: String
        let ort: String?
        let tage: [Date]
        let rhythmus: Wiederholung
        let schritte: [String]
    }

    let posten: [Posten]
    /// Einmalige Arbeiten, die vorher fällig sind; sie gehören noch vor die Abreise.
    let vorher: [String]

    /// Wiederholte Arbeiten laufen so weiter, als würde jeder Termin am Tag selbst erledigt.
    @MainActor init(_ arbeiten: [Gartenarbeit], von: Date, bis: Date, jetzt: Date = Date(), zeit: Zeitangaben = Zeitangaben()) {
        let heute = zeit.tagesmitte(jetzt), anfang = zeit.tagesmitte(von), ende = zeit.tagesmitte(bis)
        var posten: [Posten] = [], vorher: [String] = []
        for arbeit in arbeiten.filter({ !$0.abgeschlossen && !$0.ruht }).sorted(by: { ($0.faelligAm, $0.titel) < ($1.faelligAm, $1.titel) }) {
            var termin = max(zeit.tagesmitte(arbeit.faelligAm), heute), tage: [Date] = []
            if arbeit.rhythmus == .einmalig, termin < anfang {
                vorher.append(arbeit.titel)
                continue
            }
            while termin <= ende, tage.count < 400 {
                if termin >= anfang { tage.append(termin) }
                guard let naechster = zeit.naechsterTermin(arbeit.rhythmus, faellig: termin, erledigt: termin), naechster > termin else { break }
                termin = naechster
            }
            guard !tage.isEmpty else { continue }
            posten.append(Posten(id: arbeit.kennung, titel: arbeit.titel, ort: Self.ort(arbeit), tage: tage, rhythmus: arbeit.rhythmus, schritte: zeilen(arbeit.anleitung)))
        }
        (self.posten, self.vorher) = (posten, vorher)
    }

    /// „Tomate, Hochbeet Süd, Hausgarten“; nur Namen, nie die Adresse.
    @MainActor private static func ort(_ a: Gartenarbeit) -> String? {
        let beet = a.beet ?? a.pflanze?.beet
        let teile = [a.pflanze?.name, beet?.name, a.bereich?.name, a.imGarten?.name].compactMap(\.self)
        return teile.isEmpty ? nil : teile.joined(separator: ", ")
    }

    static func tageText(_ posten: Posten) -> String {
        if posten.tage.count > 1, posten.rhythmus.text == "jeden Tag" { return "jeden Tag" }
        return posten.tage.map { $0.formatted(.dateTime.weekday(.abbreviated).day().month(.twoDigits).locale(Locale(identifier: "de_DE"))) }.joined(separator: "; ")
    }

    func text(von: Date, bis: Date, auswahl: Set<UUID>, mitAnleitung: Bool, hinweis: String) -> String {
        let form = Date.FormatStyle(date: .long, time: .omitted, locale: Locale(identifier: "de_DE"))
        var absaetze = ["Gartenvertretung vom \(von.formatted(form)) bis \(bis.formatted(form))"]
        if !sauber(hinweis).isEmpty { absaetze.append(sauber(hinweis)) }
        for p in posten where auswahl.contains(p.id) {
            var zeilen = ["• \(p.titel)" + (p.ort.map { " (\($0))" } ?? ""), "  Wann: \(Self.tageText(p))"]
            if mitAnleitung { zeilen += p.schritte.enumerated().map { "  \($0.offset + 1). \($0.element)" } }
            absaetze.append(zeilen.joined(separator: "\n"))
        }
        return absaetze.joined(separator: "\n\n")
    }
}
