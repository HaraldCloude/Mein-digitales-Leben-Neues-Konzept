// Mein Wetter – die Kacheln der Wetterseite (Mein Wetter 2.0, Etappe W1).
// Jede Kachel ist ein Abschnitt der Liste; Reihenfolge und Auswahl kommen aus KachelEinstellungen.

import Charts
import LifeConnect
import LifeDesign
import SwiftUI

struct KachelAnsicht: View {
    let kachel: WetterKachel
    let viewModel: WetterViewModel

    var body: some View {
        Section {
            switch kachel {
            case .naechsteStunde: NaechsteStundeKachel(viewModel: viewModel)
            case .stuendlich: StuendlichKachel(stunden: viewModel.stunden)
            case .verlauf: VerlaufKachel(stunden: Array(viewModel.stunden.prefix(24)))
            case .tage: TageKachel(tage: viewModel.tage)
            case .wind: WindKachel(viewModel: viewModel)
            case .luft: LuftKachel(viewModel: viewModel)
            case .sonne: SonneKachel(viewModel: viewModel)
            case .himmel: HimmelKachel(koordinate: viewModel.abfrage.koordinate)
            }
        } header: {
            Label(kachel.titel, systemImage: kachel.symbol)
        }
    }
}

// MARK: - Einzelne Kacheln

private struct NaechsteStundeKachel: View {
    let viewModel: WetterViewModel

    var body: some View {
        let stunde = viewModel.naechsteStunde
        Label {
            Text(stunde?.text ?? "Keine Angabe")
        } icon: {
            Image(systemName: stunde?.regnet == true ? "cloud.rain.fill" : "checkmark.circle.fill")
                .foregroundStyle(stunde?.regnet == true ? .blue : .green)
        }
        .accessibilityIdentifier("kachel-naechsteStunde")
        if let menge = viewModel.niederschlagHeute {
            LabeledContent("Regen heute insgesamt", value: Anzeige.millimeter(menge))
        }
    }
}

private struct StuendlichKachel: View {
    let stunden: [Wetterstunde]

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 20) {
                ForEach(stunden, id: \.zeit) { StundenZelle(stunde: $0) }
            }
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .accessibilityIdentifier("kachel-stuendlich")
    }
}

private struct TageKachel: View {
    let tage: [Wettertag]

    var body: some View {
        ForEach(tage) { TagesZeile(tag: $0) }
    }
}

private struct WindKachel: View {
    let viewModel: WetterViewModel

    var body: some View {
        let jetzt = viewModel.jetztDetails
        HStack(spacing: 12) {
            if let richtung = jetzt?.windrichtung {
                // Der Pfeil zeigt, wohin der Wind weht (Richtungsangabe: woher er kommt).
                Image(systemName: "arrow.up")
                    .fontWeight(.bold)
                    .rotationEffect(.degrees(Double(richtung) + 180))
                    .foregroundStyle(.blue)
                    .font(.title2)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(windText(jetzt))
                    .font(.title3.weight(.medium))
                if let boeen = jetzt?.boeen {
                    Text("Böen bis \(Anzeige.kmh(boeen))").foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(windGesprochen(jetzt))
        .accessibilityIdentifier("kachel-wind")
        if let boee = viewModel.staerksteBoeeHeute {
            LabeledContent("Stärkste Böe heute", value: Anzeige.kmh(boee))
        }
    }

    private func windText(_ details: Wetterdetails?) -> String {
        guard let geschwindigkeit = details?.windgeschwindigkeit else { return "Keine Angabe" }
        let richtung = Wetterrechnung.windrichtung(details?.windrichtung).map { " aus \($0)" } ?? ""
        return Anzeige.kmh(geschwindigkeit) + richtung
    }

    private func windGesprochen(_ details: Wetterdetails?) -> String {
        guard let geschwindigkeit = details?.windgeschwindigkeit else { return "Wind: keine Angabe" }
        var text = "Wind \(Int(geschwindigkeit.rounded())) Kilometer pro Stunde"
        if let richtung = Wetterrechnung.windrichtungGesprochen(details?.windrichtung) { text += " aus \(richtung)" }
        if let boeen = details?.boeen { text += ", Böen bis \(Int(boeen.rounded())) Kilometer pro Stunde" }
        return text
    }
}

private struct LuftKachel: View {
    let viewModel: WetterViewModel

    var body: some View {
        let jetzt = viewModel.jetztDetails
        Group {
            LabeledContent("Luftfeuchte", value: Anzeige.prozent(jetzt?.luftfeuchte))
            LabeledContent("Taupunkt", value: Anzeige.temperatur(jetzt?.taupunkt))
            LabeledContent("Luftdruck") {
                HStack(spacing: 4) {
                    Text(Anzeige.hektopascal(jetzt?.luftdruck))
                    if let tendenz = viewModel.drucktendenz {
                        Image(systemName: tendenz.symbol).accessibilityHidden(true)
                        Text(tendenz.text)
                    }
                }
            }
            LabeledContent("Sicht", value: Anzeige.sicht(jetzt?.sicht))
            LabeledContent("Bewölkung", value: Anzeige.prozent(jetzt?.bewoelkung))
        }
        .accessibilityIdentifier("kachel-luft")
    }
}

private struct SonneKachel: View {
    let viewModel: WetterViewModel

    var body: some View {
        Group {
            LabeledContent("Sonnenschein heute", value: Anzeige.stunden(viewModel.sonnenstundenHeute))
            LabeledContent("Sonnenschein morgen", value: Anzeige.stunden(viewModel.sonnenstundenMorgen))
        }
        .accessibilityIdentifier("kachel-sonne")
    }
}

/// Sonne und Mond (Etappe W2): auf dem Gerät berechnet, jede Minute neu.
private struct HimmelKachel: View {
    let koordinate: Koordinate
    @Environment(\.calendar) private var kalender

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { zeitpunkt in
            let sonne = Astronomie.sonne(am: zeitpunkt.date, koordinate: koordinate, kalender: kalender)
            let mond = Astronomie.mond(am: zeitpunkt.date)
            Group {
                LabeledContent("Sonnenaufgang", value: Anzeige.uhrzeit(sonne.aufgang))
                LabeledContent("Sonnenuntergang", value: Anzeige.uhrzeit(sonne.untergang))
                LabeledContent("Tageslänge", value: Anzeige.dauer(sonne.tageslaenge))
                LabeledContent("Dämmerung", value: "\(Anzeige.uhrzeit(sonne.daemmerungBeginn)) bis \(Anzeige.uhrzeit(sonne.daemmerungEnde))")
                    .accessibilityLabel("Dämmerung von \(Anzeige.uhrzeit(sonne.daemmerungBeginn)) bis \(Anzeige.uhrzeit(sonne.daemmerungEnde))")
                HStack(spacing: 12) {
                    Image(systemName: mond.phase.symbol)
                        .font(.title2)
                        .foregroundStyle(.indigo)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mond.phase.bezeichnung)
                        Text("\(Int((mond.beleuchtung * 100).rounded())) % beleuchtet")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                LabeledContent("Nächster Vollmond", value: Anzeige.tag(mond.naechsterVollmond))
                LabeledContent("Nächster Neumond", value: Anzeige.tag(mond.naechsterNeumond))
            }
        }
        .accessibilityIdentifier("kachel-himmel")
    }
}

// MARK: - Verlauf (Diagramme)

private struct VerlaufKachel: View {
    enum Wert: String, CaseIterable, Identifiable {
        case temperatur = "Temperatur"
        case regen = "Regen"
        case wind = "Wind"
        var id: String { rawValue }
    }

    let stunden: [Wetterstunde]
    @State private var wert: Wert = .temperatur

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Wert", selection: $wert) {
                ForEach(Wert.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            diagramm
                .frame(height: 180)
                .accessibilityLabel(zusammenfassung)
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("kachel-verlauf")
    }

    @ViewBuilder private var diagramm: some View {
        switch wert {
        case .temperatur:
            Chart(stunden, id: \.zeit) { stunde in
                if let temperatur = stunde.temperatur {
                    LineMark(x: .value("Uhrzeit", stunde.zeit), y: .value("Temperatur in °C", temperatur))
                        .interpolationMethod(.monotone)
                        .foregroundStyle(.orange)
                }
            }
            .chartYAxisLabel("°C")
        case .regen:
            Chart(stunden, id: \.zeit) { stunde in
                BarMark(x: .value("Uhrzeit", stunde.zeit, unit: .hour),
                        y: .value("Regen in mm", stunde.details?.niederschlag ?? 0))
                    .foregroundStyle(.blue)
            }
            .chartYAxisLabel("mm")
        case .wind:
            Chart {
                ForEach(stunden, id: \.zeit) { stunde in
                    if let wind = stunde.details?.windgeschwindigkeit {
                        LineMark(x: .value("Uhrzeit", stunde.zeit), y: .value("km/h", wind))
                            .foregroundStyle(by: .value("Art", "Wind"))
                    }
                    if let boeen = stunde.details?.boeen {
                        LineMark(x: .value("Uhrzeit", stunde.zeit), y: .value("km/h", boeen))
                            .foregroundStyle(by: .value("Art", "Böen"))
                    }
                }
            }
            .chartForegroundStyleScale(["Wind": Color.teal, "Böen": Color.gray])
            .chartYAxisLabel("km/h")
        }
    }

    /// Kurze Zusammenfassung für VoiceOver.
    private var zusammenfassung: String {
        switch wert {
        case .temperatur:
            let werte = stunden.compactMap(\.temperatur)
            guard let tief = werte.min(), let hoch = werte.max() else { return "Temperaturverlauf: keine Angabe" }
            return "Temperaturverlauf der nächsten \(stunden.count) Stunden: zwischen \(Anzeige.temperaturGesprochen(tief)) und \(Anzeige.temperaturGesprochen(hoch))"
        case .regen:
            let summe = stunden.compactMap(\.details?.niederschlag).reduce(0, +)
            return "Regen in den nächsten \(stunden.count) Stunden: insgesamt \(Anzeige.millimeter(summe))"
        case .wind:
            let boee = stunden.compactMap(\.details?.boeen).max()
            return "Windverlauf der nächsten \(stunden.count) Stunden" + (boee.map { ", stärkste Böe \(Int($0.rounded())) Kilometer pro Stunde" } ?? "")
        }
    }
}

// MARK: - Kacheln anpassen

struct KachelnAnpassenAnsicht: View {
    @Bindable var kacheln: KachelEinstellungen
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(kacheln.auswahl.reihenfolge) { kachel in
                        Toggle(isOn: Binding(
                            get: { kacheln.auswahl.istSichtbar(kachel) },
                            set: { kacheln.auswahl.setze(kachel, sichtbar: $0) }
                        )) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(kachel.titel)
                                    Text(kachel.beschreibung).font(.caption).foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: kachel.symbol)
                            }
                        }
                        .accessibilityIdentifier("schalter-\(kachel.rawValue)")
                    }
                    .onMove { kacheln.auswahl.verschiebe(von: $0, nach: $1) }
                } footer: {
                    Text("Schalte Kacheln ein oder aus. Zum Ändern der Reihenfolge eine Kachel am Griff rechts ziehen. Die Auswahl gilt für alle Orte.")
                }
                Section {
                    Button("Standard wiederherstellen") { kacheln.zuruecksetzen() }
                }
            }
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle("Kacheln anpassen")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { schliessen() }
                        .accessibilityIdentifier("kacheln-fertig")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 480)
        #endif
    }
}
