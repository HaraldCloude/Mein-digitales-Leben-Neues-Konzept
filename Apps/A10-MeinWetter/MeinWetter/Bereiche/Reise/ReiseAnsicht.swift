// Mein Wetter – Reisewetter (Mein Wetter 2.0, Etappe W6, Konzept Bereich 6).
// Reiseziel weltweit und Zeitraum; Vorhersage bis 16 Tage, danach Durchschnitt der letzten drei Jahre (Open-Meteo).
// Das letzte Reiseziel bleibt auf diesem Gerät gespeichert (Einstellungen), bis Meine Reisen die Ziele liefert.

import LifeConnect
import Observation
import SwiftUI

@MainActor
@Observable
final class ReiseEinstellungen {
    static let schluessel = "reiseziel"
    @ObservationIgnored private let speicher: UserDefaults

    struct Reise: Codable, Equatable {
        var name: String
        var zusatz: String?
        var breitengrad: Double
        var laengengrad: Double
        var von: Date
        var bis: Date

        var koordinate: Koordinate { Koordinate(breitengrad: breitengrad, laengengrad: laengengrad) }
    }

    struct Wegziel: Codable, Equatable {
        var name: String
        var breitengrad: Double
        var laengengrad: Double
        var koordinate: Koordinate { Koordinate(breitengrad: breitengrad, laengengrad: laengengrad) }
    }

    struct RoutenWahl: Codable, Equatable {
        var start: Wegziel?
        var ziel: Wegziel?
        var mittel: Verkehrsmittel = .auto
    }

    static let routenSchluessel = "routenwahl"

    var reise: Reise? { didSet { sichern() } }
    var route: RoutenWahl {
        didSet { speicher.set(try? JSONEncoder().encode(route), forKey: Self.routenSchluessel) }
    }

    init(speicher: UserDefaults) {
        self.speicher = speicher
        reise = speicher.data(forKey: Self.schluessel).flatMap { try? JSONDecoder().decode(Reise.self, from: $0) }
        route = speicher.data(forKey: Self.routenSchluessel).flatMap { try? JSONDecoder().decode(RoutenWahl.self, from: $0) }
            ?? RoutenWahl()
    }

    private func sichern() {
        if let reise, let daten = try? JSONEncoder().encode(reise) {
            speicher.set(daten, forKey: Self.schluessel)
        } else {
            speicher.removeObject(forKey: Self.schluessel)
        }
    }
}

struct ReiseAnsicht: View {
    let dienste: AppDienste
    @Bindable var einstellungen: ReiseEinstellungen
    @Environment(\.calendar) private var kalender
    @Environment(\.dismiss) private var schliessen
    @State private var suchtZiel = false
    @State private var ergebnis: Result<[Reisetag], UmweltDienst.Fehler>?
    @State private var art = 0

    /// Höchstens 60 Tage, damit die Abfrage klein bleibt.
    static let hoechstTage = 60

    var body: some View {
        VStack(spacing: 0) {
            Picker("Art", selection: $art) {
                Text("Reise").tag(0)
                Text("Route").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 6)
            .accessibilityIdentifier("reise-art")
            if art == 0 {
                reiseForm
            } else {
                RoutenAnsicht(dienste: dienste, einstellungen: einstellungen)
            }
        }
        .navigationTitle(art == 0 ? "Reisewetter" : "Routenwetter")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Fertig") { schliessen() }.accessibilityIdentifier("reise-fertig")
            }
        }
    }

    private var reiseForm: some View {
        Form {
            Section("Reise") {
                Button { suchtZiel = true } label: {
                    LabeledContent("Ziel") {
                        Text(einstellungen.reise?.name ?? "Ziel wählen").foregroundStyle(einstellungen.reise == nil ? .secondary : .primary)
                    }
                }
                .accessibilityIdentifier("reise-ziel")
                if let reise = einstellungen.reise {
                    DatePicker("Von", selection: Binding(get: { reise.von }, set: { neu in
                        var r = reise
                        r.von = neu
                        if r.bis < neu { r.bis = neu }
                        r.bis = min(r.bis, kalender.date(byAdding: .day, value: Self.hoechstTage - 1, to: neu)!)
                        einstellungen.reise = r
                    }), displayedComponents: .date)
                    .accessibilityIdentifier("reise-von")
                    DatePicker("Bis", selection: Binding(get: { reise.bis }, set: { neu in
                        var r = reise
                        r.bis = neu
                        einstellungen.reise = r
                    }), in: reise.von...kalender.date(byAdding: .day, value: Self.hoechstTage - 1, to: reise.von)!, displayedComponents: .date)
                    .accessibilityIdentifier("reise-bis")
                }
            }
            if let reise = einstellungen.reise {
                Section {
                    switch ergebnis {
                    case nil:
                        ProgressView()
                    case .failure(let fehler):
                        UmweltHinweis(fehler: fehler)
                    case .success(let tage):
                        ForEach(tage) { tag in ReisetagZeile(tag: tag, kalender: kalender) }
                    }
                } header: {
                    Text("Wetter in \(reise.name)")
                } footer: {
                    Text("Vorhersage bis 16 Tage im Voraus. Für spätere Tage: Durchschnitt derselben Tage der letzten drei Jahre, keine Vorhersage. Quelle: \(OpenMeteoReiseAnbieter.quelle).")
                }
                .task(id: reise) { await laden(reise) }
            } else {
                Text("Wähle ein Reiseziel, auch außerhalb Deutschlands.").foregroundStyle(.secondary)
            }
        }
        .sheet(isPresented: $suchtZiel) {
            OrtSucheAnsicht(ortssuche: dienste.ortssuche, titel: "Reiseziel wählen") { treffer in
                let heute = kalender.startOfDay(for: Date())
                let alt = einstellungen.reise
                einstellungen.reise = ReiseEinstellungen.Reise(
                    name: treffer.name, zusatz: treffer.zusatz,
                    breitengrad: treffer.koordinate.breitengrad, laengengrad: treffer.koordinate.laengengrad,
                    von: alt?.von ?? kalender.date(byAdding: .day, value: 7, to: heute)!,
                    bis: alt?.bis ?? kalender.date(byAdding: .day, value: 13, to: heute)!)
                suchtZiel = false
            }
        }
    }

    private func laden(_ reise: ReiseEinstellungen.Reise) async {
        ergebnis = nil
        do {
            let tage = try await dienste.umwelt.reisewetter(fuer: reise.koordinate, von: reise.von, bis: reise.bis, kalender: kalender)
            ergebnis = .success(tage)
            // Für Meine Reisen (Etappe W7).
            Austausch.meldeReise(Austausch.reiseKurzinfo(ziel: reise.name, von: reise.von, bis: reise.bis, tage: tage, jetzt: Date()),
                                 ablage: dienste.ablage)
        } catch {
            ergebnis = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar))
        }
    }
}

private struct ReisetagZeile: View {
    let tag: Reisetag
    let kalender: Calendar

    private var datum: String {
        guard let d = OpenMeteoReiseAnbieter.datum(tag.tag, kalender: kalender) else { return tag.tag }
        return d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(Locale(identifier: "de_DE")))
    }

    private var artText: String {
        switch tag.art {
        case .vorhersage: "Vorhersage"
        case .durchschnitt(let jahre): jahre > 0 ? "Durchschnitt aus \(jahre) Jahren" : "keine Werte"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            if let symbol = tag.symbol {
                WetterBild(symbol: symbol).frame(width: 30)
            } else {
                Image(systemName: "chart.bar").foregroundStyle(.secondary).frame(width: 30)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(datum)
                Text(artText).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Anzeige.temperatur(tag.hoechst)) / \(Anzeige.temperatur(tag.tiefst))").monospacedDigit()
                Text(regenText).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(datum), \(artText): \(tag.symbol?.bezeichnung ?? ""), höchstens \(Anzeige.temperaturGesprochen(tag.hoechst)), "
                            + "tiefstens \(Anzeige.temperaturGesprochen(tag.tiefst)), \(regenText)")
        .accessibilityIdentifier("reisetag")
    }

    private var regenText: String {
        var teile: [String] = []
        if let regen = tag.regen { teile.append(Anzeige.millimeter(regen)) }
        if let p = tag.regenwahrscheinlichkeit { teile.append("\(p) %") }
        return teile.isEmpty ? "–" : "Regen " + teile.joined(separator: ", ")
    }
}
