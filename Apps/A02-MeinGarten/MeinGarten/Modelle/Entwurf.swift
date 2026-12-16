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

/// Leer ist erlaubt, sonst eine Zahl über 0.
private func massGueltig(_ text: String) -> Bool { sauber(text).isEmpty || (Zahleneingabe.lesen(text) ?? 0) > 0 }

struct GartenEntwurf: Equatable {
    var name = ""
    var arten: Set<GartenArt> = []
    var groesse = ""
    var adresse = ""
    var licht: BeetLage?
    var ausrichtung: Himmelsrichtung?
    var mikroklima = ""
    var zugang = ""
    var wetterort: String?
    var notiz = ""
    var favorit = false

    init() {}

    init(_ garten: Garten) {
        name = garten.name
        arten = Set(garten.gartenArten)
        groesse = garten.groesse.map(Zahleneingabe.text) ?? ""
        adresse = garten.adresse
        licht = garten.lichtLage
        ausrichtung = garten.himmelsrichtung
        mikroklima = garten.mikroklima
        zugang = garten.zugang
        wetterort = garten.wetterort
        notiz = garten.notiz
        favorit = garten.favorit
    }

    var groesseGueltig: Bool { massGueltig(groesse) }
    var gueltig: Bool { !sauber(name).isEmpty && groesseGueltig }

    func uebertragen(auf garten: Garten) {
        garten.name = sauber(name)
        garten.arten = GartenArt.text(arten)
        garten.groesse = Zahleneingabe.lesen(groesse)
        garten.adresse = sauber(adresse)
        garten.licht = licht?.rawValue
        garten.ausrichtung = ausrichtung?.rawValue
        garten.mikroklima = sauber(mikroklima)
        garten.zugang = sauber(zugang)
        garten.wetterort = wetterort
        garten.notiz = sauber(notiz)
        garten.favorit = favorit
    }
}

struct BereichEntwurf: Equatable {
    var name = ""
    var art = BereichsArt.sonstiges
    var groesse = ""
    var licht: BeetLage?
    /// Liegt in diesem Bereich; `nil` = direkt im Garten.
    var eltern: UUID?
    var notiz = ""

    init(eltern: UUID? = nil) { self.eltern = eltern }

    init(_ bereich: Gartenbereich) {
        name = bereich.name
        art = bereich.bereichsArt
        groesse = bereich.groesse.map(Zahleneingabe.text) ?? ""
        licht = bereich.lichtLage
        eltern = bereich.eltern?.kennung
        notiz = bereich.notiz
    }

    /// Ohne eigenen Namen zählt die Art („Rasen“); nur „Sonstiges“ braucht einen.
    var endgueltigerName: String {
        let eigener = sauber(name)
        return eigener.isEmpty && art != .sonstiges ? art.bezeichnung : eigener
    }
    var groesseGueltig: Bool { massGueltig(groesse) }
    var gueltig: Bool { !endgueltigerName.isEmpty && groesseGueltig }

    func uebertragen(auf bereich: Gartenbereich) {
        bereich.name = endgueltigerName
        bereich.art = art.rawValue
        bereich.groesse = Zahleneingabe.lesen(groesse)
        bereich.licht = licht?.rawValue
        bereich.notiz = sauber(notiz)
    }
}

struct BeetEntwurf: Equatable {
    var name = ""
    var typen: Set<BeetTyp> = []
    var groesse = ""
    var hoehe = ""
    var lage: BeetLage?
    var ziel = ""
    var zugang = ""
    var notiz = ""
    var favorit = false
    /// `nil` = der erste Garten.
    var garten: UUID?
    var bereich: UUID?

    init(garten: UUID? = nil, bereich: UUID? = nil) {
        self.garten = garten
        self.bereich = bereich
    }

    init(_ beet: Beet) {
        name = beet.name
        typen = Set(beet.beetTypen)
        groesse = beet.groesse.map(Zahleneingabe.text) ?? ""
        hoehe = beet.hoehe.map(Zahleneingabe.text) ?? ""
        lage = beet.beetLage
        ziel = beet.ziel
        zugang = beet.zugang
        notiz = beet.notiz
        favorit = beet.favorit
        garten = beet.garten?.kennung
        bereich = beet.bereich?.kennung
    }

    /// Füllt die Felder der Vorlage; ein schon eingetragener Name und der Ort bleiben.
    mutating func anwenden(_ vorlage: MitgelieferteVorlage) {
        if sauber(name).isEmpty { name = vorlage.name }
        (typen, lage, ziel) = (vorlage.typen, vorlage.lage, vorlage.ziel)
    }

    mutating func anwenden(_ vorlage: Beetvorlage) {
        if sauber(name).isEmpty { name = vorlage.name }
        typen = Set(BeetTyp.aus(vorlage.typen))
        groesse = vorlage.groesse.map(Zahleneingabe.text) ?? ""
        hoehe = vorlage.hoehe.map(Zahleneingabe.text) ?? ""
        lage = vorlage.lage.flatMap(BeetLage.init(rawValue:))
        (ziel, zugang, notiz) = (vorlage.ziel, vorlage.zugang, vorlage.notiz)
    }

    var groesseGueltig: Bool { massGueltig(groesse) }
    var hoeheGueltig: Bool { massGueltig(hoehe) }
    var gueltig: Bool { !sauber(name).isEmpty && groesseGueltig && hoeheGueltig }

    func uebertragen(auf beet: Beet) {
        beet.name = sauber(name)
        beet.typen = BeetTyp.text(typen)
        beet.groesse = Zahleneingabe.lesen(groesse)
        beet.hoehe = Zahleneingabe.lesen(hoehe)
        beet.lage = lage?.rawValue
        beet.ziel = sauber(ziel)
        beet.zugang = sauber(zugang)
        beet.notiz = sauber(notiz)
        beet.favorit = favorit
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
    /// Kennung des Steckbriefs; leer = nach dem Namen suchen.
    var steckbrief = ""

    init(beet: UUID? = nil) { self.beet = beet }

    /// Vorausgefüllt aus der Wunschliste.
    init(_ wunsch: Pflanzenwunsch, beete: [Beet]) {
        (name, sorte, anzahl, notiz, steckbrief) = (wunsch.name, wunsch.sorte, String(wunsch.anzahl), wunsch.notiz, wunsch.steckbrief)
        beet = beete.first { $0.kennung == wunsch.beet && !$0.ruht }?.kennung
    }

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
        steckbrief = pflanze.steckbrief
    }

    /// 0 Stück gibt es nur bei einer Pflanze, die nicht mehr wächst.
    private var stueck: Int? { Int(sauber(anzahl)).flatMap { ((status == .aktiv ? 1 : 0)...99_999).contains($0) ? $0 : nil } }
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
        pflanze.steckbrief = steckbrief
    }
}

/// Zu- oder Abgang.
struct BewegungEntwurf: Equatable {
    let zugang: Bool
    var art: Bewegungsart
    var menge = "1"
    var datum = Date()
    var notiz = ""

    init(zugang: Bool) {
        self.zugang = zugang
        art = zugang ? .gekauft : .abgestorben
    }

    var arten: [Bewegungsart] { zugang ? Bewegungsart.zugaenge : Bewegungsart.abgaenge }

    /// Mit Vorzeichen; `nil`, wenn die Eingabe ungültig ist oder mehr abgeht, als da ist.
    func aenderung(bestand: Int) -> Int? {
        guard let zahl = Int(sauber(menge)), zahl > 0 else { return nil }
        let neu = bestand + (zugang ? zahl : -zahl)
        return (0...99_999).contains(neu) ? neu - bestand : nil
    }
}

struct WunschEntwurf: Equatable {
    var name = ""
    var sorte = ""
    var anzahl = "1"
    var dringlichkeit = Dringlichkeit.normal
    var steckbrief = ""
    var beet: UUID?
    var notiz = ""

    init() {}

    init(_ steckbrief: Steckbrief) { (name, self.steckbrief) = (steckbrief.name, steckbrief.id) }

    init(_ wunsch: Pflanzenwunsch) {
        (name, sorte, anzahl, dringlichkeit) = (wunsch.name, wunsch.sorte, String(wunsch.anzahl), wunsch.stufe)
        (steckbrief, beet, notiz) = (wunsch.steckbrief, wunsch.beet, wunsch.notiz)
    }

    private var stueck: Int? { Int(sauber(anzahl)).flatMap { (1...99_999).contains($0) ? $0 : nil } }
    var anzahlGueltig: Bool { stueck != nil }
    var gueltig: Bool { !sauber(name).isEmpty && anzahlGueltig }

    func uebertragen(auf wunsch: Pflanzenwunsch) {
        (wunsch.name, wunsch.sorte, wunsch.anzahl) = (sauber(name), sauber(sorte), stueck ?? 1)
        (wunsch.dringlichkeit, wunsch.steckbrief, wunsch.beet, wunsch.notiz) = (dringlichkeit.rawValue, steckbrief, beet, sauber(notiz))
    }
}

/// Steckbrief zum Bearbeiten: jedes Feld als Text, leer = unbekannt.
struct SteckbriefEntwurf: Equatable {
    private(set) var basis: Steckbrief
    var name: String
    var werte: [Steckbrieffeld: String]
    private let anfang: [Steckbrieffeld: String]

    init(_ steckbrief: Steckbrief = Steckbrief(id: UUID().uuidString)) {
        basis = steckbrief
        name = steckbrief.name
        werte = Dictionary(uniqueKeysWithValues: Steckbrieffeld.allCases.compactMap { f in Angabenleser.wert(f, in: steckbrief).map { (f, $0) } })
        anfang = werte
    }

    subscript(feld: Steckbrieffeld) -> String {
        get { werte[feld] ?? "" }
        set { werte[feld] = newValue }
    }

    func feldGueltig(_ feld: Steckbrieffeld) -> Bool { sauber(self[feld]).isEmpty || Angabenleser.pruefen(feld, self[feld]) != nil }
    var gueltig: Bool { !sauber(name).isEmpty && Steckbrieffeld.allCases.allSatisfy(feldGueltig) }

    mutating func uebernehmen(_ angaben: [Angabe]) { for a in angaben { werte[a.feld] = a.wert } }

    /// Merkt sich den Artikel, aus dem Angaben stammen.
    mutating func merken(wikipedia titel: String, stand: Int, wikidata: String) {
        (basis.wikipedia, basis.wikipediaStand, basis.wikidata) = (titel, stand, wikidata)
    }

    var steckbrief: Steckbrief {
        var s = basis
        s.name = sauber(name)
        // Unverändertes bleibt, wie es war; so geht z. B. „in der Blüte“ bei der Höhe nicht verloren.
        for feld in Steckbrieffeld.allCases where sauber(self[feld]) != anfang[feld] ?? "" {
            Angabenleser.leeren(feld, in: &s)
            Angabenleser.eintragen(feld, self[feld], in: &s)
        }
        // Ein anderer botanischer Name macht die Zuordnung zu Kew ungültig.
        if s.botanisch != basis.botanisch { (s.akzeptierterName, s.ipni) = (nil, nil) }
        return s
    }
}
