// Mein Wetter – baut die Frage an den KI-Assistenten (Mein Wetter 2.0, Etappe W8, Konzept Bereich 10).
// Der Assistent bekommt nur Daten, die die App schon hat, und keine Koordinaten.
// Der Text ist lesbar, weil die App ihn vor dem Senden vollständig anzeigt (D028).

import Foundation
import LifeAI
import LifeConnect

enum Wetterfrage {
    static let beispiele = ["Kann ich morgen Rasen mähen?", "Wann regnet es am Wochenende?", "Was ziehe ich morgen früh an?"]
    static let hoechstlaenge = 300

    static let anweisung = """
        Du beantwortest Wetterfragen in einer deutschen Wetter-App. Nutze ausschließlich die mitgelieferten Daten und erfinde keine Werte.
        Gilt die Frage einem anderen Ort oder Zeitraum als die Daten, oder fehlt ein nötiger Wert, dann sage das und rate nicht.
        Praktische Fragen (z. B. Rasen mähen, Wäsche, Radfahren) beurteilst du anhand der Daten und nennst die Werte, auf die du dich stützt.
        Nenne geltende Warnungen, wenn sie für die Frage wichtig sind.
        Antworte auf Deutsch in höchstens fünf einfachen Sätzen, ohne Markdown und ohne Rückfrage.
        """

    static func erstellen(frage: String, ort: String, vorhersage: Wettervorhersage, warnungen: [Warnung]?,
                          giessen: Gartenrechnung.Giessempfehlung?, jetzt: Date, kalender: Calendar) -> KIFrage {
        var zeilen = ["Ort: \(ort)", "Jetzt: \(zeitpunkt(jetzt, kalender))",
                      "Stand der Wetterdaten: \(zeitpunkt(vorhersage.abgerufenAm, kalender))"]

        let a = vorhersage.aktuell
        zeilen += ["", "Aktuell: " + werte(a.temperatur, a.symbol, nil, a.details)]

        zeilen += ["", "Amtliche Warnungen:"]
        if let warnungen {
            zeilen += warnungen.isEmpty ? ["keine"] : warnungen.map { w in
                let zeit = [w.gueltigVon.map { "von \(zeitpunkt($0, kalender))" }, w.gueltigBis.map { "bis \(zeitpunkt($0, kalender))" }]
                return ([w.stufe.bezeichnung + ": " + w.ueberschrift] + zeit.compactMap { $0 }).joined(separator: ", ")
            }
        } else {
            zeilen.append("nicht verfügbar")
        }

        if let giessen {
            zeilen += ["", "Garten: \(giessen.text). Regen der letzten 3 Tage \(Anzeige.millimeter(giessen.regenVorher)), "
                + "Verdunstung \(Anzeige.millimeter(giessen.verdunstungVorher))."]
        }

        zeilen += ["", "Tage:"]
        for tag in Tageswerte.berechne(aus: vorhersage.stunden, ab: jetzt, tage: WetterDienst.tage, kalender: kalender) {
            let stunden = vorhersage.stunden.filter { kalender.isDate($0.zeit, inSameDayAs: tag.datum) }
            var teile = ["\(tag.symbol.bezeichnung)", "\(Anzeige.temperatur(tag.tiefstwert)) bis \(Anzeige.temperatur(tag.hoechstwert))"]
            if let p = tag.regenwahrscheinlichkeit { teile.append("Regen \(p) %") }
            if let mm = summe(stunden.map { $0.details?.niederschlag }) { teile.append(Anzeige.millimeter(mm)) }
            if let min = summe(stunden.map { $0.details?.sonnenschein }) { teile.append("Sonne \(Anzeige.stunden(min / 60))") }
            zeilen.append("\(datum(tag.datum, kalender)): " + teile.joined(separator: ", "))
        }

        zeilen += ["", "Stunden (die ersten 48 einzeln, danach in Blöcken zu 3 Stunden):"]
        let beginn = kalender.dateInterval(of: .hour, for: jetzt)?.start ?? jetzt
        let kommend = vorhersage.stunden.filter { $0.zeit >= beginn }
        for stunde in kommend.prefix(48) {
            zeilen.append("\(zeitpunkt(stunde.zeit, kalender)): " + werte(stunde.temperatur, stunde.symbol, stunde.regenwahrscheinlichkeit, stunde.details))
        }
        let spaeter = Array(kommend.dropFirst(48))
        for i in stride(from: 0, to: spaeter.count, by: 3) {
            let block = Array(spaeter[i..<min(i + 3, spaeter.count)])
            zeilen.append("ab \(zeitpunkt(block[0].zeit, kalender)): " + zusammen(block))
        }
        zeilen += ["", "Frage: " + frage.trimmingCharacters(in: .whitespacesAndNewlines)]
        return KIFrage(anweisung: anweisung, inhalt: zeilen.joined(separator: "\n"))
    }

    // MARK: - Bausteine

    private static func werte(_ t: Double?, _ symbol: Wettersymbol, _ regen: Int?, _ d: Wetterdetails?) -> String {
        var teile = [Anzeige.temperatur(t), symbol.bezeichnung]
        if let regen { teile.append("Regen \(regen) %") }
        if let mm = d?.niederschlag, mm > 0 { teile.append(Anzeige.millimeter(mm)) }
        if let wind = d?.windgeschwindigkeit { teile.append("Wind \(Anzeige.kmh(wind))") }
        if let boeen = d?.boeen { teile.append("Böen \(Anzeige.kmh(boeen))") }
        return teile.joined(separator: ", ")
    }

    private static func zusammen(_ block: [Wetterstunde]) -> String {
        let temperaturen = block.compactMap(\.temperatur)
        let mittel = temperaturen.isEmpty ? nil : temperaturen.reduce(0, +) / Double(temperaturen.count)
        let details = Wetterdetails(niederschlag: summe(block.map { $0.details?.niederschlag }),
                                    windgeschwindigkeit: block.compactMap { $0.details?.windgeschwindigkeit }.max(),
                                    boeen: block.compactMap { $0.details?.boeen }.max())
        return werte(mittel, block.max { $0.symbol.schwere < $1.symbol.schwere }?.symbol ?? .unbekannt,
                     block.compactMap(\.regenwahrscheinlichkeit).max(), details)
    }

    private static func summe(_ werte: [Double?]) -> Double? {
        let bekannt = werte.compactMap { $0 }
        return bekannt.isEmpty ? nil : bekannt.reduce(0, +)
    }

    private static func stil(_ kalender: Calendar) -> Date.FormatStyle {
        Date.FormatStyle(locale: Locale(identifier: "de_DE"), calendar: kalender, timeZone: kalender.timeZone)
    }

    private static func datum(_ datum: Date, _ kalender: Calendar) -> String {
        datum.formatted(stil(kalender).weekday(.wide).day(.twoDigits).month(.twoDigits))
    }

    private static func zeitpunkt(_ datum: Date, _ kalender: Calendar) -> String {
        datum.formatted(stil(kalender).weekday(.abbreviated).day(.twoDigits).month(.twoDigits).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }
}

/// Erfundene Antworten für Vorschauen und Oberflächen-Tests: kein Internet, Schlüssel nur im Arbeitsspeicher.
struct BeispielKI: KIAnbieter {
    func frage(_ frage: KIFrage, dienst: KIDienst, schluessel: String) async throws(KIFehler) -> KIAntwort {
        KIAntwort(text: "Beispielantwort: Morgen bleibt es trocken, du kannst den Rasen mähen.", eingabeToken: 3000, ausgabeToken: 500)
    }

    /// „-KIFastHalb“ (nur Oberflächen-Tests): Verbrauch knapp unter 50 %, damit die nächste Frage die Warnung auslöst.
    @MainActor static func assistent(speicher: UserDefaults) -> KIAssistent {
        let verbrauch = KIVerbrauch(limitEuro: AppDienste.kiLimitEuro, datei: nil, abgleich: TestAbgleich())
        if ProcessInfo.processInfo.arguments.contains("-KIFastHalb"), let posten = verbrauch.vormerken(4_990_000, dienst: .claude) {
            verbrauch.abrechnen(posten, kosten: 4_990_000)
        }
        return KIAssistent(anbieter: BeispielKI(), schluessel: TestSchluessel(), verbrauch: verbrauch, speicher: speicher)
    }
}
