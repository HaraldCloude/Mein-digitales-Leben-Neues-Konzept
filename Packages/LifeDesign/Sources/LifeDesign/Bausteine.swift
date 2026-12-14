// LifeDesign – gemeinsame Bausteine (DESIGN.md 7), Phase P11.

import SwiftUI

// MARK: - Karte

/// Abgerundete Fläche mit Überschrift (Symbol und Text in Erkennungsfarbe) und Inhalt.
public struct LifeCard<Inhalt: View>: View {
    let titel: String
    let symbol: String
    let farbe: Color
    let inhalt: Inhalt

    public init(_ titel: String, symbol: String, farbe: Color, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.symbol = symbol
        self.farbe = farbe
        self.inhalt = inhalt()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(titel, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .lifeLesbar(farbe)                       // Erkennungsfarbe, aber lesbar (P13, D084)
                .accessibilityAddTraits(.isHeader)
            inhalt
        }
        .padding()
        // Im Raster (iPad, Mac) füllt die Karte die Höhe der Zeile, damit Karten nebeneinander gleich hoch sind.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.background.secondary, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("kachel-\(titel)")
    }
}

// MARK: - App-Symbol

/// Weißes SF Symbol auf Fläche in Erkennungsfarbe, Name darunter. Blass mit „noch nicht verfügbar“, wenn nicht gebaut.
public struct LifeAppIcon: View {
    let name: String
    let thema: LifeTheme
    let verfuegbar: Bool
    let groesse: CGFloat

    /// - Parameter groesse: Kantenlänge der Fläche; auf iPad und Mac im Bereich „Apps“ größer.
    public init(name: String, thema: LifeTheme, verfuegbar: Bool = true, groesse: CGFloat = LifeMass.symbolGroesse) {
        self.name = name
        self.thema = thema
        self.verfuegbar = verfuegbar
        self.groesse = groesse
    }

    public var body: some View {
        VStack(spacing: 6) {
            Image(systemName: thema.symbol)
                .font(.system(size: groesse * 0.45))
                .foregroundStyle(.white)
                .frame(width: groesse, height: groesse)
                .background(thema.farbe.gradient, in: .rect(cornerRadius: groesse * LifeMass.symbolRadius / LifeMass.symbolGroesse,
                                                             style: .continuous))
                // Blass nur die Fläche: Schrift bleibt voll lesbar (Kontrast, Phase P13).
                .saturation(verfuegbar ? 1 : 0)
                .opacity(verfuegbar ? 1 : 0.45)
            Text(name)
                .font(.caption)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)   // große Schrift: umbrechen statt abschneiden
            if !verfuegbar {
                Text("noch nicht verfügbar")
                    .font(.caption2)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Knopf-Stil für App-Symbole: zeigt den Inhalt unverändert, auch wenn der Knopf gesperrt ist.
/// Der übliche Stil macht gesperrte Knöpfe blass – dann wäre die Schrift zu schwach (Phase P13).
public struct LifeSymbolKnopfStil: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

// MARK: - Zeile

/// Text links, Nebentext rechts, optional Farbpunkt der meldenden App.
public struct LifeRow: View {
    let text: String
    let nebentext: String?
    let punkt: Color?

    public init(_ text: String, nebentext: String? = nil, punkt: Color? = nil) {
        self.text = text
        self.nebentext = nebentext
        self.punkt = punkt
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if let punkt {
                Circle().fill(punkt).frame(width: 8, height: 8).accessibilityHidden(true)
            }
            Text(text)
            Spacer(minLength: 8)
            if let nebentext {
                Text(nebentext)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Hinweis

/// Warnung, Fehler oder Erledigt (DESIGN.md 2.3): immer Symbol und Text, nie nur Farbe.
public struct LifeNotice: View {
    public enum Art: Sendable, CaseIterable {
        case warnung, fehler, erledigt, info

        public var symbol: String {
            switch self {
            case .warnung: "exclamationmark.triangle.fill"
            case .fehler: "xmark.octagon.fill"
            case .erledigt: "checkmark.circle.fill"
            case .info: "info.circle.fill"
            }
        }

        public var farbe: Color {
            switch self {
            case .warnung: .orange
            case .fehler: .red
            case .erledigt: .green
            case .info: .secondary
            }
        }
    }

    let art: Art
    let text: String
    let nebentext: String?

    public init(_ art: Art, _ text: String, nebentext: String? = nil) {
        self.art = art
        self.text = text
        self.nebentext = nebentext
    }

    public var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(text)
                if let nebentext {
                    Text(nebentext).font(.caption).foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: art.symbol).foregroundStyle(art.farbe)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Stand-Anzeige

/// „Stand: …“ in Nebentext-Farbe. Den Text liefert die App (z. B. aus LifeTime).
public struct LifeStaleLabel: View {
    let text: String

    public init(_ text: String) { self.text = text }

    public var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("stand")
    }
}

// MARK: - Leer-Anzeige

/// Symbol, Titel und kurzer Text, optional eine Schaltfläche (Apple `ContentUnavailableView`).
public struct LifeEmptyState<Aktionen: View>: View {
    let titel: String
    let symbol: String
    let text: String?
    let aktionen: Aktionen

    public init(_ titel: String, symbol: String, text: String? = nil, @ViewBuilder aktionen: () -> Aktionen) {
        self.titel = titel
        self.symbol = symbol
        self.text = text
        self.aktionen = aktionen()
    }

    public var body: some View {
        ContentUnavailableView {
            Label(titel, systemImage: symbol)
        } description: {
            if let text { Text(text) }
        } actions: {
            aktionen
        }
    }
}

extension LifeEmptyState where Aktionen == EmptyView {
    public init(_ titel: String, symbol: String, text: String? = nil) {
        self.init(titel, symbol: symbol, text: text) { EmptyView() }
    }
}

// MARK: - Breite (iPad, Mac)

extension View {
    /// Meldet, ob die Ansicht breit genug für zwei Spalten ist (iPad, Mac; nicht iPhone hochkant).
    /// Gemessen wird die tatsächliche Breite, damit es auch bei geteiltem Bildschirm und kleinen Fenstern passt.
    public func lifeBreite(_ istBreit: Binding<Bool>, ab grenze: CGFloat = LifeMass.zweiSpaltenAb) -> some View {
        onGeometryChange(for: Bool.self) { $0.size.width >= grenze } action: { istBreit.wrappedValue = $0 }
    }
}

// MARK: - Seitenleiste (iPad)

extension View {
    /// iPad: Bereiche von Anfang an als Seitenleiste zeigen statt als Leiste oben (NAVIGATION.md 1, D016).
    /// iPhone (Tab-Leiste unten) und Mac (immer Seitenleiste) bleiben unverändert.
    @ViewBuilder public func lifeSeitenleiste() -> some View {
        #if os(iOS)
        defaultAdaptableTabBarPlacement(.sidebar)
        #else
        self
        #endif
    }
}
