// Mein Garten – Angaben zu einer Pflanze in einem Text finden, Etappe MG5 (D117).
// Für Wikipedia-Artikel, eingefügte Beschreibungen einer Gärtnerei und Markdown-Dateien. Alles ist nur ein Vorschlag:
// Übernommen wird, was der Nutzer bestätigt.

import Foundation
import LifeConnect

enum Steckbrieffeld: String, CaseIterable, Identifiable, Sendable {
    case botanisch, weitereNamen, familie, gruppe, lebensdauer, hoehe, bluete, licht, wasser, abstand, vorkultur, aussaat, pflanzung, ernte, boden, schnitt,
         winterhaerte, bluetenfarben, laub, winterbild, dichte, geselligkeit, lebensbereich, anbaupause, guteNachbarn, schlechteNachbarn, notiz, quelle, quelleLink

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .botanisch: "Botanischer Name"
        case .weitereNamen: "Weitere Namen"
        case .familie: "Familie"
        case .gruppe: "Gruppe"
        case .lebensdauer: "Lebensdauer"
        case .hoehe: "Höhe"
        case .bluete: "Blütezeit"
        case .licht: "Licht"
        case .wasser: "Wasser"
        case .abstand: "Pflanzabstand"
        case .vorkultur: "Vorziehen"
        case .aussaat: "Aussaat"
        case .pflanzung: "Auspflanzen"
        case .anbaupause: "Anbaupause"
        case .guteNachbarn: "Gute Nachbarn"
        case .schlechteNachbarn: "Schlechte Nachbarn"
        case .ernte: "Ernte"
        case .boden: "Boden"
        case .schnitt: "Schnitt"
        case .winterhaerte: "Winterhärte"
        case .bluetenfarben: "Blütenfarbe"
        case .laub: "Laub"
        case .winterbild: "Im Winter"
        case .dichte: "Stück je m²"
        case .geselligkeit: "Geselligkeit"
        case .lebensbereich: "Lebensbereich"
        case .notiz: "Notiz"
        case .quelle: "Quelle"
        case .quelleLink: "Link"
        }
    }

    /// Beschriftungen, an denen das Feld zu erkennen ist (klein geschrieben).
    var beschriftungen: [String] {
        switch self {
        case .botanisch: ["botanischer name", "botanisch", "lateinischer name", "wissenschaftlicher name"]
        case .weitereNamen: ["weitere namen", "synonyme", "auch bekannt als"]
        case .familie: ["familie", "pflanzenfamilie"]
        case .gruppe: ["gruppe", "pflanzengruppe"]
        case .lebensdauer: ["lebensdauer", "lebenszyklus", "lebensform"]
        case .hoehe: ["wuchshöhe", "höhe", "endhöhe", "pflanzenhöhe", "wuchshöhe ca."]
        case .bluete: ["blütezeit", "blühzeit", "blüte", "blütemonate", "blühmonate"]
        case .licht: ["licht", "standort", "lichtbedarf", "lage", "lichtverhältnisse"]
        case .wasser: ["wasser", "wasserbedarf", "feuchtigkeit", "bodenfeuchte"]
        case .abstand: ["pflanzabstand", "abstand", "standweite", "pflanzenabstand"]
        case .aussaat: ["aussaat", "aussaatzeit", "direktsaat", "aussaat im freiland", "saatzeit"]
        case .vorkultur: ["vorziehen", "vorkultur", "voranzucht", "anzucht", "aussaat im haus", "aussaat unter glas", "vorzucht"]
        case .pflanzung: ["auspflanzen", "auspflanzung", "pflanzung", "pflanzzeit", "pflanzen", "pflanztermin"]
        case .anbaupause: ["anbaupause", "fruchtfolge"]
        case .guteNachbarn: ["gute nachbarn", "gute partner", "gute mischkulturpartner", "verträgt sich mit"]
        case .schlechteNachbarn: ["schlechte nachbarn", "ungünstige nachbarn", "schlechte partner", "schlechte mischkulturpartner", "verträgt sich nicht mit"]
        case .ernte: ["ernte", "erntezeit", "erntemonate"]
        case .boden: ["boden", "bodenart", "bodenansprüche"]
        case .schnitt: ["schnitt", "rückschnitt"]
        case .winterhaerte: ["winterhärte", "winterhart", "frosthärte", "winterhärtezone"]
        case .bluetenfarben: ["blütenfarbe", "blütenfarben", "farbe der blüte", "blütenfarbe(n)"]
        case .laub: ["laub", "belaubung", "laubverhalten"]
        case .winterbild: ["im winter", "winterbild", "winterstruktur", "winteraspekt"]
        case .dichte: ["stück je m²", "stück pro m²", "stück/m²", "pflanzdichte", "pflanzen pro m²", "pflanzen je m²", "pflanzenbedarf"]
        case .geselligkeit: ["geselligkeit", "geselligkeitsstufe"]
        case .lebensbereich: ["lebensbereich", "lebensbereiche"]
        case .notiz: ["notiz", "bemerkung", "hinweis"]
        case .quelle: ["quelle"]
        case .quelleLink: ["link", "adresse", "url"]
        }
    }
}

/// Eine erkannte Angabe mit der Textstelle, aus der sie stammt.
struct Angabe: Equatable, Identifiable, Sendable {
    var feld: Steckbrieffeld
    /// Wert in der Schreibweise, die auch Markdown-Dateien benutzen.
    var wert: String
    var beleg: String

    var id: String { feld.rawValue }
}

enum Angabenleser {
    // MARK: Werte

    /// Monate im Text: der erste zusammenhängende Zeitraum („Juni bis August“, „Juni, Juli“), sonst der erste einzelne Monat.
    static func monate(_ text: String) -> Monatsspanne? {
        let muster = /(?i)\b(jan(?:uar|\.)?|jänner|feb(?:ruar|\.)?|mär(?:z|\.)?|mrz\.?|apr(?:il|\.)?|mai|jun(?:i|\.)?|jul(?:i|\.)?|aug(?:ust|\.)?|sep(?:tember|t?\.?)?|okt(?:ober|\.)?|nov(?:ember|\.)?|dez(?:ember|\.)?)(?![\p{L}])/
        let kuerzel = ["jan": 1, "jän": 1, "feb": 2, "mär": 3, "mrz": 3, "apr": 4, "mai": 5, "jun": 6, "jul": 7, "aug": 8, "sep": 9, "okt": 10, "nov": 11, "dez": 12]
        var ketten: [[Int]] = [], ende: String.Index?
        for fund in text.matches(of: muster) {
            guard let monat = kuerzel[String(fund.1.lowercased().prefix(3))] else { continue }
            let dazwischen = ende.map { String(text[$0..<fund.range.lowerBound]) }
            let verbunden = dazwischen?.wholeMatch(of: #/(?i)\s*(?:bis|[\-–—/,+&]|und|oder)\s*(?:bis\s+)?(?:zum\s+|in\s+den\s+)?(?:(?:anfang|mitte|ende)\s+)?/#) != nil
            if verbunden { ketten[ketten.count - 1].append(monat) } else { ketten.append([monat]) }
            ende = fund.range.upperBound
        }
        return (ketten.first { $0.count > 1 } ?? ketten.first).map { Monatsspanne(von: $0[0], bis: $0[$0.count - 1]) }
    }

    private static let zahlwoerter = ["einem": "1", "einen": "1", "zwei": "2", "drei": "3", "vier": "4", "fünf": "5", "sechs": "6",
                                      "sieben": "7", "acht": "8", "neun": "9", "zehn": "10"]

    /// Längen wie „30 bis 120 cm“, „0,5–2 m“, „bis zu 80 Zentimeter“, „ca. 40 cm“ in cm.
    static func laenge(_ text: String) -> Laenge? {
        // „zwei bis drei Meter“
        let text = text.replacing(#/(?i)\b(einem|einen|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn)\b/#) { zahlwoerter[String($0.1).lowercased()] ?? String($0.0) }
        func cm(_ zahl: Substring, _ einheit: Substring) -> Int? {
            guard let wert = Double(zahl.replacing(",", with: ".")) else { return nil }
            let ergebnis = einheit.lowercased().hasPrefix("m") ? wert * 100 : wert
            return (1...10_000).contains(ergebnis) ? Int(ergebnis.rounded()) : nil
        }
        // „30 bis 90 cm“, „0,5 m bis 2 m“, „zwischen 30 und 90 cm“ und „30 bis 140, selten bis zu 200 cm“ (dann zählt der erste Bereich).
        let bereich = #/(?i)(\d+(?:[.,]\d+)?)\s*(cm|zentimetern?|m|metern?)?\s*(?:(?:bis|und)(?:\s+(?:zu|über))?|[\-–—])\s*(\d+(?:[.,]\d+)?)(?:\s*[,(][^\d.;]{0,40}\d+(?:[.,]\d+)?(?:\s*bis(?:\s+zu)?\s*\d+(?:[.,]\d+)?)?\s*\)?)?\s*(cm|zentimetern?|m|metern?)(?![\p{L}²³])/#
        let einzeln = #/(?i)(bis(?:\s+(?:zu|über|etwa|ca\.))*|maximal|max\.?|höchstens)?\s*(\d+(?:[.,]\d+)?)\s*(cm|zentimetern?|m|metern?)(?![\p{L}²³])/#
        if let fund = text.firstMatch(of: bereich), let von = cm(fund.1, fund.2 ?? fund.4), let bis = cm(fund.3, fund.4), von <= bis {
            return Laenge(von: von, bis: bis)
        }
        if let fund = text.firstMatch(of: einzeln), let bis = cm(fund.2, fund.3) {
            return Laenge(von: fund.1 == nil ? bis : nil, bis: bis)
        }
        return nil
    }

    /// „4 Jahre“, „mindestens vier Jahre“, „3–4 Jahre“ (dann zählt die kleinere Zahl).
    static func jahre(_ text: String) -> Int? {
        let text = text.replacing(#/(?i)\b(einem|einen|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn)\b/#) { zahlwoerter[String($0.1).lowercased()] ?? String($0.0) }
        guard let fund = text.firstMatch(of: #/(?i)(\d{1,2})(?:\s*(?:bis|[\-–—])\s*\d{1,2})?\s*(?:jahren?\b|$)/#), let zahl = Int(fund.1) else { return nil }
        return (1...20).contains(zahl) ? zahl : nil
    }

    /// „6“, „6 Stück je m²“; bei „6 bis 8“ zählt die kleinere Zahl.
    static func dichte(_ text: String) -> Double? {
        guard let fund = text.firstMatch(of: /\d+(?:[.,]\d+)?/), let zahl = Double(fund.0.replacing(",", with: ".")) else { return nil }
        return (0.1...100).contains(zahl) ? zahl : nil
    }

    /// Stufen I bis V, auch „2“ oder „I–II“; andere Schreibweisen versteht die App nicht.
    static func geselligkeit(_ text: String) -> String? {
        let roemisch = ["1": "I", "2": "II", "3": "III", "4": "IV", "5": "V"]
        let teile = text.uppercased().split { " -–—/,".contains($0) }.map(String.init).filter { $0 != "BIS" }.map { roemisch[$0] ?? $0 }
        return (1...2).contains(teile.count) && teile.allSatisfy(roemisch.values.contains) ? teile.joined(separator: "–") : nil
    }

    /// „Möhren, Salat und Dill“
    static func namen(_ text: String, und: Bool = true) -> [String] {
        (und ? text.replacing(" und ", with: ",") : text).split(whereSeparator: { ",;".contains($0) })
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " .")) }.filter { !$0.isEmpty }
    }

    static func licht(_ text: String) -> Lichtbedarf? {
        let t = text.lowercased()
        // Bei mehreren Angaben zählt die erste: „sonnig bis halbschattig“.
        let halb = t.firstRange(of: "halbschatt")?.lowerBound, sonne = t.firstRange(of: "sonn")?.lowerBound
        let schatten = t.ranges(of: "schatt").first { r in !t[..<r.lowerBound].hasSuffix("halb") }?.lowerBound
        return [(halb, Lichtbedarf.halbschattig), (sonne, .sonnig), (schatten, .schattig)].compactMap { o, l in o.map { ($0, l) } }.min { $0.0 < $1.0 }?.1
    }

    static func wasser(_ text: String) -> Wasserbedarf? {
        let t = text.lowercased()
        if ["mäßig", "mittel", "normal", "frisch"].contains(where: t.contains) { return .maessig }
        if ["trocken", "gering", "wenig", "niedrig"].contains(where: t.contains) { return .trocken }
        return ["feucht", "hoch", "viel", "nass"].contains(where: t.contains) ? .feucht : nil
    }

    /// Nennt der Text mehrere („einjährig oder ausdauernd“), bleibt es offen.
    static func lebensdauer(_ text: String) -> Lebensdauer? {
        let t = text.lowercased()
        if t.contains(#/ein-?(?:jährige?[rsn]?)?\s*(?:bis|oder|und|/)\s*zweijährig/#) { return .einBisZweijaehrig }
        var arten: Set<Lebensdauer> = []
        if t.contains(#/\beinjährig/#) { arten.insert(.einjaehrig) }
        if t.contains(#/\bzweijährig/#) { arten.insert(.zweijaehrig) }
        if t.contains(#/ausdauernd|mehrjährig|\bstauden?\b/#) { arten.insert(.ausdauernd) }
        if t.contains("halbstr") { arten.insert(.halbstrauch) }
        let strauch = t.contains(#/\b(?:zwerg|klein|groß|beeren)?str(?:auch|äucher)/#), baum = t.contains(#/\b(?:laub|nadel|obst)?b(?:aum|äume)\b/#)
        if strauch { arten.insert(baum ? .strauchOderBaum : .strauch) } else if baum { arten.insert(.baum) }
        return arten.count == 1 ? arten.first : nil
    }

    // MARK: Zuordnung zum Steckbrief

    /// Prüft den Wert und bringt ihn in die einheitliche Schreibweise; `nil`, wenn er sich nicht lesen lässt.
    static func pruefen(_ feld: Steckbrieffeld, _ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !["unbekannt", "-", "–"].contains(t.lowercased()) else { return nil }
        switch feld {
        case .hoehe: return laenge(t)?.text
        case .abstand: return laenge(t) == nil && t.firstMatch(of: /\d/) == nil ? nil : String(t.prefix(80))
        case .bluete, .vorkultur, .aussaat, .pflanzung, .ernte: return monate(t)?.text
        case .anbaupause: return jahre(t).map { $0 == 1 ? "1 Jahr" : "\($0) Jahre" }
        case .licht: return licht(t)?.bezeichnung
        case .wasser: return wasser(t)?.bezeichnung
        case .lebensdauer: return lebensdauer(t)?.bezeichnung
        case .gruppe: return Pflanzengruppe.allCases.first { $0.bezeichnung.localizedCaseInsensitiveCompare(t) == .orderedSame }?.bezeichnung
        case .bluetenfarben: return Bluetenfarbe.text(Bluetenfarbe.lesen(t))
        case .laub: return Laubart.lesen(t)?.bezeichnung
        case .dichte: return dichte(t).map(Zahleneingabe.text)
        case .geselligkeit: return geselligkeit(t)
        case .quelleLink: return URL(string: t).flatMap { ["http", "https"].contains($0.scheme?.lowercased()) && $0.host() != nil ? t : nil }
        default: return String(t.prefix(feld == .notiz ? 20_000 : 300))
        }
    }

    static func leeren(_ feld: Steckbrieffeld, in s: inout Steckbrief) {
        switch feld {
        case .botanisch: s.botanisch = ""
        case .weitereNamen: s.weitereNamen = []
        case .familie: (s.familie, s.familieDeutsch) = (nil, nil)
        case .gruppe: s.gruppe = .sonstige
        case .lebensdauer: s.lebensdauer = nil
        case .hoehe: (s.hoehe, s.hoeheInBluete) = (nil, nil)
        case .bluete: s.bluete = nil
        case .licht: s.licht = nil
        case .wasser: s.wasser = nil
        case .abstand: s.abstand = nil
        case .vorkultur: s.vorkultur = nil
        case .aussaat: s.aussaat = nil
        case .pflanzung: s.pflanzung = nil
        case .anbaupause: s.anbaupause = nil
        case .guteNachbarn: s.guteNachbarn = nil
        case .schlechteNachbarn: s.schlechteNachbarn = nil
        case .ernte: s.ernte = nil
        case .boden: s.boden = nil
        case .schnitt: s.schnitt = nil
        case .winterhaerte: s.winterhaerte = nil
        case .bluetenfarben: s.bluetenfarben = nil
        case .laub: s.laub = nil
        case .winterbild: s.winterbild = nil
        case .dichte: s.dichte = nil
        case .geselligkeit: s.geselligkeit = nil
        case .lebensbereich: s.lebensbereich = nil
        case .notiz: s.notiz = nil
        case .quelle: s.quelle = nil
        case .quelleLink: s.quelleLink = nil
        }
    }

    static func eintragen(_ feld: Steckbrieffeld, _ wert: String, in s: inout Steckbrief) {
        guard let wert = pruefen(feld, wert) else { return }
        switch feld {
        case .botanisch: s.botanisch = wert
        case .weitereNamen: s.weitereNamen = namen(wert, und: false)
        case .familie:
            // „Korbblütler (Asteraceae)“ oder nur einer der beiden Namen.
            let teile = wert.split(whereSeparator: { "()".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            s.familie = teile.first { $0.hasSuffix("aceae") }
            s.familieDeutsch = teile.first { !$0.hasSuffix("aceae") }
        case .gruppe: s.gruppe = Pflanzengruppe.allCases.first { $0.bezeichnung == wert } ?? s.gruppe
        case .lebensdauer: s.lebensdauer = Lebensdauer.allCases.first { $0.bezeichnung == wert }
        case .hoehe: (s.hoehe, s.hoeheInBluete) = (laenge(wert), nil)
        case .bluete: s.bluete = monate(wert)
        case .licht: s.licht = licht(wert)
        case .wasser: s.wasser = wasser(wert)
        case .abstand: s.abstand = wert
        case .vorkultur: s.vorkultur = monate(wert)
        case .aussaat: s.aussaat = monate(wert)
        case .pflanzung: s.pflanzung = monate(wert)
        case .anbaupause: s.anbaupause = jahre(wert)
        case .guteNachbarn: s.guteNachbarn = namen(wert)
        case .schlechteNachbarn: s.schlechteNachbarn = namen(wert)
        case .ernte: s.ernte = monate(wert)
        case .boden: s.boden = wert
        case .schnitt: s.schnitt = wert
        case .winterhaerte: s.winterhaerte = wert
        case .bluetenfarben: s.bluetenfarben = Bluetenfarbe.lesen(wert)
        case .laub: s.laub = Laubart.lesen(wert)
        case .winterbild: s.winterbild = wert
        case .dichte: s.dichte = dichte(wert)
        case .geselligkeit: s.geselligkeit = wert
        case .lebensbereich: s.lebensbereich = wert
        case .notiz: s.notiz = wert
        case .quelle: s.quelle = wert
        case .quelleLink: s.quelleLink = wert
        }
    }

    static func wert(_ feld: Steckbrieffeld, in s: Steckbrief) -> String? {
        let text: String? = switch feld {
        case .botanisch: s.botanisch
        case .weitereNamen: s.weitereNamen.joined(separator: ", ")
        case .familie: switch (s.familieDeutsch, s.familie) {
            case (let d?, let l?): "\(d) (\(l))"
            case (let d, let l): d ?? l
            }
        case .gruppe: s.gruppe.bezeichnung
        case .lebensdauer: s.lebensdauer?.bezeichnung
        case .hoehe: s.hoehe?.text
        case .bluete: s.bluete?.text
        case .licht: s.licht?.bezeichnung
        case .wasser: s.wasser?.bezeichnung
        case .abstand: s.abstand
        case .vorkultur: s.vorkultur?.text
        case .aussaat: s.aussaat?.text
        case .pflanzung: s.pflanzung?.text
        case .anbaupause: s.anbaupause.map { $0 == 1 ? "1 Jahr" : "\($0) Jahre" }
        case .guteNachbarn: s.guteNachbarn?.joined(separator: ", ")
        case .schlechteNachbarn: s.schlechteNachbarn?.joined(separator: ", ")
        case .ernte: s.ernte?.text
        case .boden: s.boden
        case .schnitt: s.schnitt
        case .winterhaerte: s.winterhaerte
        case .bluetenfarben: s.bluetenfarben.flatMap(Bluetenfarbe.text)
        case .laub: s.laub?.bezeichnung
        case .winterbild: s.winterbild
        case .dichte: s.dichte.map(Zahleneingabe.text)
        case .geselligkeit: s.geselligkeit
        case .lebensbereich: s.lebensbereich
        case .notiz: s.notiz
        case .quelle: s.quelle
        case .quelleLink: s.quelleLink
        }
        return text?.isEmpty == false ? text : nil
    }

    // MARK: Freier Text

    private static func feld(zu beschriftung: String) -> Steckbrieffeld? {
        let b = beschriftung.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " *_:.\t"))
        return Steckbrieffeld.allCases.first { $0.beschriftungen.contains(b) }
    }

    /// Beschriftung und Wert einer Zeile: „- **Höhe:** 30 cm“, „Höhe: 30 cm“ oder „| Höhe | 30 cm |“.
    static func zeile(_ zeile: String) -> (beschriftung: String, wert: String)? {
        guard let fund = zeile.firstMatch(of: #/^[\s>|*+\-]*([^:|]{2,40}?)[\s*_]*(?::|\|)[\s*_]*(.*?)[\s|]*$/#) else { return nil }
        return (String(fund.1), String(fund.2))
    }

    /// Sucht zuerst beschriftete Zeilen, dann typische Sätze. Je Feld gilt der erste Fund.
    static func lesen(_ text: String) -> [Angabe] {
        var funde: [Steckbrieffeld: Angabe] = [:]
        func merken(_ feld: Steckbrieffeld, _ roh: String, _ beleg: String) {
            guard funde[feld] == nil, let wert = pruefen(feld, roh) else { return }
            funde[feld] = Angabe(feld: feld, wert: wert, beleg: "„\(beleg.trimmingCharacters(in: .whitespaces).prefix(220))“")
        }
        let zeilen = text.replacing("\u{00A0}", with: " ").components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        for (i, z) in zeilen.enumerated() {
            if let (beschriftung, wert) = zeile(z), let feld = feld(zu: beschriftung) {
                let w = wert.isEmpty && i + 1 < zeilen.count ? zeilen[i + 1] : wert
                merken(feld, w, "\(beschriftung): \(w)")
            } else if z.count < 40, let feld = feld(zu: z), i + 1 < zeilen.count {
                merken(feld, zeilen[i + 1], "\(z): \(zeilen[i + 1])")       // kopierte Tabelle: Wert steht darunter
            }
        }
        for satz in saetze(text) {
            let s = satz.lowercased()
            if let r = s.firstRange(of: #/wuchshöhe|(?:wird|werden|erreich(?:t|en)) [^.]{0,60}(?:\bhoch\b|höhen?\b)|höhen? (?:von|bis|zwischen)|\d+ (?:bis \d+ )?(?:cm|zentimeter|meter) hohe/#), !s.contains("selten") || s[r.lowerBound...].contains(#/\d.*selten/#) {
                // „… Meter Höhe angebaut“ ist keine Wuchshöhe, deshalb nur ab dem Stichwort lesen.
                let ab = satz.index(satz.startIndex, offsetBy: s.distance(from: s.startIndex, to: r.lowerBound))
                merken(.hoehe, String(satz[ab...].prefix(90)), satz)
            }
            if let r = s.firstRange(of: /blütezeit|blühzeit|blüht\s|blühen\s/) {
                let ab = satz.index(satz.startIndex, offsetBy: s.distance(from: s.startIndex, to: r.lowerBound))
                let rest = String(satz[ab...].prefix(110))
                // Angaben für andere Erdteile taugen nicht für den eigenen Garten.
                if !["amerika", "japan", "china", "asien"].contains(where: rest.lowercased().contains) { merken(.bluete, rest, satz) }
            }
            if s.contains(#/(?:wächst|wachsen|handelt es sich|\bist|\bsind)\b.{0,90}(?:pflanzen?\b|strauch|sträucher|\bbaum|bäume|staude)/#) {
                merken(.lebensdauer, satz, satz)
            }
            if s.contains("aussaat") || s.contains("gesät") { merken(.aussaat, satz, satz) }
            if s.contains("geerntet") || s.contains("erntezeit") { merken(.ernte, satz, satz) }
            if let r = s.firstRange(of: /pflanzabstand|abstand von/) {
                let ab = satz.index(satz.startIndex, offsetBy: s.distance(from: s.startIndex, to: r.lowerBound))
                if let l = laenge(String(satz[ab...].prefix(70))) { merken(.abstand, l.text, satz) }
            }
            if s.firstRange(of: /standort|(?:sonnige|halbschattige|schattige)[nrs]? (?:platz|plätze|lage|stelle|beet)/) != nil { merken(.licht, satz, satz) }
            if s.contains("winterhart") || s.contains("frosthart") { merken(.winterhaerte, satz, satz) }
        }
        return Steckbrieffeld.allCases.compactMap { funde[$0] }
    }

    /// Aus einem Wikipedia-Artikel nur, was dort verlässlich steht; Anbautipps für den eigenen Garten gehören nicht dazu.
    static func lesen(_ artikel: Pflanzenartikel, treffer: Pflanzentreffer) -> [Angabe] {
        var angaben: [Angabe] = []
        if !treffer.botanisch.isEmpty { angaben.append(Angabe(feld: .botanisch, wert: treffer.botanisch, beleg: "laut Wikidata")) }
        if let l = artikel.familie {
            let wert = artikel.familieDeutsch.map { "\($0) (\(l))" } ?? l
            angaben.append(Angabe(feld: .familie, wert: wert, beleg: wert))
        }
        return angaben + lesen(artikel.text).filter { [.lebensdauer, .hoehe, .bluete].contains($0.feld) }
    }

    /// Trennt am Satzende, nicht nach „ca.“ oder „z. B.“.
    static func saetze(_ text: String) -> [String] {
        text.components(separatedBy: .newlines).flatMap { absatz -> [String] in
            var ergebnis: [String] = [], satz = ""
            for wort in absatz.split(separator: " ") {
                satz += (satz.isEmpty ? "" : " ") + wort
                let ende = wort.last.map { ".!?;".contains($0) } ?? false
                if ende && wort.count > 4 && wort.firstMatch(of: /^\d+\.$/) == nil {
                    ergebnis.append(satz)
                    satz = ""
                }
            }
            return satz.isEmpty ? ergebnis : ergebnis + [satz]
        }
    }

    // MARK: Markdown

    struct Importpflanze: Equatable, Identifiable, Sendable {
        let id = UUID()
        var steckbrief: Steckbrief
        /// Zeilen mit einer Beschriftung, deren Wert oder Name die App nicht versteht.
        var nichtErkannt: [String]
        /// Aus frei formulierten Sätzen gelesen; da irrt sich die App öfter.
        var ausFliesstext = false

        static func == (a: Self, b: Self) -> Bool { a.steckbrief == b.steckbrief && a.nichtErkannt == b.nichtErkannt && a.ausFliesstext == b.ausFliesstext }
    }

    /// Überschriften, die einen Abschnitt meinen und keine Pflanze.
    private static let abschnitte: Set<String> = ["steckbrief", "pflege", "anbau", "allgemein", "allgemeines", "übersicht", "überblick", "eigenschaften", "merkmale",
                                                  "beschreibung", "mischkultur", "nachbarn", "quellen", "notizen", "hinweise", "tipps", "verwendung", "vermehrung",
                                                  "krankheiten", "schädlinge", "krankheiten und schädlinge", "düngung", "gießen", "standort und boden",
                                                  "aussaat und pflanzung", "anbau und pflege", "sorten", "inhalt", "daten", "kalender"]

    /// Eine Datei mit einem oder mehreren Steckbriefen. Ohne beschriftete Zeilen sucht die App in den Sätzen.
    static func datei(_ text: String, dateiname: String) -> [Importpflanze] {
        if let notiz = Notizleser.lesen(text, dateiname: dateiname) { return [notiz] }
        let pflanzen = markdown(text, dateiname: dateiname)
        guard pflanzen.isEmpty else { return pflanzen }
        let angaben = lesen(text)
        guard angaben.count > 1 else { return [] }
        var steckbrief = Steckbrief(id: UUID().uuidString, name: dateiname)
        for a in angaben { eintragen(a.feld, a.wert, in: &steckbrief) }
        return [Importpflanze(steckbrief: steckbrief, nichtErkannt: [], ausFliesstext: true)]
    }

    /// Jede Überschrift, unter der mindestens eine Angabe steht, ist eine Pflanze. Ohne Überschrift gilt der Dateiname.
    /// Eigenschaften am Dateianfang zwischen zwei Zeilen „---“ (wie in Obsidian) gehören zur ersten Pflanze.
    static func markdown(_ text: String, dateiname: String) -> [Importpflanze] {
        var ergebnis: [Importpflanze] = []
        var name = dateiname, gefunden = 0, aktuell = Steckbrief(id: UUID().uuidString), fremd: [String] = []
        func abschliessen() {
            if gefunden > 0 {
                aktuell.name = name
                ergebnis.append(Importpflanze(steckbrief: aktuell, nichtErkannt: fremd))
            }
            (gefunden, aktuell, fremd) = (0, Steckbrief(id: UUID().uuidString), [])
        }
        let zeilen = text.replacing("\r\n", with: "\n").components(separatedBy: .newlines)
        let vorspannEnde = zeilen.first == "---" ? zeilen.dropFirst().firstIndex(of: "---") : nil
        var nurVorspann = vorspannEnde != nil
        // Überschrift wie „## Standort“: Der Wert steht in der Zeile darunter.
        var wartet: Steckbrieffeld?
        for (nummer, z) in zeilen.enumerated() {
            let imVorspann = vorspannEnde.map { nummer <= $0 } ?? false
            if !imVorspann, let kopf = z.firstMatch(of: /^\s*(#{1,6})\s+(.+?)[\s#]*$/) {
                let titel = String(kopf.2).replacing("**", with: "")
                wartet = feld(zu: titel)
                if wartet != nil || abschnitte.contains(titel.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " :"))) { continue }
                // Unter-Überschriften wie „### Sonstiges“ gehören zur Pflanze darüber.
                if kopf.1.count >= 3 && gefunden > 0 { continue }
                if nurVorspann {
                    nurVorspann = false
                    if kopf.1.count > 1 { continue }
                } else { abschliessen() }
                name = titel
                continue
            }
            guard let (beschriftung, roh) = zeile(z), beschriftung.firstMatch(of: #/^[\s\-]+$/#) == nil else {
                let wert = z.trimmingCharacters(in: CharacterSet(charactersIn: " \t-*+>"))
                if let f = wartet, !wert.isEmpty {
                    if pruefen(f, wert) != nil, Self.wert(f, in: aktuell) == nil {
                        eintragen(f, wert, in: &aktuell)
                        gefunden += 1
                    }
                    wartet = nil
                }
                continue
            }
            wartet = nil
            let wert = imVorspann ? roh.trimmingCharacters(in: CharacterSet(charactersIn: "\"'[] ")) : roh
            if let feld = feld(zu: beschriftung), pruefen(feld, wert) != nil {
                eintragen(feld, wert, in: &aktuell)
                gefunden += 1
            } else if !imVorspann, !wert.isEmpty, wert.lowercased() != "unbekannt" {
                fremd.append("\(beschriftung): \(wert)")
            }
        }
        abschliessen()
        return ergebnis
    }

    /// Steckbrief als Markdown, in derselben Form, die der Import liest.
    static func markdown(_ s: Steckbrief) -> String {
        (["# \(s.name)"] + Steckbrieffeld.allCases.compactMap { feld in
            wert(feld, in: s).map { "- \(feld.bezeichnung): \($0.replacing("\n", with: " "))" }
        }).joined(separator: "\n") + "\n"
    }
}
