// Mein Garten – „Wasser, Boden, Kompost“ (Modulkonzept M02.08), Etappe MG9.

import LifeConnect
import LifeDesign
import SwiftData
import SwiftUI

struct WasserBodenAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case wasser = "Wasser", boden = "Boden", kompost = "Kompost"
        var id: String { rawValue }
    }

    private enum Blatt: String, Identifiable {
        case giessen, regen, kompost
        var id: String { rawValue }
    }

    @Query private var beete: [Beet]
    @Query private var gaerten: [Garten]
    @State private var teil = Teil.wasser
    @State private var blatt: Blatt?

    var body: some View {
        Group {
            switch teil {
            case .wasser: WasserListe(hatBeet: hatBeet) { blatt = .giessen }
            case .boden: BodenListe()
            case .kompost: KompostListe { blatt = .kompost }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaBar(edge: .top, spacing: 0) {
            Picker("Ansicht", selection: $teil) { ForEach(Teil.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("boden-teil")
        }
        .navigationTitle("Wasser, Boden, Kompost")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                switch teil {
                case .wasser:
                    Menu {
                        Button("Gießen eintragen") { blatt = .giessen }.disabled(!hatBeet).accessibilityIdentifier("giessen-anlegen")
                        Button("Regen eintragen") { blatt = .regen }.disabled(!gaerten.contains { !$0.archiviert }).accessibilityIdentifier("regen-anlegen")
                    } label: { Label("Wasser eintragen", systemImage: "plus") }
                        .accessibilityIdentifier("wasser-anlegen")
                case .boden: EmptyView()
                case .kompost:
                    Button { blatt = .kompost } label: { Label("Kompost anlegen", systemImage: "plus") }.accessibilityIdentifier("kompost-anlegen")
                }
            }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .giessen: WasserFormular(entwurf: WasserEntwurf(.gegossen, ort: einziges(beete.filter { !$0.ruht }.map(\.kennung))))
            case .regen: WasserFormular(entwurf: WasserEntwurf(.regen, ort: einziges(gaerten.filter { !$0.archiviert }.map(\.kennung))))
            case .kompost: KompostFormular(entwurf: KompostEntwurf())
            }
        }
    }

    private var hatBeet: Bool { beete.contains { !$0.ruht } }
    private func einziges(_ liste: [UUID]) -> UUID? { liste.count == 1 ? liste[0] : nil }
}

// MARK: - Wasser

private struct WasserListe: View {
    private enum Zeitraum: String, CaseIterable, Identifiable {
        case woche = "Letzte 7 Tage", monat = "Letzte 30 Tage", jahr = "Dieses Jahr"
        var id: String { rawValue }

        var beginn: Date {
            let k = Calendar.current, heute = k.startOfDay(for: Date())
            switch self {
            case .woche: return k.date(byAdding: .day, value: -6, to: heute) ?? heute
            case .monat: return k.date(byAdding: .day, value: -29, to: heute) ?? heute
            case .jahr: return k.dateInterval(of: .year, for: heute)?.start ?? heute
            }
        }
    }

    let hatBeet: Bool
    let neu: () -> Void
    @Query(sort: [SortDescriptor(\Wassereintrag.datum, order: .reverse), SortDescriptor(\Wassereintrag.angelegtAm, order: .reverse)]) private var eintraege: [Wassereintrag]
    @Query(sort: \Beet.name) private var beete: [Beet]
    @State private var zeitraum = Zeitraum.woche

    var body: some View {
        if eintraege.isEmpty {
            LifeEmptyState("Noch nichts eingetragen", symbol: "drop",
                           text: hatBeet ? "Halte fest, wie viel du gießt und was der Regenmesser zeigt. Die App rechnet Liter in Liter je Quadratmeter um."
                           : "Lege zuerst im Bereich „Garten“ ein Beet an. Regen kannst du schon eintragen.") {
                if hatBeet { Button("Gießen eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("giessen-anlegen-leer") }
            }
        } else {
            let zufuhr = Wasserzufuhr(eintraege, beete: beete, ab: zeitraum.beginn)
            List {
                WetterHinweis(mitFrost: false)
                Section {
                    Picker("Zeitraum", selection: $zeitraum) { ForEach(Zeitraum.allCases) { Text($0.rawValue).tag($0) } }.accessibilityIdentifier("wasser-zeitraum")
                    if zufuhr.zeilen.isEmpty { Text("In dieser Zeit ist nichts eingetragen.").foregroundStyle(.secondary) }
                    ForEach(zufuhr.zeilen) { z in
                        NavigationLink(value: Ziel.beetBoden(z.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(z.name)
                                Text(text(z)).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        .accessibilityIdentifier("zufuhr-\(z.name)")
                    }
                } header: {
                    Text("Wasser je Beet")
                } footer: {
                    Text("Verdunstung, Abfluss und Versickerung kennt die App nicht. Darum sagt sie nicht, ob es genug war.")
                }
                if zufuhr.liter > 0 {
                    Section("Gegossen nach Quelle") {
                        ForEach(Wasserquelle.allCases.map(Optional.init) + [nil], id: \.self) { quelle in
                            if let liter = zufuhr.jeQuelle[quelle] { LabeledContent(quelle?.bezeichnung ?? "Ohne Angabe", value: "\(Zahleneingabe.text(Menge.runden(liter))) l") }
                        }
                        LabeledContent("Zusammen", value: "\(Zahleneingabe.text(zufuhr.liter)) l")
                    }
                }
                Section("Einträge") { ForEach(eintraege.filter { $0.datum >= zeitraum.beginn }) { WasserZeile(eintrag: $0) } }
            }
        }
    }

    private func text(_ z: Wasserzufuhr.Zeile) -> String {
        func mm(_ zahl: Double) -> String { "\(Zahleneingabe.text(zahl)) l/m²" }
        let gegossen = z.liter == 0 ? "nicht gegossen" : "gegossen \(Zahleneingabe.text(z.liter)) l" + (z.gegossen.map { " (\(mm($0)))" } ?? ", Beetgröße unbekannt")
        return [gegossen, z.regen.map { "Regen \(mm($0))" } ?? "Regen unbekannt", z.liter > 0 ? z.summe.map { "zusammen \(mm($0))" } : nil].compactMap(\.self).joined(separator: " · ")
    }
}

struct WasserZeile: View {
    let eintrag: Wassereintrag
    var mitOrt = true
    @State private var bearbeitet = false

    var body: some View {
        Button { bearbeitet = true } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(eintrag.wasserart == .regen ? "Regen" : "Gegossen"): \(eintrag.mengeText)")
                Text([eintrag.datum.formatted(date: .abbreviated, time: .omitted), mitOrt ? eintrag.ort : "", eintrag.wasserquelle?.bezeichnung ?? "", eintrag.notiz]
                    .filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Öffnet den Eintrag zum Ändern")
        .accessibilityIdentifier("wasser-\(eintrag.ort)")
        .sheet(isPresented: $bearbeitet) { WasserFormular(entwurf: WasserEntwurf(eintrag), eintrag: eintrag) }
    }
}

struct WasserFormular: View {
    @State var entwurf: WasserEntwurf
    var eintrag: Wassereintrag?
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Environment(\.gartenWetter) private var wetter
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query private var gaerten: [Garten]
    @State private var fehler = false

    private var regen: Bool { entwurf.art == .regen }

    var body: some View {
        let offen = beete.filter { !$0.ruht || $0.kennung == entwurf.ort }
        let mehrere = Set(offen.map { $0.garten?.kennung }).count > 1
        let beet = beete.first { $0.kennung == entwurf.ort }
        FormularRahmen(titel: regen ? "Regen eintragen" : "Gießen eintragen", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: eintrag)
        } inhalt: {
            Section {
                if regen {
                    Picker("Garten", selection: $entwurf.ort) {
                        Text("Bitte wählen").tag(UUID?.none)
                        ForEach(gaerten.filter { !$0.archiviert || $0.kennung == entwurf.ort }.nachFavorit()) { Text($0.name).tag(Optional($0.kennung)) }
                    }
                    .accessibilityIdentifier("wahl-garten")
                } else {
                    Picker("Beet", selection: $entwurf.ort) {
                        Text("Bitte wählen").tag(UUID?.none)
                        ForEach(offen) { Text($0.nameMitGarten(mehrere)).tag(Optional($0.kennung)) }
                    }
                    .accessibilityIdentifier("wahl-beet")
                }
                EingabeZeile(regen ? "Millimeter im Regenmesser" : "Liter", text: $entwurf.menge, hinweis: regen ? "z. B. 8" : "z. B. 20")
                    .accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                if !entwurf.menge.isEmpty && entwurf.mengeGelesen == nil { LifeNotice(.warnung, regen ? "Bitte gib eine Zahl ab 0 ein." : "Bitte gib eine Zahl über 0 ein.") }
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
            } footer: {
                if regen {
                    Text("1 Millimeter Regen sind 1 Liter auf jedem Quadratmeter.")
                } else if let beet {
                    if let groesse = beet.groesse {
                        Text(entwurf.mengeGelesen.flatMap { Wasserrechnung.jeQuadratmeter(liter: $0, flaeche: groesse) }.map { "Das sind \(Zahleneingabe.text($0)) l/m² auf \(Zahleneingabe.text(groesse)) m²." }
                             ?? "Das Beet ist \(Zahleneingabe.text(groesse)) m² groß.")
                    } else {
                        Text("Trage beim Beet die Größe ein, dann rechnet die App in Liter je Quadratmeter um.")
                    }
                }
            }
            if !regen {
                if let beet, let groesse = beet.groesse { empfehlung(beet, groesse) }
                Section {
                    Picker("Woher", selection: $entwurf.quelle) {
                        Text("Keine Angabe").tag(Wasserquelle?.none)
                        ForEach(Wasserquelle.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
            if let eintrag {
                Section {
                    Button("Eintrag löschen", role: .destructive) {
                        do { try GartenDienst(kontext: kontext).loeschen(eintrag); schliessen() } catch { fehler = true }
                    }
                    .accessibilityIdentifier("wasser-loeschen")
                    .fehlerHinweis($fehler)
                }
            }
        }
    }

    /// Empfehlung aus Mein Wetter, auf die Beetfläche umgerechnet. Ohne eindeutigen Wetterort kein Vorschlag.
    @ViewBuilder
    private func empfehlung(_ beet: Beet, _ groesse: Double) -> some View {
        let infos = wetter.infos(fuer: beet.garten)
        if infos.count == 1, infos[0].giessenLiter > 0 {
            let liter = Wasserrechnung.liter(jeQuadratmeter: Double(infos[0].giessenLiter), flaeche: groesse)
            Section {
                Button("\(Zahleneingabe.text(liter)) l übernehmen") { entwurf.menge = Zahleneingabe.text(liter) }.accessibilityIdentifier("empfehlung-uebernehmen")
            } header: {
                Text("Vorschlag für heute")
            } footer: {
                Text("Mein Wetter empfiehlt für \(infos[0].ort) etwa \(infos[0].giessenLiter) l/m². Prüfe vorher, ob der Boden trocken ist.")
            }
        }
    }
}

// MARK: - Boden

private struct BodenListe: View {
    @Query private var beete: [Beet]

    var body: some View {
        let offen = beete.filter { !$0.ruht }.nachFavorit()
        if offen.isEmpty {
            LifeEmptyState("Noch kein Beet", symbol: "square.split.2x2", text: "Lege im Bereich „Garten“ ein Beet an. Dann kannst du Bodenart, Messwerte und Düngung eintragen.")
        } else {
            let mehrere = Set(offen.map { $0.garten?.kennung }).count > 1
            List {
                Section {
                    ForEach(offen) { beet in
                        NavigationLink(value: Ziel.beetBoden(beet.kennung)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(beet.nameMitGarten(mehrere))
                                Text(beet.bodenKurz).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        .accessibilityIdentifier("boden-\(beet.name)")
                    }
                } footer: {
                    Text("Die App hält Messwerte fest. Was sie für deine Pflanzen bedeuten, sagt dir das Labor oder eine Gartenfachberatung.")
                }
            }
        }
    }
}

extension Beet {
    /// „Lehm · pH-Wert 6,5 (Mai 2026)“
    var bodenKurz: String {
        let ph = (messungen ?? []).filter { $0.messgroesse == .ph }.max { ($0.datum, $0.angelegtAm) < ($1.datum, $1.angelegtAm) }
        let teile = [bodenart.flatMap(Bodenart.init(rawValue:))?.bezeichnung, ph.map { "pH-Wert \($0.wertText) (\($0.datum.formatted(.dateTime.month(.wide).year())))" }].compactMap(\.self)
        return teile.isEmpty ? "Boden unbekannt" : teile.joined(separator: " · ")
    }
}

/// Auf der Seite des Beetes.
struct BeetWasserAbschnitt: View {
    let beet: Beet
    @State private var giesst = false

    var body: some View {
        Section("Wasser und Boden") {
            NavigationLink(value: Ziel.beetBoden(beet.kennung)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(beet.bodenKurz)
                    let letzte = (beet.wasser ?? []).max { ($0.datum, $0.angelegtAm) < ($1.datum, $1.angelegtAm) }
                    Text(letzte.map { "Zuletzt gegossen: \($0.mengeText), \($0.datum.formatted(date: .abbreviated, time: .omitted))" } ?? "Noch kein Gießen eingetragen")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("beet-boden")
            Button { giesst = true } label: { Label("Gießen eintragen", systemImage: "drop") }
                .accessibilityIdentifier("beet-giessen")
                .sheet(isPresented: $giesst) { WasserFormular(entwurf: WasserEntwurf(.gegossen, ort: beet.kennung)) }
        }
    }
}
