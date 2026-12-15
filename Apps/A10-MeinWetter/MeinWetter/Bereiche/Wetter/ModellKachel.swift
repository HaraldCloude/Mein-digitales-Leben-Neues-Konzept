// Mein Wetter – Kachel „Modellvergleich“ (Mein Wetter 2.0, Etappe W5, Konzept Bereich 3).
// Temperaturkurven von vier Wettermodellen übereinander; je weiter sie auseinanderliegen, desto unsicherer die Vorhersage.

import Charts
import LifeConnect
import SwiftUI

struct ModellKachel: View {
    let koordinate: Koordinate
    let umwelt: UmweltDienst
    @Environment(\.calendar) private var kalender
    @State private var ergebnis: Result<Modellvergleich, UmweltDienst.Fehler>?
    @State private var zeigeRegen = false

    private struct Punkt: Identifiable {
        let modell: Wettermodell
        let zeit: Date
        let wert: Double
        var id: String { "\(modell.rawValue)-\(zeit.timeIntervalSince1970)" }
    }

    var body: some View {
        Group {
            switch ergebnis {
            case nil:
                ProgressView()
            case .failure(let fehler):
                UmweltHinweis(fehler: fehler)
            case .success(let vergleich):
                inhalt(vergleich)
            }
        }
        .task(id: koordinate) {
            do { ergebnis = .success(try await umwelt.modellvergleich(fuer: koordinate)) }
            catch { ergebnis = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar)) }
        }
    }

    @ViewBuilder private func inhalt(_ vergleich: Modellvergleich) -> some View {
        let heute = kalender.startOfDay(for: Date())
        let morgen = kalender.date(byAdding: .day, value: 1, to: heute)!
        let ueberMorgen = kalender.date(byAdding: .day, value: 2, to: heute)!
        let spaeter = kalender.date(byAdding: .day, value: 5, to: heute)!
        VStack(alignment: .leading, spacing: 4) {
            ForEach(abschnitte(vergleich, heute: heute, morgen: morgen, ueberMorgen: ueberMorgen, spaeter: spaeter), id: \.0) { name, einigkeit, grad in
                HStack {
                    Text(name)
                    Spacer()
                    Text(einigkeitWort(einigkeit)).foregroundStyle(farbe(einigkeit))
                    Text("± \(Anzeige.zahl(grad / 2))°").monospacedDigit().foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(name): \(einigkeitWort(einigkeit)), Abweichung etwa \(Anzeige.zahl(grad / 2)) Grad")
            }
            if let morgenWert = vergleich.mittlereSpannweite(von: morgen, bis: ueberMorgen) {
                Text(UmweltDienst.Einigkeit(spannweite: morgenWert).text).font(.footnote)
                    .accessibilityIdentifier("modelle-einigkeit")
            }
        }
        Picker("Anzeige", selection: $zeigeRegen) {
            Text("Temperatur").tag(false)
            Text("Regen").tag(true)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("modelle-auswahl")
        Chart(punkte(vergleich, regen: zeigeRegen)) { p in
            LineMark(x: .value("Zeit", p.zeit), y: .value(zeigeRegen ? "Regen" : "Temperatur", p.wert))
                .foregroundStyle(by: .value("Modell", p.modell.name))
                .interpolationMethod(.monotone)
        }
        .chartYAxisLabel(zeigeRegen ? "mm" : "°C")
        .chartLegend(position: .bottom, alignment: .leading)
        .frame(height: 200)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(zeigeRegen ? "Diagramm: Regen je Stunde für vier Wettermodelle"
                                       : "Diagramm: Temperatur je Stunde für vier Wettermodelle")
        .accessibilityIdentifier("modelle-diagramm")
        Text(Modellvergleich.quelle).font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("kachel-modelle")
    }

    private func abschnitte(_ v: Modellvergleich, heute: Date, morgen: Date, ueberMorgen: Date, spaeter: Date)
        -> [(String, UmweltDienst.Einigkeit, Double)] {
        let bereiche = [("Heute", heute, morgen), ("Morgen", morgen, ueberMorgen), ("In 2 bis 4 Tagen", ueberMorgen, spaeter)]
        return bereiche.compactMap { name, von, bis in
            v.mittlereSpannweite(von: von, bis: bis).map { (name, UmweltDienst.Einigkeit(spannweite: $0), $0) }
        }
    }

    private func punkte(_ v: Modellvergleich, regen: Bool) -> [Punkt] {
        Wettermodell.allCases.flatMap { modell in
            (v.modelle[modell] ?? []).compactMap { s in
                (regen ? s.niederschlag : s.temperatur).map { Punkt(modell: modell, zeit: s.zeit, wert: $0) }
            }
        }
    }

    private func einigkeitWort(_ e: UmweltDienst.Einigkeit) -> String {
        switch e {
        case .gross: "sicher"
        case .mittel: "etwas unsicher"
        case .gering: "unsicher"
        }
    }

    private func farbe(_ e: UmweltDienst.Einigkeit) -> Color {
        switch e {
        case .gross: .green
        case .mittel: .orange
        case .gering: .red
        }
    }
}
