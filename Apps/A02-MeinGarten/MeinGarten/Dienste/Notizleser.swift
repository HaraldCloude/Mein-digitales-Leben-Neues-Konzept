// Mein Garten – Pflanzennotizen aus Obsidian lesen: Eigenschaften oben zwischen „---“, darunter feste Abschnitte, Etappe MG8 (D122).
// Feste Werte kommen in die Felder des Steckbriefs, der ganze Text bleibt in der Notiz erhalten. Jahreszeiten („Frühjahr“) werden
// nicht in Monate übersetzt, das wäre geraten.

import Foundation

enum Notizleser {
    /// Einfache Eigenschaften: „name: wert“, „name: [a, b]“ und Listen mit Strichen darunter.
    static func eigenschaften(_ zeilen: some Sequence<String>) -> [String: [String]] {
        func sauber(_ s: some StringProtocol) -> String { s.trimmingCharacters(in: CharacterSet(charactersIn: " \t\"'")) }
        var ergebnis: [String: [String]] = [:], schluessel: String?
        for z in zeilen {
            if let punkt = z.wholeMatch(of: #/\s*-\s+(.*)/#) {
                if let schluessel, !sauber(punkt.1).isEmpty { ergebnis[schluessel, default: []].append(sauber(punkt.1)) }
            } else if let paar = z.wholeMatch(of: #/([\p{L}_\- ]+?)\s*:\s*(.*)/#) {
                let name = paar.1.lowercased(), wert = sauber(paar.2)
                schluessel = name
                // „[[Seite]]“ ist ein Verweis, „[a, b]“ eine Liste.
                let werte = wert.hasPrefix("[") && !wert.hasPrefix("[[") ? wert.dropFirst().dropLast().split(separator: ",").map(sauber) : [wert]
                ergebnis[name] = werte.filter { !$0.isEmpty }
            }
        }
        return ergebnis
    }

    /// „[[Seite|Text]]“, Sternchen und Aufzählungsstriche entfernen.
    static func schlicht(_ text: String) -> String {
        text.replacing(#/\[\[(?:[^\]|]*\|)?([^\]]*)\]\]/#) { String($0.1) }
            .replacing("**", with: "")
            .replacing(#/\*([^\s*][^*\n]*)\*/#) { String($0.1) }
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `nil`, wenn die Datei keine Pflanzennotiz mit Eigenschaften ist.
    static func lesen(_ text: String, dateiname: String) -> Angabenleser.Importpflanze? {
        let zeilen = text.replacing("\r\n", with: "\n").components(separatedBy: "\n")
        guard zeilen.first?.trimmingCharacters(in: .whitespaces) == "---",
              let ende = zeilen.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return nil }
        let eigen = eigenschaften(zeilen[1..<ende])
        guard eigen["type"]?.first?.lowercased() == "pflanze" || eigen["botanisch"] != nil else { return nil }

        var name = dateiname, abschnitte: [(titel: String, zeilen: [String])] = []
        for z in zeilen[(ende + 1)...] {
            if let kopf = z.wholeMatch(of: #/(#{1,6})\s+(.+?)\s*/#) {
                if kopf.1.count == 1 { name = schlicht(String(kopf.2)) } else { abschnitte.append((schlicht(String(kopf.2)), [])) }
            } else if !abschnitte.isEmpty {
                abschnitte[abschnitte.count - 1].zeilen.append(z)
            }
        }
        func abschnitt(_ titel: String) -> [String] {
            abschnitte.filter { $0.titel.lowercased() == titel }.flatMap(\.zeilen)
                .map { schlicht($0.replacing(#/^\s*[-*+]\s+/#, with: "")) }.filter { !$0.isEmpty }
        }
        var s = Steckbrief(id: UUID().uuidString, name: name), fremd: [String] = []
        func setze(_ feld: Steckbrieffeld, _ wert: String?) {
            guard let wert, !wert.isEmpty, Angabenleser.wert(feld, in: s) == nil || (feld == .gruppe && s.gruppe == .sonstige) else { return }
            Angabenleser.eintragen(feld, wert, in: &s)
        }
        /// Steht etwas da, das sich nicht lesen lässt, sagt die Vorschau das.
        func setzeAus(_ schluessel: String, _ feld: Steckbrieffeld, _ wert: String?) {
            setze(feld, wert)
            if let roh = eigen[schluessel], !roh.isEmpty, Angabenleser.wert(feld, in: s) == nil || (feld == .gruppe && s.gruppe == .sonstige) {
                fremd.append("\(schluessel): \(roh.joined(separator: ", "))")
            }
        }

        // Eigenschaften
        let botanisch = eigen["botanisch"]?.first ?? ""
        setze(.botanisch, botanisch)
        s.weitereNamen = (eigen["aliases"] ?? []).map(schlicht).filter { ![name.lowercased(), botanisch.lowercased()].contains($0.lowercased()) }
        if let f = eigen["familie"]?.first {
            let deutsch = f.hasSuffix("gewächs") ? f + "e" : f
            let latein = abschnitt("beschreibung").joined(separator: " ").firstMatch(of: #/\(([A-Z][a-z]+aceae)\)/#).map { String($0.1) }
            setze(.familie, latein.map { deutsch.hasSuffix("aceae") ? deutsch : "\(deutsch) (\($0))" } ?? deutsch)
        }
        let wuchs = eigen["wuchs"]?.first?.lowercased() ?? ""
        let gruppen: [String: Pflanzengruppe] = [
            "gemüse": .gemuese, "kraut": .kraeuter, "kräuter": .kraeuter, "obst": .obst, "staude": .stauden, "stauden": .stauden, "farn": .stauden,
            "strauch": .gehoelze, "baum": .gehoelze, "gehölz": .gehoelze, "gehölze": .gehoelze]
        setzeAus("gruppe", .gruppe, ((eigen["gruppe"]?.first?.lowercased()).flatMap { gruppen[$0] } ?? gruppen[wuchs])?.bezeichnung)
        let schlagworte = (eigen["tags"] ?? []).map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "#")) }.filter { !["garten", "pflanze"].contains($0.lowercased()) }
        setze(.lebensdauer, schlagworte.lazy.compactMap { Angabenleser.lebensdauer($0)?.bezeichnung }.first ?? Angabenleser.lebensdauer(wuchs)?.bezeichnung)
        setzeAus("hoehe_cm", .hoehe, eigen["hoehe_cm"]?.first.map { $0 + " cm" })
        setzeAus("licht", .licht, eigen["licht"]?.first)
        // „boden“ nennt in diesen Notizen die Feuchte: trocken, frisch, feucht.
        setzeAus("boden", .wasser, eigen["boden"]?.first)
        let monate = (eigen["bluete"] ?? []).compactMap(Int.init)
        if let erster = monate.first, let letzter = monate.last, monate.allSatisfy((1...12).contains),
           zip(monate, monate.dropFirst()).allSatisfy({ $0 % 12 + 1 == $1 }) {
            s.bluete = Monatsspanne(von: erster, bis: letzter)
        } else if !monate.isEmpty {
            fremd.append("bluete: \(monate.map(String.init).joined(separator: ", "))")
        }
        if let w = eigen["winterhart"]?.first {
            setze(.winterhaerte, ["ja", "true"].contains(w.lowercased()) ? "winterhart" : ["nein", "false"].contains(w.lowercased()) ? "nicht winterhart" : w)
        }
        if let status = eigen["status"]?.first { fremd.append("status: \(status)") }

        // Abschnitte. „Nicht üblich“ und „Nicht relevant“ heißen: kein Zeitraum.
        func zeit(_ feld: Steckbrieffeld, _ text: String?) {
            guard let text, !text.lowercased().hasPrefix("nicht ") else { return }
            setze(feld, text)
        }
        for z in abschnitt("aussaatzeit") {
            let teile = z.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            let kopf = teile[0].lowercased()
            if teile.count == 2, kopf.hasPrefix("vorkultur") { zeit(.vorkultur, teile[1])
            } else if teile.count == 2, kopf.hasPrefix("direktsaat") { zeit(.aussaat, teile[1])
            } else if kopf.hasPrefix("vorkultur") { zeit(.vorkultur, z)
            } else if teile.count == 1 { zeit(.aussaat, z) }
        }
        zeit(.pflanzung, abschnitt("pflanzzeit").first)
        zeit(.bluete, abschnitt("blütezeit").first)
        zeit(.ernte, abschnitt("erntezeit").first)
        let standort = abschnitt("standort").filter { $0.lowercased().contains("boden") }
        setze(.boden, standort.joined(separator: " "))
        let pflege = abschnitt("pflege")
        setze(.schnitt, pflege.filter { $0.contains(#/(?i)rückschnitt|zurück(?:zu)?schneiden/#) }.joined(separator: " "))
        setze(.anbaupause, pflege.first { $0.contains(#/(?i)dieselbe (?:fläche|stelle)|fruchtfolge|anbaupause/#) })
        setze(.abstand, abstand(abschnitte.flatMap { abschnitt($0.titel.lowercased()) }.joined(separator: "\n")))

        // Alles Weitere bleibt als Text erhalten.
        let links = abschnitt("quellen").compactMap { $0.firstMatch(of: #/https?:\/\/\S+/#).map { String($0.0) } }
        setze(.quelle, "Eigene Notiz „\(dateiname)“")
        setze(.quelleLink, links.first)
        var notiz: [String] = []
        let merkmale = [("insektenfreundlich", "insektenfreundlich"), ("essbar", "essbar"), ("giftig", "giftig")]
            .filter { ["true", "ja"].contains(eigen[$0.0]?.first?.lowercased() ?? "") }.map(\.1) + schlagworte
        if !merkmale.isEmpty { notiz.append("Merkmale: \(merkmale.joined(separator: ", "))") }
        let woher = (eigen["bezugsquelle"] ?? []).map(schlicht).filter { !$0.isEmpty }
        if !woher.isEmpty { notiz.append("Bezugsquelle: \(woher.joined(separator: ", "))") }
        for a in abschnitte where !["quellen", "bilder", "verwandte notizen", "bezugsquellen"].contains(a.titel.lowercased()) {
            let inhalt = schlicht(a.zeilen.map { schlicht($0).replacing(#/^[*+-]\s+/#, with: "• ") }.joined(separator: "\n")).replacing(#/\n{3,}/#, with: "\n\n")
            if !inhalt.isEmpty { notiz.append("\(a.titel)\n\(inhalt)") }
        }
        if links.count > 1 { notiz.append("Quellen\n" + links.joined(separator: "\n")) }
        setze(.notiz, notiz.joined(separator: "\n\n"))
        return Angabenleser.Importpflanze(steckbrief: s, nichtErkannt: fremd)
    }

    /// „Pflanzabstand: 50 cm“, „Abstand ca. 30 cm“, „auf 25–35 cm vereinzeln“, dazu der Reihenabstand.
    private static func abstand(_ text: String) -> String? {
        func laenge(_ t: Substring?) -> String? { t.flatMap { Angabenleser.laenge(String($0)) }?.text }
        let pflanze = text.firstMatch(of: #/(?i)\b(?:pflanz|pflanzen)?abstand:?\s*((?:ca\.\s*)?\d[^\n;.]{0,20}?cm)/#)?.1 ?? text.firstMatch(of: #/(?i)auf\s+(\d[^\n;.]{0,20}?cm)\s+vereinzeln/#)?.1
        let reihe = text.firstMatch(of: #/(?i)reihenabstand:?\s*((?:ca\.\s*)?\d[^\n;.,]{0,20}?cm)/#)?.1
        let teile = [laenge(pflanze), laenge(reihe).map { "Reihenabstand \($0)" }].compactMap { $0 }
        return teile.isEmpty ? nil : teile.joined(separator: ", ")
    }
}
