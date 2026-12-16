// Mein Garten – Entwürfe für Anbauplan und Anzucht: Erst „Sichern“ schreibt in die Daten, Etappe MG8.

import Foundation

/// Ganze Zahl; leer ergibt `nil`, `gueltig` sagt, ob die Eingabe stimmt.
private func ganzeZahl(_ text: String, _ bereich: ClosedRange<Int>) -> (wert: Int?, gueltig: Bool) {
    let t = sauber(text)
    guard !t.isEmpty else { return (nil, true) }
    guard let zahl = Int(t), bereich.contains(zahl) else { return (nil, false) }
    return (zahl, true)
}

struct AnbauEntwurf: Equatable {
    var name = ""
    var sorte = ""
    var steckbrief = ""
    var beet: UUID?
    var beginn = Date()
    var mitEnde = false
    var ende = Date()
    var stand = Anbaustand.geplant
    var anzahl = ""
    var notiz = ""

    init(beet: UUID? = nil, beginn: Date = Date()) { (self.beet, self.beginn, ende) = (beet, beginn, beginn) }

    init(_ steckbrief: Steckbrief, beginn: Date = Date()) {
        self.init(beginn: beginn)
        (name, self.steckbrief) = (steckbrief.name, steckbrief.id)
    }

    init(_ anbau: Anbau) {
        (name, sorte, steckbrief, beet) = (anbau.name, anbau.sorte, anbau.steckbrief, anbau.beet?.kennung)
        (beginn, mitEnde, ende) = (anbau.beginn, anbau.ende != nil, anbau.ende ?? anbau.beginn)
        (stand, anzahl, notiz) = (anbau.anbaustand, anbau.anzahl.map(String.init) ?? "", anbau.notiz)
    }

    var anzahlGelesen: Int? { ganzeZahl(anzahl, 1...99_999).wert }
    var anzahlGueltig: Bool { ganzeZahl(anzahl, 1...99_999).gueltig }
    var endeGueltig: Bool { !mitEnde || Calendar.current.startOfDay(for: ende) >= Calendar.current.startOfDay(for: beginn) }
    var gueltig: Bool { !sauber(name).isEmpty && beet != nil && anzahlGueltig && endeGueltig }

    func uebertragen(auf anbau: Anbau, beete: [Beet]) {
        (anbau.name, anbau.sorte, anbau.steckbrief) = (sauber(name), sauber(sorte), steckbrief)
        (anbau.beginn, anbau.ende, anbau.stand) = (beginn, mitEnde ? ende : nil, stand.rawValue)
        (anbau.anzahl, anbau.notiz) = (anzahlGelesen, sauber(notiz))
        anbau.beet = beete.first { $0.kennung == beet }
        anbau.beetName = anbau.beet?.name ?? anbau.beetName
    }
}

struct AnzuchtEntwurf: Equatable {
    var name = ""
    var sorte = ""
    var steckbrief = ""
    var gesaetAm = Date()
    var gesaet = ""
    var ort = ""
    var notiz = ""
    var saatgut: UUID?
    /// Nur beim Anlegen: Menge, die vom Bestand abgeht, in der Einheit des Artikels.
    var verbrauch = ""
    /// Schon gekeimt; weniger Samen können es nicht gewesen sein.
    private(set) var gekeimt = 0

    init() {}

    init(_ steckbrief: Steckbrief) { (name, self.steckbrief) = (steckbrief.name, steckbrief.id) }

    init(_ anzucht: Anzucht) {
        (name, sorte, steckbrief) = (anzucht.name, anzucht.sorte, anzucht.steckbrief)
        (gesaetAm, gesaet, ort, notiz) = (anzucht.gesaetAm, String(anzucht.gesaet), anzucht.ort, anzucht.notiz)
        (saatgut, gekeimt) = (anzucht.saatgut?.kennung, anzucht.gekeimt ?? 0)
    }

    /// Saatgut wählen: Der Name kommt vom Artikel, wenn noch keiner da steht.
    mutating func waehlen(_ artikel: Lagerartikel?) {
        saatgut = artikel?.kennung
        verbrauch = ""
        if let artikel, sauber(name).isEmpty { name = artikel.name }
    }

    var gesaetGelesen: Int? { ganzeZahl(gesaet, max(1, gekeimt)...99_999).wert }

    /// `nil` bei ungültiger Eingabe, 0 ohne Angabe.
    func verbrauchGelesen(bestand: Double?) -> Double? {
        guard let bestand, !sauber(verbrauch).isEmpty else { return 0 }
        return Menge.lesen(verbrauch).flatMap { $0 <= bestand ? $0 : nil }
    }

    func gueltig(bestand: Double?) -> Bool { !sauber(name).isEmpty && gesaetGelesen != nil && verbrauchGelesen(bestand: bestand) != nil }

    func uebertragen(auf anzucht: Anzucht) {
        (anzucht.name, anzucht.sorte, anzucht.steckbrief) = (sauber(name), sauber(sorte), steckbrief)
        (anzucht.gesaetAm, anzucht.gesaet) = (gesaetAm, gesaetGelesen ?? anzucht.gesaet)
        (anzucht.ort, anzucht.notiz) = (sauber(ort), sauber(notiz))
    }
}

/// Was seit der Aussaat passiert ist.
struct AnzuchtstandEntwurf: Equatable {
    var gekeimt: String
    var gekeimtAm: Date
    var pikiert: Bool
    var pikiertAm: Date
    var verloren: String
    let gesaet: Int
    let ausgepflanzt: Int

    init(_ anzucht: Anzucht, jetzt: Date = Date()) {
        gekeimt = anzucht.gekeimt.map(String.init) ?? ""
        gekeimtAm = anzucht.gekeimtAm ?? jetzt
        (pikiert, pikiertAm) = (anzucht.pikiertAm != nil, anzucht.pikiertAm ?? jetzt)
        verloren = anzucht.verloren > 0 ? String(anzucht.verloren) : ""
        (gesaet, ausgepflanzt) = (anzucht.gesaet, anzucht.ausgepflanzt)
    }

    /// `nil`, wenn mehr gekeimt als gesät oder mehr verloren als vorhanden ist.
    var werte: (gekeimt: Int, verloren: Int)? {
        guard let keime = ganzeZahl(gekeimt, 0...max(0, gesaet)).wert else { return nil }
        let weg = ganzeZahl(verloren, 0...max(0, keime))
        guard weg.gueltig, (weg.wert ?? 0) + ausgepflanzt <= keime else { return nil }
        return (keime, weg.wert ?? 0)
    }
}

struct AuspflanzenEntwurf: Equatable {
    var anzahl: String
    var beet: UUID?
    var datum = Date()

    init(_ anzucht: Anzucht) { anzahl = String(anzucht.uebrig) }

    func gelesen(uebrig: Int) -> Int? { ganzeZahl(anzahl, 1...max(1, uebrig)).wert.flatMap { $0 <= uebrig ? $0 : nil } }
}
