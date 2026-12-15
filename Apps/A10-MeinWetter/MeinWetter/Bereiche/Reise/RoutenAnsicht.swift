// Mein Wetter – Routenwetter (Mein Wetter 2.0, Etappe W6, Konzept Bereich 6, Antwort R1: Auto, Fahrrad, zu Fuß).

import LifeConnect
import MapKit
import SwiftUI

struct RoutenAnsicht: View {
    let dienste: AppDienste
    @Bindable var einstellungen: ReiseEinstellungen
    @Environment(\.calendar) private var kalender
    @State private var abfahrt = Date()
    @State private var sucht: Suche?
    @State private var ergebnis: Result<Routenwetter, RoutenDienst.Fehler>?
    @State private var rechnet = false

    enum Suche: String, Identifiable {
        case start, ziel
        var id: String { rawValue }
    }

    private var wahl: ReiseEinstellungen.RoutenWahl { einstellungen.route }

    var body: some View {
        Form {
            Section("Route") {
                wahlKnopf("Start", wert: wahl.start?.name, art: .start)
                wahlKnopf("Ziel", wert: wahl.ziel?.name, art: .ziel)
                Picker("Unterwegs mit", selection: $einstellungen.route.mittel) {
                    ForEach(Verkehrsmittel.allCases) { Label($0.name, systemImage: $0.symbol).tag($0) }
                }
                .accessibilityIdentifier("route-mittel")
                DatePicker("Abfahrt", selection: $abfahrt, in: Date().addingTimeInterval(-3600)...Date().addingTimeInterval(8 * 86_400))
                    .accessibilityIdentifier("route-abfahrt")
                Button {
                    Task { await rechnen() }
                } label: {
                    HStack {
                        Text("Wetter entlang der Route zeigen")
                        if rechnet { Spacer(); ProgressView() }
                    }
                }
                .disabled(wahl.start == nil || wahl.ziel == nil || rechnet)
                .accessibilityIdentifier("route-rechnen")
            }
            switch ergebnis {
            case nil:
                EmptyView()
            case .failure(let fehler):
                Section { Text(Self.text(fehler)).foregroundStyle(.secondary) }
            case .success(let wetter):
                ergebnisAbschnitte(wetter)
            }
        }
        .sheet(item: $sucht) { art in
            OrtSucheAnsicht(ortssuche: dienste.ortssuche, titel: art == .start ? "Start wählen" : "Ziel wählen") { treffer in
                let ziel = ReiseEinstellungen.Wegziel(name: treffer.name, breitengrad: treffer.koordinate.breitengrad,
                                                      laengengrad: treffer.koordinate.laengengrad)
                if art == .start { einstellungen.route.start = ziel } else { einstellungen.route.ziel = ziel }
                ergebnis = nil
                sucht = nil
            }
        }
        .onChange(of: einstellungen.route.mittel) { ergebnis = nil }
    }

    private func wahlKnopf(_ titel: String, wert: String?, art: Suche) -> some View {
        Button { sucht = art } label: {
            LabeledContent(titel) {
                Text(wert ?? "wählen").foregroundStyle(wert == nil ? .secondary : .primary)
            }
        }
        .accessibilityIdentifier("route-\(art.rawValue)")
    }

    @ViewBuilder private func ergebnisAbschnitte(_ wetter: Routenwetter) -> some View {
        Section {
            Map(interactionModes: [.pan, .zoom]) {
                MapPolyline(coordinates: wetter.route.linie.map { CLLocationCoordinate2D(latitude: $0.breitengrad, longitude: $0.laengengrad) })
                    .stroke(.blue, lineWidth: 4)
                ForEach(wetter.halte) { halt in
                    Annotation("", coordinate: CLLocationCoordinate2D(latitude: halt.punkt.koordinate.breitengrad,
                                                                     longitude: halt.punkt.koordinate.laengengrad)) {
                        if let stunde = halt.stunde {
                            WetterBild(symbol: stunde.symbol).font(.title3)
                                .padding(4).background(.background, in: Circle())
                        }
                    }
                }
            }
            .frame(height: 220)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Karte der Route mit Wettersymbolen")
            .accessibilityIdentifier("route-karte")
            ForEach(wetter.hinweise, id: \.self) { hinweis in
                Label(hinweis, systemImage: hinweis.hasPrefix("Unterwegs kein") ? "checkmark.circle" : "exclamationmark.triangle")
                    .accessibilityIdentifier("route-hinweis")
            }
        } header: {
            Text("\(Anzeige.kilometer(wetter.route.laenge)), etwa \(Anzeige.dauer(wetter.route.dauer))")
        }
        Section {
            ForEach(wetter.halte) { halt in HaltZeile(halt: halt, istZiel: halt.id == wetter.halte.last?.id) }
        } header: {
            Text("Unterwegs")
        } footer: {
            Text("Ankunftszeiten nach Apple Karten ohne Pausen und Verkehr. Wetter: \(wetterQuelle). Route: Apple Karten.")
        }
    }

    private var wetterQuelle: String { "Deutscher Wetterdienst über Bright Sky, ohne nahe Station Open-Meteo" }

    private func rechnen() async {
        guard let start = wahl.start, let ziel = wahl.ziel else { return }
        rechnet = true
        defer { rechnet = false }
        do {
            ergebnis = .success(try await dienste.route.routenwetter(von: start.koordinate, nach: ziel.koordinate, mit: wahl.mittel,
                                                                    abfahrt: abfahrt, kalender: kalender))
        } catch {
            ergebnis = .failure(error as? RoutenDienst.Fehler ?? .route(.keineRoute))
        }
    }

    static func text(_ fehler: RoutenDienst.Fehler) -> String {
        switch fehler {
        case .abgeschaltet: "Das Routenwetter ist in den Einstellungen ausgeschaltet."
        case .route(.keineRoute): "Für diese Strecke und dieses Verkehrsmittel hat Apple Karten keine Route gefunden."
        case .route(.keineVerbindung): "Für die Route wird eine Internetverbindung gebraucht."
        case .wetter(let f): "Wetter entlang der Route gerade nicht abrufbar: \(WetterViewModel.hinweisText(f))"
        case .zuWeitInDerZukunft: "Die Vorhersage reicht nur etwa eine Woche weit. Wähle eine frühere Abfahrt."
        }
    }
}

private struct HaltZeile: View {
    let halt: Routenwetter.Halt
    let istZiel: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(halt.ankunft.formatted(date: .omitted, time: .shortened)).monospacedDigit().font(.headline)
                Text(halt.punkt.strecke == 0 ? "Start" : istZiel ? "Ziel" : "nach \(Anzeige.kilometer(halt.punkt.strecke))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 90, alignment: .leading)
            if let stunde = halt.stunde {
                WetterBild(symbol: stunde.symbol).font(.title3).frame(width: 30)
                Text(Anzeige.temperatur(stunde.temperatur)).monospacedDigit()
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if let p = stunde.regenwahrscheinlichkeit { Text("Regen \(p) %").font(.caption) }
                    if let wind = stunde.details?.windgeschwindigkeit {
                        Text("Wind \(Int(wind.rounded())) km/h").font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("keine Vorhersage").foregroundStyle(.secondary)
                Spacer()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("route-halt")
    }
}
