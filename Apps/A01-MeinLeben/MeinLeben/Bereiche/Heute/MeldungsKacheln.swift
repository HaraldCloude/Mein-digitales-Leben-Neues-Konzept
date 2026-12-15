// Mein Leben – Karten aus den Meldungen der Apps (Etappe ML1): Nachrichten, Gießen und Frost, Draußen trainieren.
// Alles wird nur angezeigt und nicht gespeichert; Antippen öffnet die meldende App.

import LifeConnect
import LifeDesign
import LifeTime
import SwiftUI

struct AppNachricht: Identifiable, Equatable {
    var app: AppKennung
    var mitteilung: Mitteilung

    var id: String { "\(app.nummer)-\(mitteilung.id)" }

    /// Gültige Mitteilungen aller Apps, neueste zuerst. Abgelaufene fallen hier weg, auch wenn die App länger nicht offen war.
    static func auswahl(_ meldungen: [Meldungen], jetzt: Date) -> [AppNachricht] {
        meldungen.flatMap { meldung in
            guard let app = AppKennung.mitNummer(meldung.appNummer) else { return [AppNachricht]() }
            return meldung.aufgeraeumt(jetzt: jetzt).mitteilungen.map { AppNachricht(app: app, mitteilung: $0) }
        }
        .sorted { ($1.mitteilung.erstelltAm, $0.mitteilung.titel) < ($0.mitteilung.erstelltAm, $1.mitteilung.titel) }
    }

    func untertitel(jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> String {
        guard let ende = mitteilung.gueltigBis else { return "\(app.name) · \(zeit.seit(mitteilung.erstelltAm, jetzt: jetzt))" }
        return "\(app.name) · \(zeit.gueltigBis(ende, jetzt: jetzt))"
    }
}

/// Öffnet eine App an einer Stelle; ist sie nicht installiert, erscheint ein Hinweis.
private struct AppSprung<Inhalt: View>: View {
    let app: AppKennung
    var ziel: Sprungziel?
    @ViewBuilder let inhalt: Inhalt
    @Environment(\.openURL) private var oeffnen
    @State private var nichtInstalliert = false

    var body: some View {
        Button {
            guard let adresse = ziel?.adresse ?? app.adresse else { return }
            oeffnen(adresse) { if !$0 { nichtInstalliert = true } }
        } label: {
            inhalt
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Öffnet \(app.name)")
        .alert("\(app.name) ist auf diesem Gerät nicht installiert.", isPresented: $nichtInstalliert) {
            Button("OK", role: .cancel) {}
        }
    }
}

extension View {
    /// Lädt beim Erscheinen und beim Zurückkehren in die App (ARCHITECTURE.md 3.1).
    func ladenBeimOeffnen(_ laden: @escaping () -> Void) -> some View { modifier(LadenBeimOeffnen(laden: laden)) }
}

private struct LadenBeimOeffnen: ViewModifier {
    let laden: () -> Void
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content.onAppear(perform: laden).onChange(of: phase) { if phase == .active { laden() } }
    }
}

private let ohneAustausch = "Das ist hier gerade nicht verfügbar, weil diese Version der App keinen Zugang zum Datenaustausch hat."

// MARK: - Nachrichten

struct NachrichtenKachel: View {
    let ablage: any Austauschablage
    @State private var nachrichten: [AppNachricht] = []
    @State private var stand = Date()
    private let hoechstens = 5

    var body: some View {
        LifeCard("Nachrichten", symbol: "bell.badge", farbe: LifeTheme.meinLeben.farbe) {
            if nachrichten.isEmpty {
                KachelHinweis(ablage.istVerfuegbar ? "Keine neuen Nachrichten. Hier stehen Meldungen deiner Apps, zum Beispiel Unwetterwarnungen aus Mein Wetter." : ohneAustausch)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(nachrichten.prefix(hoechstens)) { NachrichtZeile(nachricht: $0, stand: stand) }
                    if nachrichten.count > hoechstens {
                        Text("und \(nachrichten.count - hoechstens) weitere").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .ladenBeimOeffnen {
            stand = Date()
            nachrichten = AppNachricht.auswahl(ablage.lesenAlle(), jetzt: stand)
        }
    }
}

private struct NachrichtZeile: View {
    let nachricht: AppNachricht
    let stand: Date

    var body: some View {
        AppSprung(app: nachricht.app, ziel: nachricht.mitteilung.sprungziel) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: nachricht.app.thema.symbol).foregroundStyle(nachricht.app.thema.farbe).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(nachricht.mitteilung.titel).font(.callout.weight(.medium))
                    Text(nachricht.mitteilung.text).font(.callout)
                    Text(nachricht.untertitel(jetzt: stand)).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityIdentifier("nachricht-\(nachricht.mitteilung.titel)")
    }
}

/// Unwetterwarnungen bleiben sichtbar, auch wenn ein Profil weder Wetter noch Nachrichten zeigt (M01.01, Priorisierung).
struct WarnungsHinweis: View {
    let ablage: any Austauschablage
    @State private var warnungen: [AppNachricht] = []
    @State private var stand = Date()

    var body: some View {
        // Der Stapel bleibt auch ohne Warnung bestehen, damit neu geladen wird.
        VStack(alignment: .leading, spacing: 8) {
            ForEach(warnungen) { warnung in
                AppSprung(app: warnung.app, ziel: warnung.mitteilung.sprungziel) {
                    LifeNotice(.warnung, warnung.mitteilung.titel, nebentext: warnung.untertitel(jetzt: stand))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background.secondary, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
                }
                .accessibilityIdentifier("warnung-\(warnung.mitteilung.titel)")
            }
        }
        .ladenBeimOeffnen {
            stand = Date()
            warnungen = AppNachricht.auswahl(ablage.lesenAlle().filter { $0.appNummer == AppKennung.meinWetter.nummer }, jetzt: stand)
        }
    }
}

// MARK: - Gießen und Frost

struct GartenKachel: View {
    let ablage: any Austauschablage
    @State private var orte: [GartenKurzinfo] = []

    var body: some View {
        LifeCard(HeuteKarte.garten.titel, symbol: HeuteKarte.garten.symbol, farbe: LifeTheme.meinGarten.farbe) {
            if orte.isEmpty {
                KachelHinweis(ablage.istVerfuegbar ? "Keine aktuelle Gießempfehlung. Sie kommt aus Mein Wetter, sobald du dort das Wetter eines Garten-Ortes öffnest, und gilt einen Tag." : ohneAustausch)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(orte, id: \.ort) { ort in
                        AppSprung(app: .meinWetter) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ort.giessenLiter > 0 ? "\(ort.ort): \(ort.giessenLiter) Liter je m² gießen" : "\(ort.ort): nicht gießen")
                                    .font(.callout.weight(.medium))
                                Text(ort.begruendung).font(.callout)
                                if let frost = ort.frost { LifeNotice(.warnung, frost).font(.callout) }
                                Text(Zeitangaben().stand(ort.stand)).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .ladenBeimOeffnen {
            let jetzt = Date()
            orte = ablage.lesenAlle().flatMap { $0.aufgeraeumt(jetzt: jetzt).garten ?? [] }
        }
    }
}

// MARK: - Draußen trainieren

struct TrainingKachel: View {
    let ablage: any Austauschablage
    @State private var fenster: [Trainingsfenster] = []
    private let zeit = Zeitangaben()

    var body: some View {
        LifeCard(HeuteKarte.training.titel, symbol: HeuteKarte.training.symbol, farbe: LifeTheme.meinWetter.farbe) {
            if fenster.isEmpty {
                KachelHinweis(ablage.istVerfuegbar ? "Keine gute Zeit gemeldet. Die Zeiten kommen aus Mein Wetter, wenn du es öffnest." : ohneAustausch)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(fenster.prefix(4), id: \.self) { eintrag in
                        AppSprung(app: .meinWetter) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(eintrag.sportart).font(.callout.weight(.medium))
                                Text("\(zeit.tag(eintrag.beginn)), \(zeit.uhrzeit(eintrag.beginn)) bis \(zeit.uhrzeit(eintrag.ende)) Uhr · \(eintrag.ort)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .ladenBeimOeffnen {
            let jetzt = Date()
            fenster = ablage.lesenAlle().flatMap { $0.aufgeraeumt(jetzt: jetzt).trainingsfenster ?? [] }.sorted { $0.beginn < $1.beginn }
        }
    }
}
