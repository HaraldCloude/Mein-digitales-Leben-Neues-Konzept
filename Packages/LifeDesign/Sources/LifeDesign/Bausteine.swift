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
                .foregroundStyle(farbe)
                .accessibilityAddTraits(.isHeader)
            inhalt
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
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

    public init(name: String, thema: LifeTheme, verfuegbar: Bool = true) {
        self.name = name
        self.thema = thema
        self.verfuegbar = verfuegbar
    }

    public var body: some View {
        VStack(spacing: 6) {
            Image(systemName: thema.symbol)
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: LifeMass.symbolGroesse, height: LifeMass.symbolGroesse)
                .background(thema.farbe.gradient, in: .rect(cornerRadius: LifeMass.symbolRadius, style: .continuous))
            Text(name)
                .font(.caption)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if !verfuegbar {
                Text("noch nicht verfügbar")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(verfuegbar ? 1 : 0.4)
        .frame(maxWidth: .infinity)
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
