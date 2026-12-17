// Mein Garten – Bereich „Garten“: eine Karte je Garten, Suche über Beete und Bereiche (Modulkonzept M02.01), Etappe MG4.

import LifeDesign
import SwiftData
import SwiftUI

struct GaertenAnsicht: View {
    @Query private var alle: [Garten]
    @Query private var beete: [Beet]
    @Query private var bereiche: [Gartenbereich]
    @State private var suchtext = ""
    @State private var neu = false

    private var gaerten: [Garten] { alle.filter { !$0.archiviert }.nachFavorit() }
    private var sucht: Bool { !suchtext.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            Group {
                if alle.isEmpty {
                    LifeEmptyState("Noch kein Garten", symbol: "map",
                                   text: "Lege deinen Garten an, dann kommen Bereiche und Beete dazu. Auch Balkon und Terrasse passen hierher.") {
                        Button("Garten anlegen") { neu = true }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("garten-anlegen-leer")
                    }
                } else if sucht {
                    suchergebnis
                } else if gaerten.isEmpty {
                    LifeEmptyState("Alle Gärten sind im Archiv", symbol: "archivebox",
                                   text: "Über das Menü oben kannst du das Archiv öffnen.")
                } else {
                    karten
                }
            }
            .navigationTitle("Garten")
            .searchable(text: $suchtext, prompt: "Garten, Bereich oder Beet")
            .gartenZiele()
            .toolbar {
                ToolbarItem {
                    Menu {
                        NavigationLink(value: Ziel.anbau) { Label("Gemüse anbauen", systemImage: "calendar") }.accessibilityIdentifier("anbau-oeffnen")
                        NavigationLink(value: Ziel.stauden) { Label("Stauden", systemImage: "camera.macro") }.accessibilityIdentifier("stauden-oeffnen")
                        NavigationLink(value: Ziel.wasserBoden) { Label("Wasser, Boden, Kompost", systemImage: "drop") }.accessibilityIdentifier("boden-oeffnen")
                        NavigationLink(value: Ziel.gesundheit) { Label("Pflanzengesundheit", systemImage: "cross.case") }.accessibilityIdentifier("gesundheit-oeffnen")
                        NavigationLink(value: Ziel.tagebuch) { Label("Gartentagebuch", systemImage: "book.closed") }.accessibilityIdentifier("tagebuch-oeffnen")
                        NavigationLink(value: Ziel.archiv) { Label("Archiv", systemImage: "archivebox") }
                        NavigationLink(value: Ziel.vorlagen) { Label("Eigene Beetvorlagen", systemImage: "doc.on.doc") }
                    } label: { Label("Mehr", systemImage: "ellipsis.circle") }
                        .accessibilityIdentifier("garten-menue")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { neu = true } label: { Label("Garten anlegen", systemImage: "plus") }
                        .accessibilityIdentifier("garten-anlegen")
                }
            }
            .sheet(isPresented: $neu) { GartenFormular(garten: nil) }
        }
    }

    private var karten: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: LifeMass.kartenAbstand)], spacing: LifeMass.kartenAbstand) {
                NavigationLink(value: Ziel.anbau) { ThemenKarte(titel: "Gemüse anbauen", text: "Kalender, Plan und Anzucht", symbol: "calendar") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("anbau-oeffnen")
                NavigationLink(value: Ziel.stauden) { ThemenKarte(titel: "Stauden", text: "Blühkalender, Standort und Gestaltung", symbol: "camera.macro") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("stauden-oeffnen")
                NavigationLink(value: Ziel.wasserBoden) { ThemenKarte(titel: "Wasser, Boden, Kompost", text: "Gießmengen, Messwerte und Düngung", symbol: "drop") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("boden-oeffnen")
                NavigationLink(value: Ziel.gesundheit) { ThemenKarte(titel: "Pflanzengesundheit", text: "Beobachtungen, Verdacht und Maßnahmen", symbol: "cross.case") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("gesundheit-oeffnen")
                NavigationLink(value: Ziel.tagebuch) { ThemenKarte(titel: "Gartentagebuch", text: "Einträge, Fotos und Rückblicke", symbol: "book.closed") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("tagebuch-oeffnen")
                ForEach(gaerten) { garten in
                    NavigationLink(value: Ziel.garten(garten.kennung)) { GartenKarte(garten: garten) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("garten-\(garten.name)")
                }
            }
            .padding()
            .frame(maxWidth: LifeMass.inhaltBreiteMax)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var suchergebnis: some View {
        let g = gaerten.filter { trifft([$0.name, $0.adresse, $0.notiz] + $0.gartenArten.flatMap(\.suchwoerter)) }
        let b = bereiche.filter { $0.garten?.archiviert != true && trifft([$0.name, $0.bereichsArt.bezeichnung, $0.notiz]) }.nachName()
        let t = beete.filter { !$0.ruht && trifft([$0.name, $0.ziel, $0.notiz] + $0.beetTypen.map(\.bezeichnung)) }.nachFavorit()
        List {
            if !g.isEmpty {
                Section("Gärten") { ForEach(g) { garten in NavigationLink(garten.name, value: Ziel.garten(garten.kennung)) } }
            }
            if !b.isEmpty {
                Section("Bereiche") {
                    ForEach(b) { bereich in
                        NavigationLink(value: Ziel.bereich(bereich.kennung)) { BereichZeile(bereich: bereich, ort: bereich.garten?.name) }
                    }
                }
            }
            if !t.isEmpty {
                Section("Beete") { ForEach(t) { BeetLink(beet: $0, mitGarten: true) } }
            }
        }
        .overlay { if g.isEmpty && b.isEmpty && t.isEmpty { ContentUnavailableView.search(text: suchtext) } }
    }

    private func trifft(_ texte: [String]) -> Bool {
        let suche = suchtext.trimmingCharacters(in: .whitespaces)
        return texte.contains { $0.localizedStandardContains(suche) }
    }
}

private struct ThemenKarte: View {
    let titel: String
    let text: String
    let symbol: String

    var body: some View {
        HStack {
            Image(systemName: symbol).font(.title2).foregroundStyle(.tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(titel).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct GartenKarte: View {
    let garten: Garten
    @Environment(\.gartenWetter) private var wetter

    var body: some View {
        let beete = garten.aktiveBeete
        let pflanzen = beete.reduce(0) { $0 + $1.aktivePflanzen.count }
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(garten.name).font(.headline)
                    if garten.favorit { Image(systemName: "star.fill").font(.caption).accessibilityLabel("Favorit") }
                }
                if !garten.beschreibung.isEmpty { Text(garten.beschreibung).font(.subheadline).foregroundStyle(.secondary) }
                Text("\(anzahl(beete.count, "Beet", "Beete")), \(anzahl(pflanzen, "Pflanze", "Pflanzen"))")
                    .font(.subheadline).foregroundStyle(.secondary)
                if garten.wetterort != nil, wetter.frost(fuer: garten) {
                    Label("Frost erwartet", systemImage: "thermometer.snowflake").font(.subheadline.weight(.semibold))
                }
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// „1 Beet“, „3 Beete“, „keine Beete“
func anzahl(_ n: Int, _ einzahl: String, _ mehrzahl: String) -> String {
    n == 0 ? "keine \(mehrzahl)" : n == 1 ? "1 \(einzahl)" : "\(n) \(mehrzahl)"
}

struct BeetLink: View {
    let beet: Beet
    var mitGarten = false

    var body: some View {
        NavigationLink(value: Ziel.beet(beet.kennung)) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(beet.name)
                    if beet.favorit { Image(systemName: "star.fill").font(.caption).accessibilityLabel("Favorit") }
                }
                Text(beet.beschreibung).font(.subheadline).foregroundStyle(.secondary)
                Text([anzahl(beet.aktivePflanzen.count, "Pflanze", "Pflanzen"), mitGarten ? beet.garten?.name : beet.bereich?.name]
                    .compactMap(\.self).joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
        .accessibilityIdentifier("beet-\(beet.name)")
    }
}

struct BereichZeile: View {
    let bereich: Gartenbereich
    var ort: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(bereich.name)
            // Heißt der Bereich wie seine Art, wird sie nicht wiederholt.
            let text = [bereich.beschreibung == bereich.name ? nil : bereich.beschreibung, ort].compactMap(\.self).joined(separator: " · ")
            if !text.isEmpty { Text(text).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
    }
}
