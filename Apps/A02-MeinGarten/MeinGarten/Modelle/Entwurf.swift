// Mein Garten – Entwürfe für die Eingabe: Erst „Sichern“ schreibt in die Daten, „Abbrechen“ ändert nichts.

import Foundation

/// Zahlen so lesen und schreiben, wie man sie auf Deutsch eintippt.
enum Zahleneingabe {
    /// „2,5“ und „2.5“ ergeben 2,5. Mit Komma gelten Punkte als Tausenderpunkte. `nil` bei ungültiger Eingabe.
    static func lesen(_ text: String) -> Double? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.contains(",") { t = t.replacing(".", with: "").replacing(",", with: ".") }
        guard let zahl = Double(t), zahl.isFinite else { return nil }
        return zahl
    }

    /// Bis zu zwei Nachkommastellen mit Komma, ohne Tausenderpunkt.
    static func text(_ zahl: Double) -> String {
        zahl.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "de_DE")))
    }
}

private func sauber(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

struct BeetEntwurf: Equatable {
    var name = ""
    var art = BeetArt.beet
    var groesse = ""
    var lage: BeetLage?
    var notiz = ""

    init() {}

    init(_ beet: Beet) {
        name = beet.name
        art = beet.beetArt
        groesse = beet.groesse.map(Zahleneingabe.text) ?? ""
        lage = beet.beetLage
        notiz = beet.notiz
    }

    /// Leer ist erlaubt, sonst eine Zahl über 0.
    var groesseGueltig: Bool { sauber(groesse).isEmpty || (Zahleneingabe.lesen(groesse) ?? 0) > 0 }
    var gueltig: Bool { !sauber(name).isEmpty && groesseGueltig }

    func uebertragen(auf beet: Beet) {
        beet.name = sauber(name)
        beet.art = art.rawValue
        beet.groesse = Zahleneingabe.lesen(groesse)
        beet.lage = lage?.rawValue
        beet.notiz = sauber(notiz)
    }
}

struct PflanzeEntwurf: Equatable {
    var name = ""
    var sorte = ""
    var anzahl = "1"
    var beet: UUID?
    var gepflanzt = false
    var gepflanztAm = Date()
    var status = PflanzenStatus.aktiv
    var frostempfindlich = false
    var notiz = ""

    init(beet: UUID? = nil) { self.beet = beet }

    init(_ pflanze: Pflanze) {
        name = pflanze.name
        sorte = pflanze.sorte
        anzahl = String(pflanze.anzahl)
        beet = pflanze.beet?.kennung
        gepflanzt = pflanze.gepflanztAm != nil
        gepflanztAm = pflanze.gepflanztAm ?? Date()
        status = pflanze.pflanzenStatus
        frostempfindlich = pflanze.frostempfindlich
        notiz = pflanze.notiz
    }

    private var stueck: Int? { Int(sauber(anzahl)).flatMap { (1...99_999).contains($0) ? $0 : nil } }
    var anzahlGueltig: Bool { stueck != nil }
    var gueltig: Bool { !sauber(name).isEmpty && anzahlGueltig }

    func uebertragen(auf pflanze: Pflanze, beete: [Beet]) {
        pflanze.name = sauber(name)
        pflanze.sorte = sauber(sorte)
        pflanze.anzahl = stueck ?? 1
        pflanze.beet = beete.first { $0.kennung == beet }
        pflanze.gepflanztAm = gepflanzt ? gepflanztAm : nil
        pflanze.status = status.rawValue
        pflanze.frostempfindlich = frostempfindlich
        pflanze.notiz = sauber(notiz)
    }
}
