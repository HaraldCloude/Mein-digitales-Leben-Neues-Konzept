// Mein Leben – Kalender im Bereich „Planen“ (Etappe ML3, Modulkonzept M01.04): Monat, Woche, Tag und Liste.

import EventKit
import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct KalenderAnsicht: View {
    let jetzt: Date
    let ablage: any Austauschablage
    let kalender: any Kalenderleser
    @Bindable var einstellungen: KalenderEinstellungen
    @Environment(\.horizontalSizeClass) private var breite
    @Query private var eigene: [Kalendertermin]
    @Query(filter: #Predicate<Aufgabe> { $0.erledigtAm == nil }) private var aufgaben: [Aufgabe]
    /// Der gewählte Tag; er bestimmt auch den gezeigten Monat und die gezeigte Woche.
    @State private var tag = Date()
    @State private var apple: [Termin] = []
    @State private var appAufgaben: [FaelligeAufgabe] = []
    @State private var freigabe = Freigabe.nichtGefragt
    @State private var neu = false
    @State private var anpassen = false
    private let zeit = Zeitangaben()
    static let listentage = 30

    private var ansicht: Kalenderansicht { einstellungen.werte.ansicht }

    /// Die Tage, die gerade zu sehen sind.
    private var tage: [Date] {
        let k = zeit.kalender
        return switch ansicht {
        case .monat: Kalenderraster.wochen(monat: tag, k).flatMap { $0 }
        case .woche: Kalenderraster.tage(ab: Kalenderraster.wochenbeginn(tag, k), anzahl: 7, k)
        case .tag: [k.startOfDay(for: tag)]
        case .liste: Kalenderraster.tage(ab: k.startOfDay(for: tag), anzahl: Self.listentage, k)
        }
    }

    private var daten: Kalenderdaten {
        let werte = einstellungen.werte
        return Kalenderdaten(eigene: eigene, apple: apple, aufgaben: werte.aufgaben ? aufgaben : [],
                             appAufgaben: werte.aufgaben ? appAufgaben : [], feiertage: werte.feiertage,
                             ferien: einstellungen.ferien, zeit: zeit)
    }

    var body: some View {
        let tage = tage
        let jeTag = daten.jeTag(tage)
        VStack(spacing: 0) {
            kopf
            switch ansicht {
            case .monat:
                MonatAnsicht(tag: $tag, jetzt: jetzt, jeTag: jeTag, laender: einstellungen.werte.laender, zeit: zeit) { hinweise }
            case .woche where breite == .regular, .tag:
                StundenAnsicht(tage: tage, jetzt: jetzt, jeTag: jeTag, laender: einstellungen.werte.laender, zeit: zeit)
                    .id(tage.first)
            case .woche:
                TageListe(tage: tage, leereTage: true, jetzt: jetzt, jeTag: jeTag, laender: einstellungen.werte.laender, zeit: zeit) { hinweise }
            case .liste:
                TageListe(tage: tage, leereTage: false, jetzt: jetzt, jeTag: jeTag, laender: einstellungen.werte.laender, zeit: zeit) { hinweise }
            }
        }
        .toolbar {
            ToolbarItem { ansichtMenue }
            ToolbarItem(placement: .primaryAction) {
                Button { neu = true } label: { Label("Termin eintragen", systemImage: "plus") }
                    .accessibilityIdentifier("termin-anlegen")
            }
        }
        .sheet(isPresented: $neu) { TerminFormular(tag: tag) }
        .sheet(isPresented: $anpassen) {
            NavigationStack {
                Form { KalenderEinstellungenFelder(kalender: kalender, einstellungen: einstellungen) }
                    .formStyle(.grouped)
                    .navigationTitle("Kalender anpassen")
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { anpassen = false }.accessibilityIdentifier("kalender-fertig") } }
            }
            #if os(macOS)
            .frame(minWidth: 440, minHeight: 460)
            #endif
        }
        .ladenBeimOeffnen(laden)
        .onChange(of: [tage.first, tage.last]) { laden() }
        .onChange(of: einstellungen.werte) { laden() }
        .onChange(of: jetzt) { laden() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in laden() }
        .onChange(of: einstellungen.werte.laender, initial: true) { Task { await einstellungen.ferienLaden() } }
    }

    // MARK: - Kopf

    private var kopf: some View {
        HStack(spacing: 4) {
            blaettern("Zurück", "chevron.left", -1)
            Text(titel)
                .font(.headline)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("kalender-titel")
            blaettern("Weiter", "chevron.right", 1)
            Button("Heute") { tag = jetzt }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("kalender-heute")
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)          // feste Leiste: lässt sonst kaum Platz für den Kalender
    }

    private var titel: String {
        switch ansicht {
        case .monat: return zeit.monatUndJahr(tag)
        case .woche:
            let start = Kalenderraster.wochenbeginn(tag, zeit.kalender)
            let ende = zeit.kalender.date(byAdding: .day, value: 6, to: start) ?? start
            return "KW \(zeit.kalenderwoche(start)) · \(zeit.datumKurz(start)) – \(zeit.datumKurz(ende))\(zeit.kalender.component(.year, from: ende))"
        case .tag: return "\(zeit.wochentagKurz(tag)) \(tag.formatted(date: .numeric, time: .omitted)) · KW \(zeit.kalenderwoche(tag))"
        case .liste: return "\(Self.listentage) Tage ab \(tag.formatted(date: .numeric, time: .omitted))"
        }
    }

    private func blaettern(_ name: String, _ symbol: String, _ richtung: Int) -> some View {
        Button {
            let (einheit, anzahl): (Calendar.Component, Int) = switch ansicht {
            case .monat: (.month, 1)
            case .woche: (.day, 7)
            case .tag: (.day, 1)
            case .liste: (.day, Self.listentage)
            }
            tag = zeit.kalender.date(byAdding: einheit, value: richtung * anzahl, to: tag) ?? tag
        } label: {
            Image(systemName: symbol).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(name)
        .accessibilityIdentifier("kalender-\(name.lowercased())")
    }

    private var ansichtMenue: some View {
        Menu {
            Picker("Ansicht", selection: $einstellungen.werte.ansicht) {
                ForEach(Kalenderansicht.allCases) { Label($0.titel, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.inline)
            Button("Kalender anpassen", systemImage: "slider.horizontal.3") { anpassen = true }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: ansicht.symbol)
                Text(ansicht.titel)
            }
        }
        .accessibilityLabel("Ansicht \(ansicht.titel)")
        .accessibilityIdentifier("kalender-ansicht")
    }

    // MARK: - Hinweise und Daten

    @ViewBuilder
    private var hinweise: some View {
        if einstellungen.werte.apple, freigabe == .nichtGefragt {
            Section {
                Text("Mein Leben kann auch deine Termine aus dem Apple Kalender zeigen. Sie werden nur angezeigt, nicht kopiert.")
                Button("Kalender freigeben") {
                    Task {
                        _ = await kalender.freigabeAnfragen()
                        laden()
                    }
                }
            }
        }
        if !einstellungen.werte.laender.isEmpty {
            Section {
                EmptyView()
            } footer: {
                FerienQuelle(einstellungen: einstellungen)
            }
        }
    }

    private func laden() {
        freigabe = kalender.freigabe
        appAufgaben = FaelligeAufgabe.auswahl(ablage.lesenAlle(), jetzt: jetzt, bis: .distantFuture)
        guard einstellungen.werte.apple, let erster = tage.first, let letzter = tage.last,
              let ende = zeit.kalender.date(byAdding: .day, value: 1, to: letzter) else {
            apple = []
            return
        }
        apple = kalender.termine(von: erster, bis: ende, kalender: zeit.kalender)
            .filter { !einstellungen.werte.ausgeblendet.contains($0.kalender) }
    }
}

// MARK: - Monat

/// Monatsraster mit Kalenderwochen, darunter die Einträge des gewählten Tages.
private struct MonatAnsicht<Hinweise: View>: View {
    @Binding var tag: Date
    let jetzt: Date
    let jeTag: [Date: [Kalendereintrag]]
    let laender: [Bundesland]
    let zeit: Zeitangaben
    @ViewBuilder let hinweise: Hinweise
    @Environment(\.horizontalSizeClass) private var breite

    var body: some View {
        let gewaehlt = zeit.kalender.startOfDay(for: tag)
        List {
            Section {
                raster
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                if !laender.isEmpty { legende }
            }
            Section("\(zeit.wochentag(tag)), \(zeit.datumLang(tag))") {
                let eintraege = jeTag[gewaehlt] ?? []
                if eintraege.isEmpty { Text("Nichts eingetragen.").foregroundStyle(.secondary) }
                ForEach(eintraege) { EintragZeile(eintrag: $0, tag: gewaehlt, laender: laender, zeit: zeit) }
            }
            hinweise
        }
    }

    private var raster: some View {
        Grid(horizontalSpacing: 2, verticalSpacing: 2) {
            GridRow {
                Text("KW")
                ForEach(Array(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"].enumerated()), id: \.offset) { Text($1).frame(maxWidth: .infinity) }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            ForEach(Kalenderraster.wochen(monat: tag, zeit.kalender), id: \.first) { woche in
                GridRow {
                    Text("\(zeit.kalenderwoche(woche[0]))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Kalenderwoche \(zeit.kalenderwoche(woche[0]))")
                    ForEach(woche, id: \.self) { zelle($0) }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)          // sonst passen sieben Spalten nicht nebeneinander
    }

    private func punkte(_ eintraege: [Kalendereintrag]) -> [Color] {
        eintraege.reduce(into: []) { farben, eintrag in
            let farbe = eintrag.farbe(laender)
            if !farben.contains(farbe) { farben.append(farbe) }
        }
    }

    /// Welche Farbe zu welchem Land gehört.
    private var legende: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(laender) { land in
                HStack(spacing: 8) {
                    Rectangle().fill(Kalendereintrag.ferienfarbe(land, laender)).frame(width: 16, height: 3)
                    Text("Schulferien \(land.name)").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func zelle(_ datum: Date) -> some View {
        let k = zeit.kalender
        let eintraege = jeTag[datum] ?? []
        let imMonat = k.isDate(datum, equalTo: tag, toGranularity: .month)
        let heute = k.isDate(datum, inSameDayAs: jetzt), gewaehlt = k.isDate(datum, inSameDayAs: tag)
        let feiertag = eintraege.contains { $0.art == .feiertag }
        let sichtbare = eintraege.filter { !$0.istFerien }
        return Button { tag = datum } label: {
            VStack(spacing: 3) {
                Text("\(k.component(.day, from: datum))")
                    .font(.callout.monospacedDigit().weight(heute ? .bold : .regular))
                    .foregroundStyle(heute ? Color.white : feiertag ? .red : .primary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(heute ? LifeTheme.meinLeben.farbe : .clear, in: .capsule)
                if breite == .regular {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(sichtbare.prefix(3)) { eintrag in
                            HStack(spacing: 3) {
                                Circle().fill(eintrag.farbe(laender)).frame(width: 6, height: 6)
                                Text(eintrag.titel).font(.caption2).lineLimit(1)
                            }
                        }
                        if sichtbare.count > 3 { Text("+ \(sichtbare.count - 3)").font(.caption2).foregroundStyle(.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: 2) {
                        // Ein Punkt je Art, damit kein eigener Termin hinter vielen anderen verschwindet.
                        ForEach(punkte(sichtbare), id: \.self) { Circle().fill($0).frame(width: 5, height: 5) }
                    }
                    .frame(height: 5)
                }
                Spacer(minLength: 0)
                ForEach(eintraege.filter(\.istFerien)) { Rectangle().fill($0.farbe(laender)).frame(height: 3) }
            }
            .padding(.top, 4)
            .frame(maxWidth: .infinity, minHeight: breite == .regular ? 88 : 48, alignment: .top)
            .opacity(imMonat ? 1 : 0.45)
            .background(k.isDateInWeekend(datum) ? Color.secondary.opacity(0.1) : .clear)
            .overlay { if gewaehlt { RoundedRectangle(cornerRadius: 6).stroke(LifeTheme.meinLeben.farbe, lineWidth: 2) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(zeit.wochentag(datum)), \(zeit.datumLang(datum))\(heute ? ", heute" : "")")
        .accessibilityValue(eintraege.isEmpty ? "keine Einträge" : eintraege.map(\.titel).joined(separator: ", "))
        .accessibilityAddTraits(gewaehlt ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("tag-\(k.component(.month, from: datum))-\(k.component(.day, from: datum))")
    }
}

// MARK: - Liste (auch Woche auf dem iPhone)

private struct TageListe<Hinweise: View>: View {
    let tage: [Date]
    let leereTage: Bool
    let jetzt: Date
    let jeTag: [Date: [Kalendereintrag]]
    let laender: [Bundesland]
    let zeit: Zeitangaben
    @ViewBuilder let hinweise: Hinweise

    var body: some View {
        // In der Liste stehen Ferien nur am ersten gezeigten Tag, sonst wiederholten sie sich wochenlang.
        let gezeigt = tage.map { tag in
            (tag: tag, eintraege: (jeTag[tag] ?? []).filter { leereTage || !$0.istFerien || tag == tage.first || $0.beginn == tag })
        }.filter { leereTage || !$0.eintraege.isEmpty }
        List {
            if gezeigt.isEmpty { Text("In diesem Zeitraum ist nichts eingetragen.").foregroundStyle(.secondary) }
            ForEach(gezeigt, id: \.tag) { tag, eintraege in
                Section {
                    if eintraege.isEmpty { Text("Nichts eingetragen.").foregroundStyle(.secondary) }
                    ForEach(eintraege) { EintragZeile(eintrag: $0, tag: tag, laender: laender, zeit: zeit) }
                } header: {
                    let heute = zeit.kalender.isDate(tag, inSameDayAs: jetzt)
                    Text("\(heute ? "Heute, " : "")\(zeit.wochentag(tag)), \(zeit.datumLang(tag))")
                }
            }
            hinweise
        }
    }
}

// MARK: - Einträge

extension Kalendereintrag {
    var symbol: String {
        switch art {
        case .eigen: "calendar"
        case .apple: "apple.logo"
        case .aufgabe, .appAufgabe: "checklist"
        case .feiertag: "star.fill"
        case .ferien: "backpack"
        }
    }

    var herkunft: String {
        switch art {
        case .eigen: "eigener Termin"
        case .apple: "Apple Kalender"
        case .aufgabe: "Aufgabe"
        case .appAufgabe(let eintrag): "Aufgabe aus \(eintrag.app.name)"
        case .feiertag: "Feiertag"
        case .ferien: "Schulferien"
        }
    }

    /// Jedes gewählte Land hat seine eigene Farbe; der Name steht immer dabei.
    func farbe(_ laender: [Bundesland]) -> Color {
        switch art {
        case .eigen: LifeTheme.meinLeben.farbe
        case .apple: .blue
        case .aufgabe, .appAufgabe: .orange
        case .feiertag: .red
        case .ferien(let land): Self.ferienfarbe(land, laender)
        }
    }

    static func ferienfarbe(_ land: Bundesland, _ laender: [Bundesland]) -> Color {
        [Color.teal, .brown, .pink][(laender.firstIndex(of: land) ?? 0) % 3]
    }

    /// „10:30 – 11:15“, „bis 08:00“ am letzten Tag eines mehrtägigen Termins, „ganztägig“.
    func zeitText(am tag: Date, zeit: Zeitangaben) -> String {
        let k = zeit.kalender
        if ganztaegig { return "ganztägig" }
        let beginntHeute = k.isDate(beginn, inSameDayAs: tag)
        let danach = k.date(byAdding: .day, value: 1, to: k.startOfDay(for: tag)) ?? tag
        switch (beginntHeute, ende <= danach) {
        case (true, true): return beginn == ende ? zeit.uhrzeit(beginn) : "\(zeit.uhrzeit(beginn)) – \(zeit.uhrzeit(ende))"
        case (true, false): return "ab \(zeit.uhrzeit(beginn))"
        case (false, true): return "bis \(zeit.uhrzeit(ende))"
        case (false, false): return "ganztägig"
        }
    }
}

/// Öffnet, was hinter einem Eintrag steht. Feiertage und Ferien lassen sich nicht öffnen.
struct EintragSprung<Inhalt: View>: View {
    let eintrag: Kalendereintrag
    @ViewBuilder let inhalt: Inhalt

    var body: some View {
        switch eintrag.art {
        case .eigen(let kennung, let vorkommen): NavigationLink(value: Planziel.termin(kennung, vorkommen: vorkommen)) { inhalt }
        case .aufgabe(let kennung): NavigationLink(value: Planziel.aufgabe(kennung)) { inhalt }
        case .appAufgabe(let aufgabe): AppSprung(app: aufgabe.app, ziel: aufgabe.aufgabe.sprungziel) { inhalt }
        case .apple:
            Button { KalenderApp.oeffnen(am: eintrag.beginn) } label: { inhalt.contentShape(.rect) }
                .buttonStyle(.plain)
                .accessibilityHint("Öffnet den Apple Kalender")
        case .feiertag, .ferien: inhalt
        }
    }
}

struct EintragZeile: View {
    let eintrag: Kalendereintrag
    let tag: Date
    let laender: [Bundesland]
    let zeit: Zeitangaben

    private var nebenzeile: String {
        let angabe = eintrag.istTermin ? eintrag.zeitText(am: tag, zeit: zeit) : nil
        let letzter = zeit.kalender.date(byAdding: .day, value: -1, to: eintrag.ende) ?? eintrag.ende
        let mehrtaegig = eintrag.ganztaegig && letzter > eintrag.beginn
            ? "\(zeit.datumKurz(eintrag.beginn)) – \(zeit.datumKurz(letzter))" : nil
        return [angabe, mehrtaegig, eintrag.ort.isEmpty ? nil : eintrag.ort, eintrag.herkunft].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        EintragSprung(eintrag: eintrag) {
            HStack(spacing: 12) {
                Image(systemName: eintrag.symbol)
                    .foregroundStyle(eintrag.farbe(laender))
                    .frame(minWidth: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(eintrag.titel)
                    Text(nebenzeile).font(.subheadline).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .accessibilityElement(children: .combine)
        }
        .accessibilityIdentifier("eintrag-\(eintrag.titel)")
    }
}
