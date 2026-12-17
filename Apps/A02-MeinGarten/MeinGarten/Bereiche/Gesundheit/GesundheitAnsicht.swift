// Mein Garten – Pflanzengesundheit (M02.09): Fälle, Beobachtungen, Verdacht, Maßnahmen, Nachkontrolle, Etappe MG12.
// Die App stellt keine Diagnose und wendet nichts an.

import LifeDesign
import SwiftData
import SwiftUI

/// Gilt für jeden Fall; steht in der Übersicht und auf jeder Fallseite.
let gesundheitHinweis = "Symptome sind Beschreibungen, keine Diagnose. Die App nennt keine Mittel, Mengen oder Wartezeiten. Verdacht auf einen meldepflichtigen Schädling, z. B. den Japankäfer oder den Asiatischen Laubholzbockkäfer? Wende dich an den Pflanzenschutzdienst deines Bundeslandes."

struct GesundheitAnsicht: View {
    private enum Filter: String, CaseIterable, Identifiable {
        case offen = "Offen", abgeschlossen = "Abgeschlossen", alle = "Alle"
        var id: String { rawValue }
    }

    @Query(sort: \Gesundheitsfall.angelegtAm, order: .reverse) private var faelle: [Gesundheitsfall]
    @State private var filter = Filter.offen
    @State private var symptom: Symptom?
    @State private var neu = false

    var body: some View {
        let alle = faelle.map { ($0, $0.werte) }
        let gezeigt = alle.filter { _, w in
            (filter == .alle || w.offen == (filter == .offen)) && (symptom.map { w.symptome.contains($0) } ?? true)
        }
        List {
            if gezeigt.isEmpty {
                LifeEmptyState(alle.isEmpty ? "Noch kein Gesundheitsfall" : "Nichts gefunden", symbol: "cross.case",
                               text: alle.isEmpty ? "Siehst du etwas Ungewöhnliches an einer Pflanze, lege einen Fall an. Darin sammelst du Beobachtungen, Fotos, deinen Verdacht und was du unternimmst." : "Ändere den Filter oben.")
                    .listRowBackground(Color.clear)
            }
            ForEach(gezeigt, id: \.0.kennung) { fall, w in
                NavigationLink(value: Ziel.fall(fall.kennung)) { FallZeile(werte: w) }
                    .accessibilityIdentifier("fall-\(w.titel)")
            }
            Section { } footer: { Text(gesundheitHinweis) }
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            Picker("Filter", selection: $filter) { ForEach(Filter.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("fall-filter")
        }
        .navigationTitle("Pflanzengesundheit")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem {
                Menu {
                    Picker("Symptom", selection: $symptom) {
                        Text("Alle Symptome").tag(Symptom?.none)
                        ForEach(Symptom.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                } label: { Label("Nach Symptom filtern", systemImage: symptom == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill") }
                    .accessibilityIdentifier("symptom-filter")
            }
            ToolbarItem {
                NavigationLink { SchadbilderAnsicht() } label: { Label("Schadbilder nachschlagen", systemImage: "books.vertical") }
                    .accessibilityIdentifier("schadbilder-oeffnen")
            }
            ToolbarItem(placement: .primaryAction) {
                Button { neu = true } label: { Label("Fall anlegen", systemImage: "plus") }.accessibilityIdentifier("fall-anlegen")
            }
        }
        .sheet(isPresented: $neu) { FallFormular(werte: Fallwerte(), fall: nil) }
    }
}

private struct FallZeile: View {
    let werte: Fallwerte

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(werte.titel)
                if !werte.offen { Image(systemName: "checkmark.circle").foregroundStyle(.secondary).accessibilityLabel("Abgeschlossen") }
            }
            Text([werte.ortName.isEmpty ? nil : werte.ortName, "seit \(werte.begonnenAm.formatted(date: .abbreviated, time: .omitted))"].compactMap(\.self).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
            if !werte.zusammenfassung.isEmpty { Text(werte.zusammenfassung).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Fall anlegen oder Titel, Pflanze, Beet und Datum ändern.
struct FallFormular: View {
    @State var werte: Fallwerte
    var fall: Gesundheitsfall?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @Query(sort: \Beet.name) private var beete: [Beet]

    var body: some View {
        FormularRahmen(titel: fall == nil ? "Neuer Gesundheitsfall" : "Fall bearbeiten", gueltig: werte.gueltig) {
            try GartenDienst(kontext: kontext).sichern(werte, in: fall)
        } inhalt: {
            Section {
                EingabeZeile("Titel", text: $werte.titel, hinweis: "z. B. Gelbe Blätter an der Tomate").accessibilityIdentifier("feld-titel")
                DatePicker("Bemerkt am", selection: $werte.begonnenAm, in: ...Date(), displayedComponents: .date)
            }
            Section {
                Picker("Pflanze", selection: Binding(get: { werte.pflanze }, set: { k in
                    werte.pflanze = k
                    if let p = pflanzen.first(where: { $0.kennung == k }) { werte.beet = p.beet?.kennung }
                })) {
                    Text("Keine").tag(UUID?.none)
                    ForEach(pflanzen.filter { $0.beet?.ruht != true || $0.kennung == werte.pflanze }) { p in
                        Text([p.name, p.beet?.name].compactMap(\.self).joined(separator: " · ")).tag(Optional(p.kennung))
                    }
                }
                .accessibilityIdentifier("wahl-pflanze")
                Picker("Beet", selection: $werte.beet) {
                    Text("Keines").tag(UUID?.none)
                    ForEach(beete.filter { !$0.ruht || $0.kennung == werte.beet }) { Text($0.nameMitGarten(true)).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("wahl-beet")
            } footer: {
                Text("Betrifft es mehrere Pflanzen, wähle nur das Beet.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $werte.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

struct FallSeite: View {
    @Query private var treffer: [Gesundheitsfall]

    init(kennung: UUID) { _treffer = Query(filter: #Predicate<Gesundheitsfall> { $0.kennung == kennung }) }

    var body: some View {
        if let fall = treffer.first { FallInhalt(fall: fall) } else { LifeEmptyState("Diesen Fall gibt es nicht mehr", symbol: "cross.case") }
    }
}

private struct FallInhalt: View {
    let fall: Gesundheitsfall
    private enum Blatt: Identifiable {
        case bearbeiten, beobachtung(Beobachtung?), verdacht(Verdacht?), massnahme(Massnahme?), nachkontrolle, abschluss
        var id: String {
            switch self {
            case .bearbeiten: "bearbeiten"
            case .beobachtung(let b): "b" + (b?.id.uuidString ?? "")
            case .verdacht(let v): "v" + (v?.id.uuidString ?? "")
            case .massnahme(let m): "m" + (m?.id.uuidString ?? "")
            case .nachkontrolle: "nachkontrolle"
            case .abschluss: "abschluss"
            }
        }
    }

    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @Query private var bilder: [Gartenbild]
    @Query private var arbeiten: [Gartenarbeit]
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    init(fall: Gesundheitsfall) {
        self.fall = fall
        let k = fall.kennung
        _bilder = Query(filter: #Predicate<Gartenbild> { $0.zu == k }, sort: \.aufgenommenAm)
    }

    var body: some View {
        let w = fall.werte
        List {
            Section {
                if !w.ortName.isEmpty { LabeledContent("Betrifft", value: w.ortName) }
                LabeledContent("Bemerkt am", value: w.begonnenAm.formatted(date: .long, time: .omitted))
                if let ende = w.abgeschlossenAm {
                    LabeledContent("Abgeschlossen", value: "\(ende.formatted(date: .long, time: .omitted)): \(w.ausgang?.bezeichnung ?? "ohne Angabe")")
                } else if let trend = w.trend {
                    LabeledContent("Verlauf", value: trend.bezeichnung)
                }
                if let pflanze = w.pflanze { NavigationLink("Zur Pflanze", value: Ziel.pflanze(pflanze)) }
            }
            let hinweise = w.hinweise
            if !hinweise.isEmpty { Section("Hinweise") { ForEach(hinweise, id: \.self) { LifeNotice(.info, $0) } } }
            beobachtungen(w)
            FotoAbschnitt(bilder: bilder) { try GartenDienst(kontext: kontext).fotosHinzufuegen($0, zu: fall.kennung) }
            verdacht(w)
            massnahmen(w)
            nachkontrolle(w)
            if !w.notiz.isEmpty { Section("Notiz") { Text(w.notiz) } }
            Section {
                if w.offen {
                    Button("Fall abschließen …") { blatt = .abschluss }.accessibilityIdentifier("fall-abschliessen")
                } else {
                    Button("Fall wieder öffnen") { versuche { try $0.aendern(fall) { (w: inout Fallwerte) in (w.abgeschlossenAm, w.ausgang) = (nil, nil) } } }
                        .accessibilityIdentifier("fall-oeffnen")
                }
                Button("Fall löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("fall-loeschen")
            } footer: {
                Text(gesundheitHinweis)
            }
        }
        .navigationTitle(w.titel)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") } }
        .sheet(item: $blatt) { b in
            switch b {
            case .bearbeiten: FallFormular(werte: w, fall: fall)
            case .beobachtung(let x): BeobachtungFormular(fall: fall, beobachtung: x ?? Beobachtung(), neu: x == nil)
            case .verdacht(let x): VerdachtFormular(fall: fall, verdacht: x ?? Verdacht(), neu: x == nil)
            case .massnahme(let x): MassnahmeFormular(fall: fall, massnahme: x ?? Massnahme(), neu: x == nil, nurChemisch: !w.massnahmen.contains { $0.art != .chemisch && $0.id != x?.id })
            case .nachkontrolle: NachkontrolleFormular(fall: fall)
            case .abschluss: AbschlussFormular(fall: fall)
            }
        }
        .confirmationDialog("„\(w.titel)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                do {
                    try GartenDienst(kontext: kontext).loeschen(fall)
                    schliessen()
                } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Beobachtungen, Fotos und Maßnahmen werden mitgelöscht. Eine angelegte Nachkontrolle bleibt bei den Arbeiten. Das lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    private func beobachtungen(_ w: Fallwerte) -> some View {
        Section {
            ForEach(w.verlauf) { b in
                Button { blatt = .beobachtung(b) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.datum.formatted(date: .long, time: .omitted)).foregroundStyle(.primary)
                        Text([b.symptomText, b.ausbreitung?.bezeichnung].compactMap(\.self).joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
                        if !b.notiz.isEmpty { Text(b.notiz).font(.subheadline).foregroundStyle(.secondary) }
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("beobachtung-\(b.datum.formatted(date: .numeric, time: .omitted))")
            }
            Button { blatt = .beobachtung(nil) } label: { Label("Beobachtung eintragen", systemImage: "plus.circle") }.accessibilityIdentifier("beobachtung-eintragen")
        } header: {
            Text("Beobachtungen")
        } footer: {
            Text("Trage regelmäßig ein, was du siehst und wie weit es sich ausbreitet. So erkennst du, ob es besser wird.")
        }
    }

    @ViewBuilder
    private func verdacht(_ w: Fallwerte) -> some View {
        Section {
            ForEach(w.verdachte) { v in
                Button { blatt = .verdacht(v) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(v.name).foregroundStyle(.primary).strikethrough(v.stand == .verworfen)
                        Text([Optional(v.stand.bezeichnung), v.art.bezeichnung, v.quelle.isEmpty ? nil : "Quelle: \(v.quelle)"].compactMap { $0 }.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("verdacht-\(v.name)")
            }
            Button { blatt = .verdacht(nil) } label: { Label("Verdacht eintragen", systemImage: "plus.circle") }.accessibilityIdentifier("verdacht-eintragen")
        } header: {
            Text("Verdacht")
        } footer: {
            Text("Nur was du selbst vermutest oder nachgelesen hast, mit Quelle. Mehrere Vermutungen nebeneinander sind normal.")
        }
        let vorhanden = Set(w.verdachte.map(\.name))
        let aehnlich = Schadbilder.aehnlich(zu: w.symptome).filter { !vorhanden.contains($0.name) }
        if !aehnlich.isEmpty {
            Section {
                ForEach(aehnlich) { e in
                    NavigationLink {
                        SchadbildSeite(eintrag: e) { v in
                            do { try GartenDienst(kontext: kontext).aendern(fall) { $0.verdachte.append(v) } } catch { fehler = true }
                        }
                    } label: { SchadbildZeile(eintrag: e) }
                    .accessibilityIdentifier("aehnlich-\(e.id)")
                }
            } header: {
                Text("Ähnliche Schadbilder")
            } footer: {
                Text("Haben ein Symptom mit deinen Beobachtungen gemeinsam. Das ist keine Diagnose, nur ein Hinweis zum Nachlesen.")
            }
        }
    }

    private func massnahmen(_ w: Fallwerte) -> some View {
        Section {
            ForEach(w.massnahmenGeordnet) { m in
                Button { blatt = .massnahme(m) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.text).foregroundStyle(.primary)
                        Text([Optional(m.art.bezeichnung), m.erledigtAm.map { "erledigt am \($0.formatted(date: .abbreviated, time: .omitted))" } ?? "geplant", m.wirkung?.bezeichnung].compactMap { $0 }.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("massnahme-\(m.text)")
            }
            Button { blatt = .massnahme(nil) } label: { Label("Maßnahme eintragen", systemImage: "plus.circle") }.accessibilityIdentifier("massnahme-eintragen")
        } header: {
            Text("Maßnahmen")
        } footer: {
            Text("Vorbeugen und nichtchemische Wege stehen vorn. Ein Pflanzenschutzmittel nur, wenn es für diese Pflanze zugelassen ist und du das Etikett gelesen hast. Die Zulassung zeigt das Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL).")
        }
    }

    @ViewBuilder private func nachkontrolle(_ w: Fallwerte) -> some View {
        if w.offen || w.nachkontrolle != nil {
            Section("Nachkontrolle") {
                if let k = w.nachkontrolle, let arbeit = arbeiten.first(where: { $0.kennung == k }) {
                    NavigationLink(value: Ziel.arbeit(arbeit.kennung)) {
                        LabeledContent("Geplant", value: arbeit.abgeschlossen ? "erledigt" : arbeit.faelligAm.formatted(date: .long, time: .omitted))
                    }
                    .accessibilityIdentifier("nachkontrolle-arbeit")
                } else if w.offen {
                    Button { blatt = .nachkontrolle } label: { Label("Nachkontrolle planen", systemImage: "calendar.badge.plus") }.accessibilityIdentifier("nachkontrolle-planen")
                }
            }
        }
    }

    private func versuche(_ arbeit: (GartenDienst) throws -> Void) {
        do { try arbeit(GartenDienst(kontext: kontext)) } catch { fehler = true }
    }
}

// MARK: - Formulare innerhalb eines Falls

private struct BeobachtungFormular: View {
    let fall: Gesundheitsfall
    @State var beobachtung: Beobachtung
    let neu: Bool
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    var body: some View {
        FormularRahmen(titel: neu ? "Beobachtung" : "Beobachtung ändern", gueltig: beobachtung.gueltig()) {
            try GartenDienst(kontext: kontext).aendern(fall) { w in
                if let i = w.beobachtungen.firstIndex(where: { $0.id == beobachtung.id }) { w.beobachtungen[i] = beobachtung } else { w.beobachtungen.append(beobachtung) }
            }
        } inhalt: {
            Section { DatePicker("Datum", selection: $beobachtung.datum, in: ...Date(), displayedComponents: .date) }
            Section {
                ForEach(Symptom.allCases) { s in
                    Toggle(s.bezeichnung, isOn: Binding(get: { beobachtung.symptome.contains(s) }, set: { an in
                        beobachtung.symptome.removeAll { $0 == s }
                        if an { beobachtung.symptome.append(s) }
                    }))
                    .accessibilityIdentifier("symptom-\(s.rawValue)")
                }
            } header: {
                Text("Was siehst du?")
            } footer: {
                Text("Beschreibungen, keine Diagnose. Mehreres darf zutreffen.")
            }
            Section {
                Picker("Wie weit?", selection: $beobachtung.ausbreitung) {
                    Text("Keine Angabe").tag(Ausbreitung?.none)
                    ForEach(Ausbreitung.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                .accessibilityIdentifier("wahl-ausbreitung")
            }
            Section("Notiz") {
                TextField("Notiz", text: $beobachtung.notiz, prompt: Text("z. B. nur an den unteren Blättern"), axis: .vertical).labelsHidden().lineLimit(2...6)
                    .accessibilityIdentifier("feld-notiz")
            }
            if !neu {
                Section {
                    Button("Beobachtung löschen", role: .destructive) {
                        do {
                            try GartenDienst(kontext: kontext).aendern(fall) { $0.beobachtungen.removeAll { $0.id == beobachtung.id } }
                            schliessen()
                        } catch { fehler = true }
                    }
                }
            }
        }
        .fehlerHinweis($fehler)
    }
}

private struct VerdachtFormular: View {
    let fall: Gesundheitsfall
    @State var verdacht: Verdacht
    let neu: Bool
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    var body: some View {
        FormularRahmen(titel: neu ? "Verdacht" : "Verdacht ändern", gueltig: verdacht.gueltig) {
            try GartenDienst(kontext: kontext).aendern(fall) { w in
                if let i = w.verdachte.firstIndex(where: { $0.id == verdacht.id }) { w.verdachte[i] = verdacht } else { w.verdachte.append(verdacht) }
            }
        } inhalt: {
            Section {
                EingabeZeile("Was vermutest du?", text: $verdacht.name, hinweis: "z. B. Blattläuse").accessibilityIdentifier("feld-verdacht")
                Picker("Art", selection: $verdacht.art) { ForEach(Ursachenart.allCases) { Text($0.bezeichnung).tag($0) } }
                Picker("Stand", selection: $verdacht.stand) { ForEach(Verdachtsstand.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-stand")
                EingabeZeile("Quelle", text: $verdacht.quelle, hinweis: "Buch, Webseite, Gärtnerei").accessibilityIdentifier("feld-quelle")
            } footer: {
                Text("„Bestätigt“ nur, wenn jemand mit Fachwissen es bestätigt hat oder es eindeutig ist, z. B. weil du die Tiere siehst.")
            }
            Section("Notiz") {
                TextField("Notiz", text: $verdacht.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
            if !neu {
                Section {
                    Button("Verdacht löschen", role: .destructive) {
                        do {
                            try GartenDienst(kontext: kontext).aendern(fall) { $0.verdachte.removeAll { $0.id == verdacht.id } }
                            schliessen()
                        } catch { fehler = true }
                    }
                }
            }
        }
        .fehlerHinweis($fehler)
    }
}

private struct MassnahmeFormular: View {
    let fall: Gesundheitsfall
    @State var massnahme: Massnahme
    let neu: Bool
    /// Es gibt sonst nur Pflanzenschutzmittel oder gar nichts.
    let nurChemisch: Bool
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    var body: some View {
        FormularRahmen(titel: neu ? "Maßnahme" : "Maßnahme ändern", gueltig: massnahme.gueltig && (massnahme.freigegeben || massnahme.erledigtAm == nil)) {
            try GartenDienst(kontext: kontext).aendern(fall) { w in
                if let i = w.massnahmen.firstIndex(where: { $0.id == massnahme.id }) { w.massnahmen[i] = massnahme } else { w.massnahmen.append(massnahme) }
            }
        } inhalt: {
            Section {
                Picker("Art", selection: $massnahme.art) { ForEach(Massnahmenart.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-massnahme")
                EingabeZeile("Was?", text: $massnahme.text, hinweis: "z. B. befallene Blätter abschneiden").accessibilityIdentifier("feld-massnahme")
            }
            if massnahme.art == .chemisch { pruefung }
            Section {
                Toggle("Erledigt", isOn: Binding(get: { massnahme.erledigtAm != nil }, set: { massnahme.erledigtAm = $0 ? .now : nil }))
                    .disabled(!massnahme.freigegeben && massnahme.erledigtAm == nil)
                    .accessibilityIdentifier("massnahme-erledigt")
                if let tag = massnahme.erledigtAm {
                    DatePicker("Am", selection: Binding(get: { tag }, set: { massnahme.erledigtAm = $0 }), in: ...Date(), displayedComponents: .date)
                    Picker("Wirkung", selection: $massnahme.wirkung) {
                        Text("Keine Angabe").tag(Wirkung?.none)
                        ForEach(Wirkung.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("wahl-wirkung")
                    EingabeZeile("Nebenwirkung", text: $massnahme.nebenwirkung, hinweis: "freiwillig")
                }
            } footer: {
                if !massnahme.freigegeben { Text("Erst nach der Prüfung oben lässt sich das Mittel als angewendet eintragen.") }
            }
            if !neu {
                Section {
                    Button("Maßnahme löschen", role: .destructive) {
                        do {
                            try GartenDienst(kontext: kontext).aendern(fall) { $0.massnahmen.removeAll { $0.id == massnahme.id } }
                            schliessen()
                        } catch { fehler = true }
                    }
                }
            }
        }
        .fehlerHinweis($fehler)
    }

    private var pruefung: some View {
        Section {
            if nurChemisch { LifeNotice(.warnung, "Prüfe zuerst vorbeugende, mechanische oder biologische Möglichkeiten.") }
            Toggle("Für diese Pflanze und diesen Zweck zugelassen", isOn: $massnahme.zulassungGeprueft).accessibilityIdentifier("pruefung-zulassung")
            Toggle("Etikett und Gebrauchsanleitung gelesen", isOn: $massnahme.etikettGelesen).accessibilityIdentifier("pruefung-etikett")
            EingabeZeile("Wartezeit laut Etikett", text: $massnahme.wartezeit, hinweis: "z. B. 7 Tage oder entfällt").accessibilityIdentifier("feld-wartezeit")
        } header: {
            Text("Vorher prüfen")
        } footer: {
            Text("Die App kennt keine Zulassungen und schätzt keine Wartezeit. Ob ein Mittel im Haus- und Kleingarten für diese Pflanze zugelassen ist, steht in der Datenbank des BVL. Menge, Abstand zu Gewässern und Schutzausrüstung stehen auf dem Etikett.")
        }
    }
}

private struct NachkontrolleFormular: View {
    let fall: Gesundheitsfall
    @Environment(\.modelContext) private var kontext
    @State private var tag = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now

    var body: some View {
        FormularRahmen(titel: "Nachkontrolle planen", gueltig: true) {
            try GartenDienst(kontext: kontext).nachkontrolle(fall, am: tag)
        } inhalt: {
            Section {
                DatePicker("Am", selection: $tag, in: Date()..., displayedComponents: .date)
            } footer: {
                Text("Die Nachkontrolle erscheint bei den Arbeiten und erinnert dich wie jede andere Arbeit.")
            }
        }
    }
}

private struct AbschlussFormular: View {
    let fall: Gesundheitsfall
    @Environment(\.modelContext) private var kontext
    @State private var ausgang = Fallausgang.gesund
    @State private var tag = Date()

    var body: some View {
        FormularRahmen(titel: "Fall abschließen", gueltig: true) {
            try GartenDienst(kontext: kontext).aendern(fall) { (w: inout Fallwerte) in (w.abgeschlossenAm, w.ausgang) = (tag, ausgang) }
        } inhalt: {
            Section {
                Picker("Ergebnis", selection: $ausgang) { ForEach(Fallausgang.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-ausgang")
                DatePicker("Am", selection: $tag, in: fall.werte.begonnenAm...Date(), displayedComponents: .date)
            } footer: {
                Text("Der Fall bleibt mit allen Beobachtungen erhalten. Taucht es wieder auf, kannst du ihn wieder öffnen.")
            }
        }
    }
}
