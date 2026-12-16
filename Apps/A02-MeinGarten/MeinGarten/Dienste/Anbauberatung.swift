// Mein Garten – Hinweise zu Fruchtfolge und Mischkultur (Modulkonzept M02.05), Etappe MG8.
// Nur Hinweise: Die App ändert deshalb nichts und verbietet nichts.

import Foundation

struct Anbauberatung {
    /// Etwas, das in einem Beet steht, stand oder geplant ist.
    struct Kultur: Identifiable {
        let id: UUID
        let name: String
        let steckbrief: Steckbrief?
        /// `nil` bei Pflanzen ohne Pflanzdatum.
        let beginn: Date?
        let ende: Date?
        /// Steht noch oder kommt noch; nur dann zählt sie als Nachbar.
        let offen: Bool

        func jahr(_ kalender: Calendar) -> Int? { beginn.map { kalender.component(.year, from: $0) } }
    }

    let bibliothek: Bibliothek
    var jetzt = Date()
    var kalender = Calendar.current

    /// Einträge aus dem Anbauplan und dazu Gemüse und Kräuter, die ohne Plan im Beet stehen.
    func kulturen(in beet: Beet, ohne anbau: UUID? = nil) -> [Kultur] {
        let plan = (beet.anbauten ?? []).filter { $0.kennung != anbau && $0.anbaustand != .ausgefallen }.map {
            Kultur(id: $0.kennung, name: $0.name, steckbrief: $0.steckbrief(in: bibliothek), beginn: $0.beginn, ende: $0.ende,
                   offen: [.geplant, .angebaut].contains($0.anbaustand))
        }
        let pflanzen = (beet.pflanzen ?? []).filter { ($0.anbau ?? []).isEmpty }.compactMap { p -> Kultur? in
            guard let s = p.steckbrief(in: bibliothek), [.gemuese, .kraeuter].contains(s.gruppe) else { return nil }
            return Kultur(id: p.kennung, name: p.name, steckbrief: s, beginn: p.gepflanztAm, ende: nil, offen: p.pflanzenStatus == .aktiv)
        }
        return (plan + pflanzen).sorted { ($0.beginn ?? jetzt, $0.name) < ($1.beginn ?? jetzt, $1.name) }
    }

    // MARK: Fruchtfolge

    /// Vier Jahre im Blick (Modulkonzept): dieses Jahr und die drei davor. Auch Geplantes für später gehört dazu.
    static let jahreImBlick = 4

    /// Neuestes Jahr zuerst; Jahre ohne Eintrag sind leer.
    func fruchtfolge(in beet: Beet) -> [(jahr: Int, kulturen: [Kultur])] {
        let alle = kulturen(in: beet)
        let heute = kalender.component(.year, from: jetzt)
        let ende = max(heute, alle.compactMap { $0.jahr(kalender) }.max() ?? heute)
        return (heute - Self.jahreImBlick + 1...ende).reversed().map { jahr in (jahr, alle.filter { $0.jahr(kalender) == jahr }) }
    }

    struct Wiederholung: Equatable {
        /// Was zuletzt aus derselben Familie hier stand.
        let vorher: String
        let jahre: Int
        let familie: String
        /// Empfohlene Pause als Text; `nil` = keine Quelle nennt eine Zahl.
        let pause: String?
        /// Nur dann rät eine Quelle oder die eigene Angabe davon ab.
        let zuFrueh: Bool

        var text: String {
            let zeit = jahre == 1 ? "Im Jahr davor" : "Vor \(jahre) Jahren"
            let start = "\(zeit) stand hier \(vorher), dieselbe Familie (\(familie))."
            return start + (pause.map { " Empfohlene Pause: \($0)." } ?? " Wie lang die Pause sein soll, nennt die Quelle nicht.")
        }
    }

    static func gleicheFamilie(_ a: Steckbrief, _ b: Steckbrief) -> Bool {
        if let x = a.familie, let y = b.familie { return x.caseInsensitiveCompare(y) == .orderedSame }
        if let x = a.familieDeutsch, let y = b.familieDeutsch { return x.caseInsensitiveCompare(y) == .orderedSame }
        return false
    }

    /// Letzte frühere Kultur derselben Familie in diesem Beet, wenn sie für die Pause oder die vier Jahre noch zählt.
    func wiederholung(_ steckbrief: Steckbrief?, jahr: Int, in beet: Beet, ohne anbau: UUID? = nil) -> Wiederholung? {
        guard let steckbrief, let familie = steckbrief.familieDeutsch ?? steckbrief.familie else { return nil }
        let frueher = kulturen(in: beet, ohne: anbau).compactMap { k -> (name: String, jahr: Int)? in
            guard let j = k.jahr(kalender), j < jahr, let s = k.steckbrief, Self.gleicheFamilie(s, steckbrief) else { return nil }
            return (k.name, j)
        }
        guard let letzte = frueher.max(by: { $0.jahr < $1.jahr }) else { return nil }
        let abstand = jahr - letzte.jahr
        let angaben = Anbauangaben(steckbrief)
        // „4 Jahre Pause“ heißt: frühestens im fünften Jahr wieder.
        let zuFrueh = angaben.pause.map { abstand <= $0.von } ?? false
        guard zuFrueh || abstand < Self.jahreImBlick else { return nil }
        return Wiederholung(vorher: letzte.name, jahre: abstand, familie: familie, pause: angaben.pausenText, zuFrueh: zuFrueh)
    }

    // MARK: Mischkultur

    enum Urteil: Int, Comparable {
        case schlecht, umstritten, gut
        static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

        var bezeichnung: String {
            switch self {
            case .gut: "Gute Nachbarn"
            case .umstritten: "Quellen sind uneinig"
            case .schlecht: "Keine guten Nachbarn"
            }
        }

        var symbol: String {
            switch self {
            case .gut: "hand.thumbsup"
            case .umstritten: "questionmark.circle"
            case .schlecht: "hand.thumbsdown"
            }
        }
    }

    struct Nachbarschaft: Identifiable, Equatable {
        let a: String
        let b: String
        let urteil: Urteil
        /// Nach der eigenen Angabe in einem Steckbrief.
        let eigen: Bool
        let hinweis: String?
        var id: String { "\(a)+\(b)" }
        var namen: String { "\(a) und \(b)" }
    }

    /// Eigene Angaben gehen vor; `nil` = niemand sagt etwas dazu.
    static func nachbarn(_ a: Steckbrief, _ b: Steckbrief) -> Nachbarschaft? {
        guard a.id != b.id else { return nil }
        let gut = a.nennt(b, in: a.guteNachbarn) || b.nennt(a, in: b.guteNachbarn)
        let schlecht = a.nennt(b, in: a.schlechteNachbarn) || b.nennt(a, in: b.schlechteNachbarn)
        if gut || schlecht {
            return Nachbarschaft(a: a.name, b: b.name, urteil: gut && schlecht ? .umstritten : gut ? .gut : .schlecht, eigen: true, hinweis: nil)
        }
        guard let paar = Anbaudaten.paar(a.id, b.id) else { return nil }
        let urteil: Urteil = paar.gut == nil ? .schlecht : paar.schlecht == nil ? .gut : .umstritten
        return Nachbarschaft(a: a.name, b: b.name, urteil: urteil, eigen: false, hinweis: paar.hinweis)
    }

    /// Ohne Ende gilt: bis zum Jahresende.
    private func zeitraum(_ k: Kultur) -> ClosedRange<Date> {
        let beginn = k.beginn ?? jetzt
        // Was schon im Beet steht, steht auch heute dort.
        let bezug = k.ende == nil && k.offen ? max(beginn, jetzt) : beginn
        let jahresende = kalender.dateInterval(of: .year, for: bezug)?.end ?? bezug
        return beginn...max(beginn, k.ende ?? jahresende)
    }

    /// Alle Paare, die gleichzeitig im Beet stehen oder stehen sollen; schlechte zuerst, jedes nur einmal.
    func nachbarschaften(in beet: Beet) -> [Nachbarschaft] { nachbarschaften(kulturen(in: beet).filter(\.offen)) }

    /// Nur die Paare mit einem Eintrag, der gerade bearbeitet wird.
    func nachbarschaften(von neu: Kultur, in beet: Beet) -> [Nachbarschaft] {
        nachbarschaften(kulturen(in: beet, ohne: neu.id).filter(\.offen), mit: neu)
    }

    private func nachbarschaften(_ kulturen: [Kultur], mit neu: Kultur? = nil) -> [Nachbarschaft] {
        var gesehen: Set<Set<String>> = [], ergebnis: [Nachbarschaft] = []
        let paare = neu.map { n in kulturen.map { (n, $0) } } ?? kulturen.indices.flatMap { i in kulturen[(i + 1)...].map { (kulturen[i], $0) } }
        for (x, y) in paare {
            guard let a = x.steckbrief, let b = y.steckbrief, zeitraum(x).overlaps(zeitraum(y)),
                  !gesehen.contains([a.id, b.id]), let fund = Self.nachbarn(a, b) else { continue }
            gesehen.insert([a.id, b.id])
            ergebnis.append(fund)
        }
        return ergebnis.sorted { ($0.urteil, $0.namen) < ($1.urteil, $1.namen) }
    }

    // MARK: Zeiten

    /// Passt der Beginn zu Aussaat oder Pflanzung? `nil`, wenn es keine Zeitangabe gibt oder sie passt.
    static func zeithinweis(_ steckbrief: Steckbrief?, beginn: Date, kalender: Calendar = .current) -> String? {
        guard let steckbrief else { return nil }
        let angaben = Anbauangaben(steckbrief)
        let schritte = [Anbauschritt.aussaat, .pflanzung].filter { !angaben.zeiten($0).isEmpty }
        let drittel = Zeitfenster.drittel(beginn, kalender: kalender)
        guard !schritte.isEmpty, !schritte.contains(where: { angaben.zeiten($0).contains { $0.enthaelt(drittel) } }) else { return nil }
        return "Der Beginn liegt außerhalb der üblichen Zeit. " + schritte.map { "\($0.bezeichnung): \(angaben.text($0) ?? "")" }.joined(separator: ". ") + "."
    }
}

extension Steckbrief {
    /// Steht der andere in der Liste? Einzahl oder Mehrzahl ist egal („Möhren“, „Tomaten“).
    func nennt(_ anderer: Steckbrief, in liste: [String]?) -> Bool {
        guard let liste else { return false }
        let namen = ([anderer.name, anderer.botanisch] + anderer.weitereNamen).flatMap { [$0] + $0.components(separatedBy: " und ") }
            .map { $0.lowercased() }.filter { !$0.isEmpty }
        return liste.map { $0.lowercased() }.contains { gesucht in
            namen.contains { name in
                name == gesucht || ["n", "en", "e", "s"].contains { name + $0 == gesucht || gesucht + $0 == name }
            }
        }
    }
}
