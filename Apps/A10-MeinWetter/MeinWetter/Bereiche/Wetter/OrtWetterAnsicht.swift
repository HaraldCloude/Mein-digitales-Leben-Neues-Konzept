// Mein Wetter – Wetter eines Ortes: Warnhinweis, aktuelles Wetter, stündlich, 7 Tage.

import LifeConnect
import LifeDesign
import SwiftUI

struct OrtWetterAnsicht: View {
    @State var viewModel: WetterViewModel
    let istWohnort: Bool
    var rolle: OrtRolle? = nil
    let kacheln: KachelEinstellungen
    let dienste: AppDienste
    /// Nur beim Wohnort gesetzt: dorthin geht die Wetter-Kurzinfo für Mein Leben.
    var ablage: (any Austauschablage)? = nil
    @Environment(Navigation.self) private var navigation

    var body: some View {
        Group {
            switch viewModel.zustand {
            case .laedt:
                ProgressView("Wetter wird geladen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .fehler(let fehler):
                ContentUnavailableView {
                    Label("Kein Wetter für \(viewModel.ortName)", systemImage: "exclamationmark.icloud")
                } description: {
                    Text(WetterViewModel.hinweisText(fehler))
                } actions: {
                    Button("Erneut versuchen") { Task { await viewModel.aktualisieren(erzwingen: true) } }
                }
            case .bereit(let anzeige):
                WetterListe(viewModel: viewModel, anzeige: anzeige, istWohnort: istWohnort, rolle: rolle,
                            auswahl: kacheln.auswahl, dienste: dienste)
            }
        }
        .task {
            await viewModel.aktualisieren(erzwingen: false)
            if let ablage {
                Austausch.meldeWohnort(viewModel, ablage: ablage)
                // Trainingsfenster für Mein Sport (Etappe W7).
                Austausch.meldeTrainingsfenster(
                    Austausch.trainingsfenster(stunden: viewModel.alleStunden, ort: viewModel.ortName, koordinate: viewModel.abfrage.koordinate,
                                               sport: dienste.sport, jetzt: Date(), kalender: .current), ablage: ablage)
            }
        }
        // ⌘R (Mac, iPad mit Tastatur): sofort neu laden.
        .onChange(of: navigation.aktualisierung) {
            Task { await viewModel.aktualisieren(erzwingen: true) }
        }
    }
}

/// Kopf (Ort, Temperatur, Warnung) und darunter die Kacheln in der gewählten Reihenfolge.
/// iPhone: alles untereinander. iPad und Mac (ab etwa 700 Punkten Breite): rechts die 7 Tage,
/// links alles andere (NAVIGATION.md 4).
private struct WetterListe: View {
    let viewModel: WetterViewModel
    let anzeige: WetterAnzeige
    let istWohnort: Bool
    let rolle: OrtRolle?
    let auswahl: KachelAuswahl
    let dienste: AppDienste

    /// „Garten heute“ nur bei Orten mit der Rolle Garten (Etappe W3), Polarlicht nur im Norden (Etappe W13).
    private var kacheln: [WetterKachel] {
        auswahl.sichtbar.filter {
            switch $0 {
            case .garten: rolle == .garten
            case .polarlicht: Polarlichtrechnung.istVerfuegbar(viewModel.abfrage.koordinate)
            default: true
            }
        }
    }
    @State private var istBreit = false

    var body: some View {
        Group {
            if istBreit && auswahl.istSichtbar(.tage) {
                HStack(spacing: 0) {
                    List {
                        kopf
                        ForEach(kacheln.filter { $0 != .tage }) { KachelAnsicht(kachel: $0, viewModel: viewModel, dienste: dienste) }
                        quelle
                    }
                    List { KachelAnsicht(kachel: .tage, viewModel: viewModel, dienste: dienste) }
                }
            } else {
                List {
                    kopf
                    ForEach(kacheln) { KachelAnsicht(kachel: $0, viewModel: viewModel, dienste: dienste) }
                    quelle
                }
            }
        }
        .lifeBreite($istBreit)
        .refreshable { await viewModel.aktualisieren(erzwingen: true) }
    }

    @ViewBuilder private var kopf: some View {
        if let hinweis = anzeige.hinweis {
            Section {
                LifeNotice(.fehler, WetterViewModel.hinweisText(hinweis) + " Angezeigt wird der letzte Stand.")
                    .accessibilityIdentifier("hinweis")
            }
        }

        if let warnung = viewModel.warnungen.first {
            Section {
                NavigationLink {
                    WarnungDetailAnsicht(warnung: warnung, ortName: viewModel.ortName)
                } label: {
                    WarnHinweis(warnung: warnung, weitere: viewModel.warnungen.count - 1)
                }
            }
        }

        Section {
            AktuellKopf(viewModel: viewModel, anzeige: anzeige, istWohnort: istWohnort, rolle: rolle)
        }
    }

    private var quelle: some View {
        Section {
            Text(anzeige.vorhersage.quelle)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

/// Hinweis auf die schwerste aktive Warnung (LifeNotice: Orange, Warndreieck und Text).
struct WarnHinweis: View {
    let warnung: Warnung
    var weitere: Int = 0

    var body: some View {
        LifeNotice(.warnung, warnung.ueberschrift,
                   nebentext: weitere == 0 ? nil : weitere == 1 ? "und 1 weitere Warnung" : "und \(weitere) weitere Warnungen")
            .font(.subheadline.weight(.semibold))
            .accessibilityIdentifier("warnhinweis")
    }
}

private struct AktuellKopf: View {
    let viewModel: WetterViewModel
    let anzeige: WetterAnzeige
    let istWohnort: Bool
    let rolle: OrtRolle?

    var body: some View {
        let aktuell = anzeige.vorhersage.aktuell
        let heute = viewModel.heute
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                if viewModel.abfrage.kennung == nil {
                    Image(systemName: "location.fill").foregroundStyle(.blue).accessibilityHidden(true)
                } else if istWohnort {
                    Image(systemName: "house.fill").foregroundStyle(.blue).accessibilityHidden(true)
                } else if let rolle {
                    Image(systemName: rolle.symbolGefuellt).foregroundStyle(.blue).accessibilityHidden(true)
                }
                Text(viewModel.ortName)
                    .font(.title2.weight(.semibold))
                    .accessibilityIdentifier("ort-name")
            }
            WetterBild(symbol: aktuell.symbol)
                .font(.system(size: 56))
            Text(Anzeige.temperatur(aktuell.temperatur))
                .font(.system(size: 64, weight: .thin))
                .accessibilityIdentifier("ort-temperatur")
            Text("H: \(Anzeige.temperatur(heute?.hoechstwert))  T: \(Anzeige.temperatur(heute?.tiefstwert))")
                .foregroundStyle(.secondary)
            if let gefuehlt = viewModel.gefuehlteTemperatur,
               Int(gefuehlt.rounded()) != aktuell.temperatur.map({ Int($0.rounded()) }) {
                Text("Gefühlt \(Anzeige.temperatur(gefuehlt))")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("ort-gefuehlt")
            }
            // Jede Minute neu, damit „vor … Min.“ stimmt.
            TimelineView(.periodic(from: .now, by: 60)) { zeitpunkt in
                if let stand = viewModel.standText(jetzt: zeitpunkt.date) {
                    LifeStaleLabel(stand)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(viewModel.ortName)\(istWohnort ? ", Wohnort" : rolle.map { ", \($0.bezeichnung)" } ?? ""), "
            + "\(Anzeige.temperaturGesprochen(aktuell.temperatur)), "
            + (viewModel.gefuehlteTemperatur.map { "gefühlt \(Anzeige.temperaturGesprochen($0)), " } ?? "")
            + "\(aktuell.symbol.bezeichnung), Höchstwert \(Anzeige.temperaturGesprochen(heute?.hoechstwert)), "
            + "Tiefstwert \(Anzeige.temperaturGesprochen(heute?.tiefstwert)). \(viewModel.standText ?? "")"
        )
    }
}

struct StundenZelle: View {
    let stunde: Wetterstunde

    var body: some View {
        VStack(spacing: 6) {
            Text(stunde.zeit.formatted(.dateTime.hour()))
                .font(.caption)
                .foregroundStyle(.secondary)
            WetterBild(symbol: stunde.symbol)
                .font(.title3)
                .frame(height: 28)
            Text(Anzeige.temperatur(stunde.temperatur))
                .font(.callout.weight(.medium))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(stunde.zeit.formatted(.dateTime.hour())), \(Anzeige.temperaturGesprochen(stunde.temperatur)), \(stunde.symbol.bezeichnung)"
        )
    }
}

struct TagesZeile: View {
    let tag: Wettertag
    @Environment(\.calendar) private var kalender

    private var name: String {
        kalender.isDateInToday(tag.datum) ? "Heute" : tag.datum.formatted(.dateTime.weekday(.wide))
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { inhalt }
            VStack(alignment: .leading, spacing: 4) { inhalt }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(name), \(tag.symbol.bezeichnung), Höchstwert \(Anzeige.temperaturGesprochen(tag.hoechstwert)), "
            + "Tiefstwert \(Anzeige.temperaturGesprochen(tag.tiefstwert))"
            + (tag.regenwahrscheinlichkeit.map { ", Regenwahrscheinlichkeit \($0) Prozent" } ?? "")
        )
    }

    @ViewBuilder private var inhalt: some View {
        Text(name)
            .frame(minWidth: 90, alignment: .leading)
        WetterBild(symbol: tag.symbol)
            .frame(width: 32)
        if let regen = tag.regenwahrscheinlichkeit, regen >= 20 {
            Text("\(regen) %")
                .font(.caption)
                .foregroundStyle(.blue)
        }
        Spacer(minLength: 8)
        Text("\(Anzeige.temperatur(tag.tiefstwert)) / \(Anzeige.temperatur(tag.hoechstwert))")
            .monospacedDigit()
    }
}
