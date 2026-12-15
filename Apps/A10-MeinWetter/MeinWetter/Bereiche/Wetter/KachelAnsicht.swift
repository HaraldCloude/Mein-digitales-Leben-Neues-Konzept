// Mein Wetter – die Kacheln der Wetterseite (Mein Wetter 2.0, Etappe W1).
// Jede Kachel ist ein Abschnitt der Liste; Reihenfolge und Auswahl kommen aus KachelEinstellungen.

import Charts
import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct KachelAnsicht: View {
    let kachel: WetterKachel
    let viewModel: WetterViewModel
    let dienste: AppDienste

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
            case .pollen: PollenKachel(abfrage: viewModel.abfrage, umwelt: dienste.umwelt)
            case .luftqualitaet: LuftqualitaetKachel(koordinate: viewModel.abfrage.koordinate, umwelt: dienste.umwelt)
            case .garten: GartenKachel(viewModel: viewModel, garten: dienste.garten, ablage: dienste.ablage)
            case .sport: SportKachel(viewModel: viewModel, sport: dienste.sport)
            case .archiv: ArchivKachel(abfrage: viewModel.abfrage, archiv: dienste.archiv)
            case .modelle: ModellKachel(koordinate: viewModel.abfrage.koordinate, umwelt: dienste.umwelt)
            case .radar: RadarKachel(koordinate: viewModel.abfrage.koordinate, name: viewModel.abfrage.name, umwelt: dienste.umwelt)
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
        let jetzt = Date()
        let sonne = Astronomie.sonne(am: jetzt, koordinate: koordinate, kalender: kalender)
        let mond = Astronomie.mond(am: jetzt)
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
        .accessibilityIdentifier("kachel-himmel")
    }
}

/// Hinweis, wenn eine Quelle aus ist oder nicht geladen werden konnte.
struct UmweltHinweis: View {
    let fehler: UmweltDienst.Fehler

    var body: some View {
        switch fehler {
        case .abgeschaltet:
            Text("Diese Quelle ist in den Einstellungen ausgeschaltet.").foregroundStyle(.secondary)
        case .laden(let grund):
            Text(WetterViewModel.hinweisText(grund)).foregroundStyle(.secondary)
        }
    }
}

/// Pollenflug des DWD (Etappe W2). Die Region ergibt sich aus dem Warngebiet des Ortes;
/// hat das Bundesland mehrere Teilregionen, wählt der Nutzer einmal aus.
private struct PollenKachel: View {
    let abfrage: Ortsabfrage
    let umwelt: UmweltDienst
    @Environment(\.modelContext) private var kontext
    /// Der gespeicherte Ort, live: Das Warngebiet wird beim ersten Laden der Warnungen nachgetragen.
    @Query private var gespeichert: [Ort]
    @State private var ergebnis: Result<Pollenflug, UmweltDienst.Fehler>?

    init(abfrage: Ortsabfrage, umwelt: UmweltDienst) {
        self.abfrage = abfrage
        self.umwelt = umwelt
        let kennung = abfrage.kennung ?? UUID()
        _gespeichert = Query(filter: #Predicate<Ort> { $0.kennung == kennung })
    }

    private var warngebiet: Int? { gespeichert.first?.warngebiet ?? abfrage.warngebiet }
    private var gewaehlt: Int? { gespeichert.first?.pollenregion }

    var body: some View {
        Group {
            switch ergebnis {
            case nil:
                ProgressView().accessibilityIdentifier("kachel-pollen")
            case .failure(let fehler):
                UmweltHinweis(fehler: fehler).accessibilityIdentifier("kachel-pollen")
            case .success(let flug):
                inhalt(flug)
            }
        }
        .task(id: abfrage) {
            do { ergebnis = .success(try await umwelt.pollenflug()) }
            catch { ergebnis = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar)) }
        }
    }

    @ViewBuilder private func inhalt(_ flug: Pollenflug) -> some View {
        switch UmweltDienst.region(in: flug, warngebiet: warngebiet, gewaehlt: gewaehlt) {
        case .nichtInDeutschland:
            Text(abfrage.kennung == nil
                 ? "Für den Standort nicht verfügbar. Lege den Ort im Bereich „Orte“ an."
                 : "Den Pollenflug-Index gibt es nur für Orte in Deutschland.")
                .foregroundStyle(.secondary)
        case .auswahl(let regionen):
            Text("Wähle einmal die Teilregion für \(abfrage.name):").foregroundStyle(.secondary)
                .accessibilityIdentifier("kachel-pollen")
            ForEach(regionen) { region in
                Button(region.name) {
                    if let kennung = abfrage.kennung {
                        OrteDienst(kontext: kontext).setzePollenregion(region.id, fuerKennung: kennung)
                    }
                }
                .accessibilityIdentifier("pollenregion-\(region.id)")
            }
        case .region(let region):
            let belastet = region.werte.filter { [$0.heute, $0.morgen, $0.uebermorgen].contains { ($0 ?? .keine) > .keine } }
            if belastet.isEmpty {
                Label("Keine Belastung heute bis übermorgen", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                    GridRow {
                        Text("")
                        ForEach(["Heute", "Morgen", "Überm."], id: \.self) { Text($0).font(.caption).foregroundStyle(.secondary) }
                    }
                    .accessibilityHidden(true)
                    ForEach(belastet, id: \.art) { wert in
                        GridRow {
                            Text(wert.art)
                            ForEach([wert.heute, wert.morgen, wert.uebermorgen].indices, id: \.self) { i in
                                PollenBalken(belastung: [wert.heute, wert.morgen, wert.uebermorgen][i])
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(wert.art): heute \(wert.heute?.bezeichnung ?? "unbekannt"), morgen \(wert.morgen?.bezeichnung ?? "unbekannt"), übermorgen \(wert.uebermorgen?.bezeichnung ?? "unbekannt")")
                    }
                }
                .padding(.vertical, 4)
            }
            Text("\(region.name) · \(Pollenflug.quelle)").font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("kachel-pollen")
        }
    }
}

/// Belastung 0–3 als drei kleine Balken.
private struct PollenBalken: View {
    let belastung: Pollenbelastung?

    var body: some View {
        let stufe = belastung?.stufe ?? 0   // 0…6, also halbe Stufen
        HStack(spacing: 2) {
            ForEach(0..<3) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(farbe(stufe).opacity(stufe >= (i + 1) * 2 - 1 ? 1 : 0.15))
                    .frame(width: 8, height: 12)
            }
        }
    }

    private func farbe(_ stufe: Int) -> Color {
        switch stufe {
        case 0...2: .green
        case 3...4: .orange
        default: .red
        }
    }
}

/// Luftqualität und UV-Index von Open-Meteo (Etappe W2).
private struct LuftqualitaetKachel: View {
    let koordinate: Koordinate
    let umwelt: UmweltDienst
    @Environment(\.calendar) private var kalender
    @State private var ergebnis: Result<Luftqualitaet, UmweltDienst.Fehler>?

    var body: some View {
        Group {
            switch ergebnis {
            case nil:
                ProgressView()
            case .failure(let fehler):
                UmweltHinweis(fehler: fehler)
            case .success(let luft):
                LabeledContent("Luftqualität", value: luft.guete.map { "\($0.bezeichnung) (\(luft.index ?? 0))" } ?? "–")
                LabeledContent("Feinstaub PM10", value: Anzeige.mikrogramm(luft.feinstaub10))
                LabeledContent("Feinstaub PM2,5", value: Anzeige.mikrogramm(luft.feinstaub25))
                LabeledContent("Stickstoffdioxid", value: Anzeige.mikrogramm(luft.stickstoffdioxid))
                LabeledContent("Ozon", value: Anzeige.mikrogramm(luft.ozon))
                LabeledContent("UV-Index heute", value: Anzeige.uv(luft.uvHeute))
                LabeledContent("UV-Index morgen", value: Anzeige.uv(luft.uvMorgen))
                Text(Luftqualitaet.quelle).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("kachel-luftqualitaet")
        .task(id: koordinate) {
            do { ergebnis = .success(try await umwelt.luftqualitaet(fuer: koordinate, kalender: kalender)) }
            catch { ergebnis = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar)) }
        }
    }
}

/// Gartenwetter (Etappe W3): Gießempfehlung aus der Wasserbilanz, Frost in der Nacht.
private struct GartenKachel: View {
    let viewModel: WetterViewModel
    let garten: GartenDienst
    let ablage: any Austauschablage
    @Environment(\.calendar) private var kalender
    @State private var vergangen: Result<[Wetterstunde], WetterFehler>?

    var body: some View {
        let jetzt = Date()
        let zukunft = viewModel.alleStunden
        if let frost = Gartenrechnung.frost(stunden: zukunft, jetzt: jetzt, kalender: kalender) {
            Label(frost.text, systemImage: frost == .keiner ? "checkmark.circle.fill" : "thermometer.snowflake")
                .foregroundStyle(frost == .keiner ? Color.primary : Color.blue)
                .accessibilityIdentifier("garten-frost")
        }
        Group {
            switch vergangen {
            case nil:
                ProgressView()
            case .failure(let fehler):
                Text("Gießempfehlung gerade nicht möglich: \(WetterViewModel.hinweisText(fehler))").foregroundStyle(.secondary)
            case .success(let stunden):
                if let empfehlung = Gartenrechnung.giessempfehlung(stunden: stunden + zukunft, heute: jetzt,
                                                                   breite: viewModel.abfrage.koordinate.breitengrad,
                                                                   kalender: kalender) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(empfehlung.text, systemImage: empfehlung.menge > 0 ? "drop.fill" : "drop")
                            .font(.headline)
                            .foregroundStyle(empfehlung.menge > 0 ? Color.blue : Color.primary)
                        Text(empfehlung.begruendung).font(.caption).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("garten-giessen")
                    LabeledContent("Regen, letzte 3 Tage", value: Anzeige.millimeter(empfehlung.regenVorher))
                    LabeledContent("Verdunstung, letzte 3 Tage", value: Anzeige.millimeter(empfehlung.verdunstungVorher))
                    LabeledContent("Regen heute und morgen", value: Anzeige.millimeter(empfehlung.regenErwartet))
                    LabeledContent("Verdunstung heute und morgen", value: Anzeige.millimeter(empfehlung.verdunstungErwartet))
                } else {
                    Text("Für die Gießempfehlung fehlen Werte.").foregroundStyle(.secondary)
                }
            }
        }
        .task(id: viewModel.abfrage.koordinate) {
            do { vergangen = .success(try await garten.letzteTage(viewModel.abfrage.koordinate, kalender: kalender)) }
            catch { vergangen = .failure(error as? WetterFehler ?? .antwortUnlesbar) }
            melden()
        }
        Text("Allgemeine Empfehlung für Rasen und Beete: Regen gegen Verdunstung (FAO-56) aus den Werten des DWD. 1 mm entspricht 1 l/m².")
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("kachel-garten")
    }
}

extension GartenKachel {
    /// Gießempfehlung für Mein Garten (Etappe W7).
    fileprivate func melden() {
        guard case .success(let stunden) = vergangen else { return }
        let jetzt = Date()
        let zukunft = viewModel.alleStunden
        guard let e = Gartenrechnung.giessempfehlung(stunden: stunden + zukunft, heute: jetzt,
                                                     breite: viewModel.abfrage.koordinate.breitengrad, kalender: kalender) else { return }
        let frost = Gartenrechnung.frost(stunden: zukunft, jetzt: jetzt, kalender: kalender)
        Austausch.meldeGarten(GartenKurzinfo(ort: viewModel.ortName, giessenLiter: e.menge, begruendung: e.begruendung,
                                             frost: frost == .keiner ? nil : frost?.text, stand: jetzt), ablage: ablage)
    }
}

/// Sportwetter (Etappe W3): beste Zeiten der nächsten 3 Tage für Radfahren und Wandern.
private struct SportKachel: View {
    let viewModel: WetterViewModel
    let sport: SportEinstellungen
    @Environment(\.calendar) private var kalender
    @AppStorage("sportKachelAuswahl") private var sportart: Sportart = .radfahren

    var body: some View {
        Picker("Sportart", selection: $sportart) {
            ForEach(Sportart.allCases) { Label($0.name, systemImage: $0.symbol).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("sport-auswahl")
        let grenzen = sport.werte(sportart)
        let ergebnis = Sportrechnung.suche(stunden: viewModel.alleStunden, grenzen: grenzen, jetzt: Date(),
                                           koordinate: viewModel.abfrage.koordinate, kalender: kalender)
        if ergebnis.fenster.isEmpty {
            Text("Keine passende Zeit in den nächsten 3 Tagen\(ergebnis.hauptgrund.map { " (meist \($0.rawValue))" } ?? "").")
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("sport-keinFenster")
        }
        ForEach(ergebnis.fenster) { fenster in
            VStack(alignment: .leading, spacing: 2) {
                Text(zeitraum(fenster)).font(.headline)
                Text(werte(fenster)).font(.caption).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("sport-fenster")
        }
        Text("\(grenzen.dauer) Std. am Stück, \(grenzen.temperaturMin) bis \(grenzen.temperaturMax)°, Wind bis \(grenzen.windMax) km/h, Regen bis \(grenzen.regenMax) %. Ändern in den Einstellungen.")
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("kachel-sport")
    }

    private func zeitraum(_ f: Sportrechnung.Fenster) -> String {
        let tag = Zeitangaben().tag(f.beginn).capitalizedErsterBuchstabe
        return "\(tag), \(kalender.component(.hour, from: f.beginn))–\(kalender.component(.hour, from: f.ende)) Uhr"
    }

    private func werte(_ f: Sportrechnung.Fenster) -> String {
        let temperatur = Int(f.temperaturMin.rounded()) == Int(f.temperaturMax.rounded())
            ? Anzeige.temperatur(f.temperaturMin)
            : "\(Int(f.temperaturMin.rounded())) bis \(Anzeige.temperatur(f.temperaturMax))"
        return [temperatur, f.windMax.map { "Wind bis \(Anzeige.kmh($0))" }, f.regenMax.map { "Regen \($0) %" }]
            .compactMap { $0 }.joined(separator: ", ")
    }
}

private extension String {
    var capitalizedErsterBuchstabe: String { prefix(1).uppercased() + dropFirst() }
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
                        .accessibilityIdentifier("kacheln-standard")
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
