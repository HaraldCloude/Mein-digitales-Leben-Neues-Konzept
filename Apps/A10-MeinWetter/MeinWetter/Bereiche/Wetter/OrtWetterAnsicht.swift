// Mein Wetter – Wetter eines Ortes: Warnhinweis, aktuelles Wetter, stündlich, 7 Tage.

import LifeConnect
import SwiftUI

struct OrtWetterAnsicht: View {
    @State var viewModel: WetterViewModel
    let istWohnort: Bool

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
                WetterListe(viewModel: viewModel, anzeige: anzeige, istWohnort: istWohnort)
            }
        }
        .task { await viewModel.aktualisieren(erzwingen: false) }
    }
}

private struct WetterListe: View {
    let viewModel: WetterViewModel
    let anzeige: WetterAnzeige
    let istWohnort: Bool

    var body: some View {
        List {
            if let hinweis = anzeige.hinweis {
                Section {
                    Label(WetterViewModel.hinweisText(hinweis) + " Angezeigt wird der letzte Stand.",
                          systemImage: "wifi.exclamationmark")
                        .foregroundStyle(.red)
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
                AktuellKopf(viewModel: viewModel, anzeige: anzeige, istWohnort: istWohnort)
            }

            Section("Stündlich") {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 20) {
                        ForEach(viewModel.stunden, id: \.zeit) { StundenZelle(stunde: $0) }
                    }
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.hidden)
            }

            Section("7 Tage") {
                ForEach(viewModel.tage) { TagesZeile(tag: $0) }
            }

            Section {
                Text(anzeige.vorhersage.quelle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .refreshable { await viewModel.aktualisieren(erzwingen: true) }
    }
}

/// Hinweis auf die schwerste aktive Warnung (DESIGN.md 2.3: Orange, Warndreieck und Text).
struct WarnHinweis: View {
    let warnung: Warnung
    var weitere: Int = 0

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(warnung.ueberschrift).font(.subheadline.weight(.semibold))
                if weitere > 0 {
                    Text(weitere == 1 ? "und 1 weitere Warnung" : "und \(weitere) weitere Warnungen")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
        .accessibilityIdentifier("warnhinweis")
    }
}

private struct AktuellKopf: View {
    let viewModel: WetterViewModel
    let anzeige: WetterAnzeige
    let istWohnort: Bool

    var body: some View {
        let aktuell = anzeige.vorhersage.aktuell
        let heute = viewModel.heute
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                if viewModel.abfrage.kennung == nil {
                    Image(systemName: "location.fill").foregroundStyle(.blue).accessibilityHidden(true)
                } else if istWohnort {
                    Image(systemName: "house.fill").foregroundStyle(.blue).accessibilityHidden(true)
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
            if let stand = viewModel.standText {
                Text(stand)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("stand")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(viewModel.ortName)\(istWohnort ? ", Wohnort" : ""), \(Anzeige.temperaturGesprochen(aktuell.temperatur)), "
            + "\(aktuell.symbol.bezeichnung), Höchstwert \(Anzeige.temperaturGesprochen(heute?.hoechstwert)), "
            + "Tiefstwert \(Anzeige.temperaturGesprochen(heute?.tiefstwert)). \(viewModel.standText ?? "")"
        )
    }
}

private struct StundenZelle: View {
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

private struct TagesZeile: View {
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
