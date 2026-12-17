// Mein Garten – erfundener Garten für Oberflächen-Tests und Bildschirmfotos („-Beispielgarten“).

import CoreGraphics
import Foundation
import ImageIO
import SwiftData
import UniformTypeIdentifiers

enum Beispielgarten {
    @MainActor static func anlegen(in kontext: ModelContext) {
        let dienst = GartenDienst(kontext: kontext)
        func garten(_ name: String, _ art: GartenArt, _ groesse: String, favorit: Bool = false) -> Garten? {
            var e = GartenEntwurf()
            (e.name, e.arten, e.groesse, e.favorit, e.wetterort) = (name, [art], groesse, favorit, "Musterstadt")
            return try? dienst.sichern(e)
        }
        guard let haus = garten("Hausgarten", .hausgarten, "450", favorit: true) else { return }
        _ = garten("Balkon", .balkon, "8")
        func bereich(_ name: String, _ art: BereichsArt, _ groesse: String, in eltern: UUID? = nil) -> UUID? {
            var e = BereichEntwurf(eltern: eltern)
            (e.name, e.art, e.groesse) = (name, art, groesse)
            return try? dienst.sichern(e, garten: haus).kennung
        }
        let nutzgarten = bereich("Nutzgarten", .gemuese, "60")
        _ = bereich("Kompost", .kompost, "3", in: nutzgarten)
        _ = bereich("", .rasen, "200")
        func beet(_ name: String, _ typen: Set<BeetTyp>, _ groesse: String, _ lage: BeetLage) -> UUID? {
            var e = BeetEntwurf(garten: haus.kennung, bereich: nutzgarten)
            (e.name, e.typen, e.groesse, e.lage) = (name, typen, groesse, lage)
            return try? dienst.sichern(e).kennung
        }
        func pflanze(_ name: String, _ sorte: String, _ anzahl: Int, _ beet: UUID?, frost: Bool = false,
                     status: PflanzenStatus = .aktiv) {
            var e = PflanzeEntwurf(beet: beet)
            (e.name, e.sorte, e.anzahl, e.frostempfindlich, e.status) = (name, sorte, String(anzahl), frost, status)
            _ = try? dienst.sichern(e)
        }
        let hochbeet = beet("Hochbeet Süd", [.hochbeet, .gemuese], "2,5", .sonne)
        let kraeuter = beet("Kräuterbeet", [.kraeuter], "4", .halbschatten)
        func arbeit(_ art: ArbeitsArt, _ titel: String, _ ziel: UUID?, inTagen tage: Int, _ rhythmus: ArbeitEntwurf.Rhythmus) {
            var e = ArbeitEntwurf(zuordnung: ziel.map(Zuordnung.beet) ?? .garten(haus.kennung))
            (e.art, e.titel, e.rhythmus) = (art, titel, rhythmus)
            e.faelligAm = Date().addingTimeInterval(Double(tage) * 86_400)
            _ = try? dienst.sichern(e)
        }
        arbeit(.jaeten, "", kraeuter, inTagen: -2, .wochen)
        arbeit(.giessen, "Hochbeet gießen", hochbeet, inTagen: 0, .tage)
        arbeit(.schneiden, "Hecke schneiden", nil, inTagen: 5, .jaehrlich)
        pflanze("Tomate", "Roma", 3, hochbeet, frost: true)
        pflanze("Salat", "", 6, hochbeet, status: .abgeerntet)
        pflanze("Schnittlauch", "", 1, kraeuter)
        pflanze("Apfelbaum", "Boskoop", 1, nil)

        // MG5: Bestandsverlauf, Fotos, Wünsche, eigener Steckbrief
        if let tomate = try? dienst.pflanzen().first(where: { $0.name == "Tomate" }) {
            var zugang = BewegungEntwurf(zugang: true)
            (zugang.art, zugang.menge, zugang.datum) = (.gezogen, "2", Date().addingTimeInterval(-12 * 86_400))
            try? dienst.buchen(zugang, bei: tomate)
            var abgang = BewegungEntwurf(zugang: false)
            (abgang.art, abgang.notiz) = (.abgestorben, "Schnecken")
            try? dienst.buchen(abgang, bei: tomate)
            let bilder = [0.32, 0.22].compactMap(bild).map { Fotowerkzeug.Foto(daten: $0, aufgenommenAm: nil) }
            try? dienst.fotosHinzufuegen(bilder, zu: tomate)
        }
        func wunsch(_ name: String, _ anzahl: Int, _ stufe: Dringlichkeit, _ notiz: String = "") {
            var e = WunschEntwurf()
            (e.name, e.anzahl, e.dringlichkeit, e.notiz) = (name, String(anzahl), stufe, notiz)
            _ = try? dienst.sichern(e)
        }
        wunsch("Himbeere", 3, .hoch, "für den Zaun")
        wunsch("Fliederbusch", 1, .irgendwann)
        var eigen = Steckbrief(id: "beispiel-musterblume", name: "Musterblume", botanisch: "Exemplum hortense")
        (eigen.gruppe, eigen.hoeheVon, eigen.hoeheBis, eigen.abstand, eigen.quelle) = (.stauden, 40, 60, "30 cm", "Beispielgärtnerei")
        eigen.bluete = Monatsspanne(von: 6, bis: 9)
        try? dienst.sichern([eigen])
        ernteUndBestand(dienst)
        anbau(dienst, beet: hochbeet)
        pflegeUndBoden(dienst, garten: haus, hochbeet: hochbeet, kraeuter: kraeuter)
        plaene(dienst, garten: haus, hochbeet: hochbeet, kraeuter: kraeuter)
    }

    /// MG11: Staudenbeete, Blühbeobachtungen aus zwei Jahren und eine Kombination („-Beispielstauden“, zusätzlich zum Beispielgarten)
    @MainActor static func stauden(in kontext: ModelContext) {
        let dienst = GartenDienst(kontext: kontext)
        guard let haus = try? dienst.gaerten().first(where: { $0.name == "Hausgarten" }) else { return }
        func beet(_ name: String, _ groesse: String, _ lage: BeetLage) -> UUID? {
            var e = BeetEntwurf(garten: haus.kennung)
            (e.name, e.typen, e.groesse, e.lage) = (name, [.stauden], groesse, lage)
            return try? dienst.sichern(e).kennung
        }
        func pflanze(_ name: String, _ anzahl: Int, _ beet: UUID?) -> Pflanze? {
            var e = PflanzeEntwurf(beet: beet)
            (e.name, e.anzahl) = (name, String(anzahl))
            return try? dienst.sichern(e)
        }
        let jahr = Calendar.current.component(.year, from: Date())
        func bluete(_ p: Pflanze?, _ von: (Int, Int, Int), _ bis: (Int, Int, Int), _ notiz: String = "") {
            func tag(_ d: (Int, Int, Int)) -> Date { Calendar.current.date(from: DateComponents(year: jahr + d.0, month: d.1, day: d.2, hour: 12)) ?? Date() }
            var e = BluehEntwurf()
            (e.beginn, e.verblueht, e.ende, e.notiz) = (tag(von), true, tag(bis), notiz)
            if let p { _ = try? dienst.sichern(e, bei: p) }
        }
        let schatten = beet("Schattenbeet", "6", .halbschatten), nord = beet("Nordecke", "2", .schatten)
        let glocke = pflanze("Pfirsichblättrige Glockenblume", 4, schatten), christrose = pflanze("Christrose", 2, schatten)
        for (name, anzahl) in [("Buschwindröschen", 10), ("Blut-Storchschnabel", 5), ("Echter Wurmfarn", 2), ("Blaublatt-Funkie", 3)] { _ = pflanze(name, anzahl, schatten) }
        _ = pflanze("Scharfer Mauerpfeffer", 6, nord)
        bluete(glocke, (-2, 6, 12), (-2, 8, 1))
        bluete(glocke, (-1, 6, 3), (-1, 8, 10), "nach dem Rückschnitt noch einmal")
        bluete(christrose, (-2, 12, 20), (-1, 2, 28))
        var w = Mischungswerte()
        (w.name, w.idee, w.flaeche, w.licht, w.wasser, w.beet) = ("Unter dem Apfelbaum", "waldstauden", 6, .halbschattig, .maessig, schatten)
        func teil(_ name: String, _ rolle: Gestaltungsrolle, _ anteil: Double?, _ dichte: Double?, stueck: Int? = nil) {
            let s = Bibliothek.mitgeliefert.first { $0.name == name }
            w.teile.append(Mischungsteil(name: name, steckbrief: s?.id ?? "", rolle: rolle, anteil: anteil, dichte: dichte, stueck: stueck))
        }
        teil("Große Sterndolde", .leit, 30, 5)
        teil("Pfirsichblättrige Glockenblume", .begleit, 30, 7)
        teil("Kriechender Günsel", .boden, 30, 11)
        teil("Echter Wurmfarn", .struktur, nil, nil, stueck: 3)
        teil("Buschwindröschen", .saison, 10, nil)
        _ = try? dienst.sichern(w)
    }

    /// MG12: zwei Gesundheitsfälle und ein paar Tagebucheinträge, alles erfunden.
    @MainActor static func gesundheitUndTagebuch(in kontext: ModelContext) {
        let dienst = GartenDienst(kontext: kontext)
        let k = Calendar.current
        func vor(_ tage: Int) -> Date { k.date(byAdding: .day, value: -tage, to: k.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now) ?? .now }
        let tomate = try? dienst.pflanzen().first { $0.name == "Tomate" }
        let hochbeet = try? dienst.beete().first { $0.name == "Hochbeet Süd" }
        var f = Fallwerte(titel: "Gelbe Blätter an der Tomate", pflanze: tomate?.kennung, beet: hochbeet?.kennung, begonnenAm: vor(10))
        f.beobachtungen = [Beobachtung(datum: vor(10), symptome: [.gelbeBlaetter], ausbreitung: .einzeln, notiz: "nur unten"),
                           Beobachtung(datum: vor(3), symptome: [.gelbeBlaetter, .flecken], ausbreitung: .teil)]
        f.verdachte = [Verdacht(name: "Kraut- und Braunfäule", art: .krankheit, stand: .vermutet, quelle: "Gartenbuch", datum: vor(3)),
                       Verdacht(name: "Zu wenig Wasser", art: .stress, stand: .verworfen, datum: vor(9))]
        f.massnahmen = [Massnahme(art: .hygiene, text: "Untere Blätter abgeschnitten", erledigtAm: vor(3), wirkung: .unklar, angelegtAm: vor(3)),
                        Massnahme(art: .vorbeugen, text: "Nur noch von unten gießen", angelegtAm: vor(3))]
        _ = try? dienst.sichern(f)
        var s = Fallwerte(titel: "Schnecken im Hochbeet", beet: hochbeet?.kennung, begonnenAm: vor(70), abgeschlossenAm: vor(40), ausgang: .eingedaemmt)
        s.beobachtungen = [Beobachtung(datum: vor(70), symptome: [.frass, .tiere], ausbreitung: .mehrere), Beobachtung(datum: vor(45), symptome: [.frass], ausbreitung: .einzeln)]
        s.verdachte = [Verdacht(name: "Nacktschnecken", art: .schaedling, stand: .bestaetigt, quelle: "selbst gesehen", datum: vor(70))]
        s.massnahmen = [Massnahme(art: .mechanisch, text: "Abends abgesammelt", erledigtAm: vor(68), wirkung: .geholfen, angelegtAm: vor(70))]
        _ = try? dienst.sichern(s)

        func eintrag(_ tage: Int, _ titel: String, _ text: String, _ woerter: [String], _ bezug: Tagebuchbezug = .keiner) -> Tagebucheintrag? {
            try? dienst.sichern(Eintragswerte(datum: vor(tage), titel: titel, text: text, schlagwoerter: woerter, bezug: bezug), jetzt: vor(tage))
        }
        _ = eintrag(2, "Erster Frost", "Heute Morgen war der Rasen **weiß**. Die Kübel stehen jetzt in der Garage.", ["Frost", "Winter"])
        if let e = eintrag(6, "Tomaten", "Die letzten grünen Tomaten liegen zum Nachreifen im Keller.", ["Tomaten"], tomate.map { .pflanze($0.kennung) } ?? .keiner) {
            var w = e.werte
            w.text += " Zwei sind schon rot."
            _ = try? dienst.sichern(w, in: e, jetzt: vor(4))
        }
        let jahrAlt = k.date(byAdding: .year, value: -1, to: vor(0)) ?? vor(365)
        _ = try? dienst.sichern(Eintragswerte(datum: jahrAlt, titel: "Beete abgedeckt", text: "Laub auf alle Beete verteilt.", schlagwoerter: ["Winter"]), jetzt: jahrAlt)
        if let alt = eintrag(20, "Alter Entwurf", "Doppelt angelegt.", []) { try? dienst.inDenPapierkorb(alt, jetzt: vor(3)) }
    }

    /// MG10: Gartenplan 25 × 18 m und ein Pflanzplan
    @MainActor private static func plaene(_ dienst: GartenDienst, garten: Garten, hochbeet: UUID?, kraeuter: UUID?) {
        var plan = PlanEntwurf()
        (plan.breite, plan.tiefe, plan.nord) = ("25", "18", "20")
        try? dienst.sichern(plan, in: garten)
        func objekt(_ art: String, _ x: Double, _ y: Double, _ b: Double, _ t: Double, _ name: String = "", beet: UUID? = nil) -> Planwerte {
            var w = Planwerte(Objektart.mit(art), bei: Planpunkt(x, y))
            (w.umriss.breite, w.umriss.tiefe, w.name, w.beet, w.herkunft) = (b, t, name, beet, .gemessen)
            return w
        }
        func linie(_ art: String, _ breite: Double, _ punkte: [Planpunkt]) -> Planwerte {
            var w = Planwerte(Objektart.mit(art), bei: Planpunkt(0, 0))
            w.umriss = .gezeichnet(punkte, als: .linie, dicke: breite)
            return w
        }
        var wiese = Planwerte(Objektart.mit("wiese"), bei: Planpunkt(0, 0))
        wiese.umriss = .gezeichnet([Planpunkt(17, 1), Planpunkt(24, 1), Planpunkt(24, 8), Planpunkt(20, 8)], als: .polygon)
        let objekte = [
            objekt("haus", 6, 5, 10, 8), objekt("terrasse", 6, 10.5, 5, 3), objekt("rasen", 13.5, 13, 9, 8), wiese,
            objekt("obstbaum", 13.5, 13, 4, 4, "Apfelbaum"), objekt("teich", 21.5, 5, 2.5, 2), objekt("gartenhaus", 22.5, 15.5, 3, 3),
            objekt("hochbeet", 4, 15.5, 1.25, 2, beet: hochbeet), objekt("kraeuterbeet", 6.5, 15.5, 1, 1.5, beet: kraeuter),
            linie("kurvenweg", 1, [Planpunkt(8.5, 10.5), Planpunkt(8.5, 16), Planpunkt(9, 17.5)]), linie("hecke", 0.75, [Planpunkt(0.5, 17), Planpunkt(0.5, 10)]),
            linie("wasserleitung", 0.05, [Planpunkt(2, 9), Planpunkt(2, 14), Planpunkt(3.25, 14.5)]), objekt("wasserhahn", 2, 9.25, 0.25, 0.25)
        ]
        try? dienst.anwenden(Aenderung(vorher: [], nachher: objekte), in: garten)
        guard let beet = (garten.beete ?? []).first(where: { $0.kennung == hochbeet }), let umriss = beet.planobjekt?.werte.umriss else { return }
        let jahr = Calendar.current.component(.year, from: Date())
        func pflanzen(_ name: String, _ abstand: String, _ anzahl: String) {
            var e = PflanzgruppeEntwurf()
            (e.name, e.abstand, e.anzahl) = (name, abstand, anzahl)
            let w = e.werte(jahr: jahr, plaetze: e.plaetze(in: umriss, neben: beet.pflanzwerte))
            try? dienst.anwenden(Aenderung(vorher: [], nachher: [w]), in: beet)
        }
        pflanzen("Tomate", "50", "4")
        pflanzen("Salat", "25", "8")
        pflanzen("Möhre", "10", "20")
    }

    /// MG9: Vorlagen, Arbeitszeiten, Wasser, Bodenwerte und Kompost
    @MainActor private static func pflegeUndBoden(_ dienst: GartenDienst, garten: Garten, hochbeet: UUID?, kraeuter: UUID?) {
        func vor(_ tage: Int) -> Date { Date().addingTimeInterval(Double(-tage) * 86_400) }
        var teich = VorlagenEntwurf()
        (teich.name, teich.art, teich.schritte, teich.minuten) = ("Teich reinigen", .aufraeumen, "Laub abfischen\nPumpe reinigen", "40")
        _ = try? dienst.sichern(teich)
        if let mulchen = Arbeitsvorlage.mitgeliefert.first(where: { $0.name == "Mulchen" }), let hochbeet {
            var e = ArbeitEntwurf(mulchen, zuordnung: .beet(hochbeet))
            e.faelligAm = vor(-3)
            if let arbeit = try? dienst.sichern(e) {
                var a = AusfuehrungEntwurf(arbeit)
                (a.datum, a.teilweise, a.minuten, a.personen, a.notiz) = (vor(1), true, "35", 2, "Rechte Hälfte fehlt noch")
                _ = try? dienst.erledigen(arbeit, a)
            }
        }
        func wasser(_ art: Wasserart, _ ort: UUID?, _ menge: String, vorTagen tage: Int, _ quelle: Wasserquelle? = nil) {
            var e = WasserEntwurf(art, ort: ort)
            (e.menge, e.datum, e.quelle) = (menge, vor(tage), quelle)
            _ = try? dienst.sichern(e)
        }
        wasser(.gegossen, hochbeet, "25", vorTagen: 1, .regenwasser)
        wasser(.gegossen, hochbeet, "20", vorTagen: 4, .leitung)
        wasser(.gegossen, kraeuter, "12", vorTagen: 2)
        wasser(.regen, garten.kennung, "6,5", vorTagen: 3)
        guard let beet = try? dienst.beete().first(where: { $0.kennung == hochbeet }) else { return }
        var boden = BodenEntwurf(beet)
        (boden.bodenart, boden.humus, boden.wasserabzug) = (.sandigerLehm, .mittel, .normal)
        try? dienst.sichern(boden, bei: beet)
        func messung(_ groesse: Messgroesse, _ wert: String, vorTagen tage: Int, _ verfahren: String) {
            var m = MessungEntwurf()
            m.groesse = groesse
            (m.wert, m.datum, m.verfahren, m.tiefe) = (wert, vor(tage), verfahren, "20")
            _ = try? dienst.eintragen(m, bei: beet)
        }
        messung(.ph, "6,2", vorTagen: 400, "Teststreifen")
        messung(.ph, "6,5", vorTagen: 30, "Labor")
        messung(.kalium, "18", vorTagen: 30, "Labor")
        var gabe = GabeEntwurf()
        (gabe.art, gabe.name, gabe.menge, gabe.datum) = (.duenger, "Hornspäne", "0,2", vor(40))
        _ = try? dienst.eintragen(gabe, bei: beet)
        var k = KompostEntwurf()
        (k.name, k.ort, k.begonnenAm, k.phase) = ("Linker Behälter", "hinter dem Schuppen", vor(90), .rotte)
        if let kompost = try? dienst.sichern(k) {
            for (art, wert, tage) in [(Kompostart.gruen, "60", 90), (.braun, "40", 88), (.temperatur, "48", 70), (.umgesetzt, "", 30)] {
                var e = KompostereignisEntwurf()
                (e.art, e.wert, e.datum) = (art, wert, vor(tage))
                _ = try? dienst.eintragen(e, bei: kompost)
            }
        }
    }

    /// MG8: Anbauplan über mehrere Jahre und zwei Anzuchten
    @MainActor private static func anbau(_ dienst: GartenDienst, beet: UUID?) {
        let jahr = Calendar.current.component(.year, from: Date())
        func tag(_ jahre: Int, _ monat: Int, _ tag: Int) -> Date {
            Calendar.current.date(from: DateComponents(year: jahr + jahre, month: monat, day: tag, hour: 12)) ?? Date()
        }
        func plan(_ name: String, _ von: Date, _ bis: Date?, _ stand: Anbaustand, _ anzahl: String = "") {
            var e = AnbauEntwurf(beet: beet, beginn: von)
            (e.name, e.mitEnde, e.ende, e.stand, e.anzahl) = (name, bis != nil, bis ?? von, stand, anzahl)
            _ = try? dienst.sichern(e)
        }
        plan("Möhre", tag(-2, 4, 5), tag(-2, 9, 20), .beendet)
        plan("Buschbohne", tag(-1, 5, 20), tag(-1, 8, 30), .beendet)
        plan("Mangold", tag(0, 4, 2), tag(0, 10, 15), .beendet, "8")
        plan("Kartoffel", tag(1, 4, 10), tag(1, 7, 20), .geplant, "12")
        plan("Sellerie", tag(1, 5, 20), nil, .geplant, "6")
        plan("Gurke", tag(1, 5, 25), nil, .geplant, "2")
        func anzucht(_ name: String, _ sorte: String, _ samen: String, vorTagen tage: Int) -> Anzucht? {
            var e = AnzuchtEntwurf()
            (e.name, e.sorte, e.gesaet, e.ort, e.gesaetAm) = (name, sorte, samen, "Fensterbank", Date().addingTimeInterval(Double(-tage) * 86_400))
            return try? dienst.sichern(e)
        }
        _ = anzucht("Paprika", "", "12", vorTagen: 4)
        if let tomate = anzucht("Tomate", "Roma", "20", vorTagen: 30) {
            var s = AnzuchtstandEntwurf(tomate)
            (s.gekeimt, s.verloren, s.pikiert) = ("17", "2", true)
            try? dienst.eintragen(s, bei: tomate)
        }
    }

    /// MG7: Ernten aus zwei Jahren und ein kleiner Gartenbestand
    @MainActor private static func ernteUndBestand(_ dienst: GartenDienst) {
        let tomate = try? dienst.pflanzen().first { $0.name == "Tomate" }
        func ernte(_ menge: String, vorTagen tage: Int, _ anpassen: (inout ErnteEntwurf) -> Void = { _ in }) -> Ernte? {
            var e = tomate.map { ErnteEntwurf($0) } ?? ErnteEntwurf()
            (e.menge, e.datum) = (menge, Date().addingTimeInterval(Double(-tage) * 86_400))
            anpassen(&e)
            return try? dienst.sichern(e)
        }
        _ = ernte("1,8", vorTagen: 366)
        _ = ernte("2,4", vorTagen: 2) { ($0.qualitaet, $0.verlust, $0.verlustgrund) = (.sehrGut, "0,3", "Fäule") }
        _ = ernte("6", vorTagen: 5) { ($0.pflanze, $0.name, $0.sorte, $0.beet, $0.einheit) = (nil, "Zucchini", "", nil, .stueck) }
        if let letzte = ernte("750", vorTagen: 0, { $0.einheit = .gramm }) {
            var v = VerwendungEntwurf()
            (v.menge, v.notiz) = ("250", "Salat")
            try? dienst.verwenden(v, von: letzte)
        }
        func artikel(_ name: String, _ gruppe: Lagergruppe, _ menge: String, _ ort: String, _ anpassen: (inout LagerEntwurf) -> Void = { _ in }) -> Lagerartikel? {
            var e = LagerEntwurf()
            (e.name, e.gruppe, e.einheit, e.menge, e.lagerort) = (name, gruppe, gruppe.einheit, menge, ort)
            anpassen(&e)
            return try? dienst.sichern(e)
        }
        if let saat = artikel("Radieschen", .saatgut, "3", "Keller", {
            ($0.charge, $0.begrenztHaltbar, $0.haltbarBis) = ("Jahrgang 2025", true, Date().addingTimeInterval(20 * 86_400))
        }) {
            var t = KeimtestEntwurf()
            (t.geprueft, t.gekeimt) = ("20", "17")
            try? dienst.eintragen(t, bei: saat)
        }
        if let duenger = artikel("Hornspäne", .duenger, "5", "Schuppen", { $0.mindestbestand = "2" }) {
            var v = BuchungEntwurf(.verbrauch)
            (v.menge, v.notiz) = ("3,5", "Hochbeet")
            try? dienst.buchen(v, bei: duenger)
        }
        _ = artikel("Pflanzerde", .erde, "4", "Schuppen")
        _ = artikel("Schneckenkorn", .pflanzenschutz, "500", "Schuppen") { $0.einheit = .gramm }
        if let schere = artikel("Heckenschere", .werkzeug, "1", "Schuppen") {
            var a = AusleiheEntwurf()
            a.an = "Nachbarin"
            try? dienst.verleihen(a, artikel: schere)
        }
    }

    /// Gemaltes Blatt statt eines echten Fotos.
    static func bild(_ farbton: Double) -> Data? {
        let kante = 600
        guard let c = CGContext(data: nil, width: kante, height: kante, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        c.setFillColor(red: 0.85, green: 0.92, blue: farbton + 0.4, alpha: 1)
        c.fill(CGRect(x: 0, y: 0, width: kante, height: kante))
        c.setFillColor(red: farbton, green: 0.55, blue: 0.25, alpha: 1)
        c.move(to: CGPoint(x: 300, y: 60))
        c.addQuadCurve(to: CGPoint(x: 300, y: 540), control: CGPoint(x: 20, y: 320))
        c.addQuadCurve(to: CGPoint(x: 300, y: 60), control: CGPoint(x: 580, y: 320))
        c.fillPath()
        let daten = NSMutableData()
        guard let bild = c.makeImage(),
              let ziel = CGImageDestinationCreateWithData(daten, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(ziel, bild, nil)
        return CGImageDestinationFinalize(ziel) ? daten as Data : nil
    }
}
