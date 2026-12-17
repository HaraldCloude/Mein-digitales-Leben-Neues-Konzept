// Mein Garten – Blühkalender und Standortvergleich, Etappe MG11. Beide rechnen nur mit bekannten Angaben.

import Foundation

struct Bluehzeile: Identifiable, Equatable {
    var id: String
    var name: String
    /// Leer = Steckbrief fehlt.
    var steckbrief = ""
    var farben: [Bluetenfarbe] = []
    var monate: Set<Int> = []
    /// z. B. „Juni bis August“
    var zeit = ""
    var orte: [String] = []
    var farn = false

    init(id: String, name: String) { (self.id, self.name) = (id, name) }

    init(_ s: Steckbrief) {
        self.init(id: s.id, name: s.name)
        (steckbrief, farben, farn) = (s.id, s.bluetenfarben ?? [], s.istFarn)
        if let b = s.bluete, !farn { (monate, zeit) = (Set((1...12).filter(b.enthaelt)), b.text) }
    }
}

struct Bluehkalender: Equatable {
    /// Für „Lücken“ muss bei mindestens drei Pflanzen und vier von fünf die Blütezeit bekannt sein.
    static let mindestens = 3, abdeckung = 0.8
    static let saison = 3...10

    let bekannt: [Bluehzeile]
    let unbekannt: [Bluehzeile]
    let farne: [Bluehzeile]

    /// Sortiert nach dem Monat, in dem die Blüte beginnt.
    init(_ zeilen: [Bluehzeile]) {
        func name(_ a: Bluehzeile, _ b: Bluehzeile) -> Bool { a.name.localizedStandardCompare(b.name) == .orderedAscending }
        bekannt = zeilen.filter { !$0.monate.isEmpty }.sorted { a, b in Self.beginn(a) == Self.beginn(b) ? name(a, b) : Self.beginn(a) < Self.beginn(b) }
        unbekannt = zeilen.filter { $0.monate.isEmpty && !$0.farn }.sorted(by: name)
        farne = zeilen.filter { $0.monate.isEmpty && $0.farn }.sorted(by: name)
    }

    /// Erster Monat nach einer Pause; so beginnt „November bis Februar“ im November.
    private static func beginn(_ z: Bluehzeile) -> Int { (1...12).first { z.monate.contains($0) && !z.monate.contains($0 == 1 ? 12 : $0 - 1) } ?? 1 }

    var leer: Bool { bekannt.isEmpty && unbekannt.isEmpty && farne.isEmpty }
    /// Anzahl blühender Arten für Januar bis Dezember.
    var jeMonat: [Int] { (1...12).map { m in bekannt.filter { $0.monate.contains(m) }.count } }
    var genugBekannt: Bool { bekannt.count >= Self.mindestens && Double(bekannt.count) >= Self.abdeckung * Double(bekannt.count + unbekannt.count) }
    /// Monate von März bis Oktober ohne Blüte; `nil`, wenn dafür zu wenig bekannt ist.
    var luecken: [Int]? { genugBekannt ? Self.saison.filter { jeMonat[$0 - 1] == 0 } : nil }

    var lueckenText: String {
        guard let luecken else {
            return "Für Blühlücken ist zu wenig bekannt: Die Blütezeit steht bei \(bekannt.count) von \(bekannt.count + unbekannt.count) Pflanzen fest. Nötig sind mindestens drei Pflanzen und vier von fünf."
        }
        guard !luecken.isEmpty else { return "Von März bis Oktober blüht in jedem Monat etwas." }
        let frei = "Von März bis Oktober ohne bekannte Blüte: \(luecken.map { Monatsspanne.namen[$0 - 1] }.formatted(.list(type: .and).locale(Locale(identifier: "de_DE"))))."
        return unbekannt.isEmpty ? frei : frei + " Nicht mitgezählt: \(unbekannt.count) mit unbekannter Blütezeit."
    }

    /// Aktive Pflanzen, gleiche Arten in einer Zeile. Gemüse zählt nicht mit.
    /// - Parameter jahr: `nil` = Blütezeit aus dem Steckbrief, sonst die eigenen Beobachtungen dieses Jahres.
    static func zeilen(_ pflanzen: [Pflanze], _ bibliothek: Bibliothek, jahr: Int?, jetzt: Date = Date()) -> [Bluehzeile] {
        var ergebnis: [String: Bluehzeile] = [:]
        for p in pflanzen {
            let s = p.steckbrief(in: bibliothek)
            if s?.gruppe == .gemuese { continue }
            let id = s?.id ?? p.name.lowercased()
            var z = ergebnis[id] ?? s.map(Bluehzeile.init) ?? Bluehzeile(id: id, name: p.name)
            if let jahr {
                if ergebnis[id] == nil { (z.monate, z.zeit) = ([], "") }
                let funde = (p.blueten ?? []).filter { !$0.monate(in: jahr, jetzt: jetzt).isEmpty }.sorted { $0.beginn < $1.beginn }
                for f in funde {
                    z.monate.formUnion(f.monate(in: jahr, jetzt: jetzt))
                    z.zeit += (z.zeit.isEmpty ? "" : "; ") + f.zeitraum
                }
            }
            if let ort = p.beet?.name, !z.orte.contains(ort) { z.orte.append(ort) }
            ergebnis[id] = z
        }
        return Array(ergebnis.values)
    }
}

/// Vergleicht die Lage der Beete mit dem Licht, das die Pflanzen in der Natur haben.
struct Standortpruefung {
    struct Hinweis: Identifiable {
        let id: UUID
        let name: String
        let beet: String
        let text: String
        /// Zwei Stufen auseinander: Sonne gegen Schatten.
        let deutlich: Bool
    }

    private(set) var hinweise: [Hinweis] = []
    private(set) var passend = 0
    /// Name mit Grund.
    private(set) var ungeprueft: [(id: UUID, text: String)] = []

    init(_ pflanzen: [Pflanze], _ bibliothek: Bibliothek) {
        let stufe: [Lichtbedarf: Int] = [.sonnig: 0, .halbschattig: 1, .schattig: 2]
        for p in pflanzen.sorted(by: { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) {
            guard let beet = p.beet else { ungeprueft.append((p.kennung, "\(p.name): steht in keinem Beet")); continue }
            guard let lage = beet.beetLage else { ungeprueft.append((p.kennung, "\(p.name): Lage von „\(beet.name)“ fehlt")); continue }
            guard let licht = p.steckbrief(in: bibliothek)?.licht else { ungeprueft.append((p.kennung, "\(p.name): Lichtbedarf unbekannt")); continue }
            let weite = abs((stufe[licht] ?? 0) - (stufe[lage.licht] ?? 0))
            if weite == 0 { passend += 1; continue }
            hinweise.append(Hinweis(id: p.kennung, name: p.name, beet: beet.name, text: "Lage: \(lage.bezeichnung). Die Pflanze wächst in der Natur \(licht.bezeichnung).",
                                    deutlich: weite == 2))
        }
        hinweise.sort { $0.deutlich && !$1.deutlich }
    }
}
