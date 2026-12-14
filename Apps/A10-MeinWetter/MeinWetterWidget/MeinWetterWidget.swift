// Mein Wetter – Widget „Wetter am Wohnort“ (Mein Wetter 2.0, Etappe W7, Konzept Bereich 12).
// Das Widget lädt selbst nichts aus dem Internet. Es zeigt die Wetter-Kurzinfo, die die App beim
// Öffnen in die Austauschablage der App-Gruppe schreibt (dieselbe Datei, die Mein Leben liest).
// Ohne App-Gruppe (Mac, oder ohne Team in Xcode) zeigt es einen Hinweis.

import LifeConnect
import SwiftUI
import WidgetKit

struct WetterEintrag: TimelineEntry {
    let date: Date
    let wetter: WetterKurzinfo?
    let ablageVerfuegbar: Bool

    static let beispiel = WetterEintrag(
        date: Date(),
        wetter: WetterKurzinfo(ort: "Musterstadt", temperatur: 7, symbol: .teilsBewoelktTag, hoechstwert: 9, tiefstwert: 2,
                               warnung: nil, stand: Date()),
        ablageVerfuegbar: true)
}

struct WetterZeitleiste: TimelineProvider {
    func placeholder(in context: Context) -> WetterEintrag { .beispiel }

    func getSnapshot(in context: Context, completion: @escaping (WetterEintrag) -> Void) {
        completion(context.isPreview ? .beispiel : Self.lesen())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WetterEintrag>) -> Void) {
        // Die App meldet neue Werte selbst (WidgetCenter); zusätzlich jede Stunde neu lesen.
        completion(Timeline(entries: [Self.lesen()], policy: .after(Date().addingTimeInterval(3600))))
    }

    static func lesen() -> WetterEintrag {
        let ablage = OrdnerAblage.appGruppe()
        let wetter = ablage.lesenAlle().first { $0.appNummer == AppKennung.meinWetter.nummer }?.wetter
        return WetterEintrag(date: Date(), wetter: wetter, ablageVerfuegbar: ablage.istVerfuegbar)
    }
}

struct WetterWidgetAnsicht: View {
    let eintrag: WetterEintrag
    @Environment(\.widgetFamily) private var familie

    var body: some View {
        if let w = eintrag.wetter {
            switch familie {
            #if os(iOS)
            case .accessoryInline:
                Text("\(w.ort) \(grad(w.temperatur))")
            case .accessoryRectangular:
                VStack(alignment: .leading) {
                    Text(w.ort).font(.headline)
                    Label(grad(w.temperatur), systemImage: WidgetSymbol.name(w.symbol))
                    Text("\(grad(w.hoechstwert)) / \(grad(w.tiefstwert))")
                }
            #endif
            default:
                VStack(alignment: .leading, spacing: 4) {
                    Text(w.ort).font(.headline).lineLimit(1)
                    HStack {
                        WidgetSymbol(symbol: w.symbol).font(.title)
                        Text(grad(w.temperatur)).font(.system(size: 38, weight: .light)).monospacedDigit()
                    }
                    Text("H \(grad(w.hoechstwert))  T \(grad(w.tiefstwert))").font(.caption).monospacedDigit()
                    if let warnung = w.warnung {
                        Label(warnung, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption2).foregroundStyle(.orange).lineLimit(2)
                    } else if familie != .systemSmall {
                        Text(w.symbol.bezeichnung).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Text("Stand \(w.stand.formatted(date: .omitted, time: .shortened))").font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            Text(eintrag.ablageVerfuegbar ? "Öffne Mein Wetter einmal, dann erscheint hier das Wetter am Wohnort."
                                          : "Das Widget braucht die App-Gruppe (Team in Xcode).")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func grad(_ wert: Double?) -> String { wert.map { "\(Int($0.rounded()))°" } ?? "–" }
}

/// Wettersymbol in festen Farben wie in der App (dort `WetterBild`).
struct WidgetSymbol: View {
    let symbol: Wettersymbol

    static func name(_ s: Wettersymbol) -> String {
        switch s {
        case .klarTag: "sun.max.fill"
        case .klarNacht: "moon.stars.fill"
        case .teilsBewoelktTag: "cloud.sun.fill"
        case .teilsBewoelktNacht: "cloud.moon.fill"
        case .bewoelkt: "cloud.fill"
        case .nebel: "cloud.fog.fill"
        case .wind: "wind"
        case .regen: "cloud.rain.fill"
        case .schneeregen: "cloud.sleet.fill"
        case .schnee: "cloud.snow.fill"
        case .hagel: "cloud.hail.fill"
        case .gewitter: "cloud.bolt.rain.fill"
        case .unbekannt: "questionmark.circle"
        }
    }

    var body: some View {
        let (a, b): (Color, Color) = switch symbol {
        case .klarTag: (.yellow, .yellow)
        case .klarNacht: (.indigo, .yellow)
        case .teilsBewoelktTag: (.gray, .yellow)
        case .teilsBewoelktNacht: (.gray, .indigo)
        case .regen: (.gray, .blue)
        case .schneeregen, .schnee, .hagel: (.gray, .cyan)
        case .gewitter: (.gray, .yellow)
        default: (.gray, .gray)
        }
        Image(systemName: Self.name(symbol)).symbolRenderingMode(.palette).foregroundStyle(a, b)
    }
}

struct WohnortWidget: Widget {
    static let art = "WohnortWetter"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.art, provider: WetterZeitleiste()) { eintrag in
            WetterWidgetAnsicht(eintrag: eintrag)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "meinwetter://wetter"))
        }
        .configurationDisplayName("Wetter am Wohnort")
        .description("Temperatur, Höchst- und Tiefstwert und Warnung am Wohnort.")
        .supportedFamilies(Self.familien)
    }

    #if os(iOS)
    static let familien: [WidgetFamily] = [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline]
    #else
    static let familien: [WidgetFamily] = [.systemSmall, .systemMedium]
    #endif

}

@main
struct MeinWetterWidgets: WidgetBundle {
    var body: some Widget { WohnortWidget() }
}
