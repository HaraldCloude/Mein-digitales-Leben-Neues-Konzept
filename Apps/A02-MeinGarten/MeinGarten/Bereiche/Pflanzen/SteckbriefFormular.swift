// Mein Garten – eigenen Steckbrief anlegen oder einen mitgelieferten anpassen, Etappe MG5 (D117).
// Angaben kommen von Hand, aus dem Internet (nur auf Knopfdruck) oder aus einem eingefügten Text.

import LifeConnect
import LifeDesign
import SwiftData
import SwiftUI

extension EnvironmentValues {
    /// Im Betrieb Wikipedia und Wikidata, in Oberflächen-Tests erfundene Antworten.
    @Entry var pflanzenauskunft: any Pflanzenauskunft = WikipediaPflanzenauskunft()
}

struct SteckbriefFormular: View {
    let neu: Bool
    private let nachSichern: () -> Void
    @Environment(\.modelContext) private var kontext
    @Query private var eigene: [EigenerSteckbrief]
    @State private var entwurf: SteckbriefEntwurf

    init(steckbrief: Steckbrief?) {
        neu = steckbrief == nil
        nachSichern = {}
        _entwurf = State(initialValue: steckbrief.map(SteckbriefEntwurf.init) ?? SteckbriefEntwurf())
    }

    /// Neuer Steckbrief mit schon ausgefüllten Angaben, z. B. nach der Bestimmung per Foto.
    init(vorausgefuellt: Steckbrief, nachSichern: @escaping () -> Void) {
        neu = true
        self.nachSichern = nachSichern
        _entwurf = State(initialValue: SteckbriefEntwurf(vorausgefuellt))
    }

    var body: some View {
        FormularRahmen(titel: neu ? "Neuer Steckbrief" : "Steckbrief bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern([entwurf.steckbrief])
            nachSichern()
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Kapuzinerkresse").accessibilityIdentifier("feld-name")
                if neu, let schon = Bibliothek(eigene: eigene).finde(entwurf.name) {
                    LifeNotice(.info, "„\(schon.name)“ steht schon in der Bibliothek.")
                }
            }
            Section {
                NavigationLink("Im Internet nachschlagen") { NachschlagenSeite(entwurf: $entwurf) }.accessibilityIdentifier("nachschlagen")
                NavigationLink("Text einer Gärtnerei einfügen") { TextEinfuegenSeite(entwurf: $entwurf) }.accessibilityIdentifier("text-einfuegen")
            } footer: {
                Text("Die App schlägt Angaben vor. Übernommen wird nur, was du auswählst.")
            }
            Section("Pflanze") {
                feld(.botanisch, "z. B. Tropaeolum majus")
                feld(.familie)
                feld(.weitereNamen, "mit Komma getrennt")
                wahl(.gruppe, Pflanzengruppe.allCases.map(\.bezeichnung), leer: false)
                wahl(.lebensdauer, Lebensdauer.allCases.map(\.bezeichnung))
                feld(.hoehe, "z. B. 30 bis 120 cm")
                feld(.bluete, "z. B. Juli bis Oktober")
                wahl(.licht, Lichtbedarf.allCases.map(\.bezeichnung))
                wahl(.wasser, Wasserbedarf.allCases.map(\.bezeichnung))
            }
            Section {
                feld(.abstand, "z. B. 40 cm")
                feld(.vorkultur, mitgeliefert(.vorkultur) ?? "z. B. Februar bis März")
                feld(.aussaat, mitgeliefert(.aussaat) ?? "z. B. April bis Mai")
                feld(.pflanzung, mitgeliefert(.pflanzung) ?? "z. B. Mai")
                feld(.ernte, mitgeliefert(.ernte) ?? "z. B. Juli bis September")
                feld(.boden)
                feld(.schnitt)
                feld(.winterhaerte)
            } header: {
                Text("Anbau und Pflege")
            } footer: {
                Text("Vorziehen heißt: drinnen säen. Was du einträgst, gilt statt der mitgelieferten Angabe.")
            }
            Section {
                feld(.bluetenfarben, "z. B. weiß, rosa")
                wahl(.laub, Laubart.allCases.map(\.bezeichnung))
                feld(.winterbild, "z. B. Samenstände bleiben")
                feld(.dichte, "z. B. 6")
                feld(.geselligkeit, "I bis V")
                feld(.lebensbereich, "z. B. GR 2")
            } header: {
                Text("Gestaltung")
            } footer: {
                Text("Stück je m², Geselligkeit und Lebensbereich stehen oft auf dem Etikett oder im Katalog einer Staudengärtnerei.")
            }
            Section("Beetplanung") {
                feld(.anbaupause, Anbauangaben(entwurf.basis).pausenText ?? "z. B. 4 Jahre")
                feld(.guteNachbarn, "mit Komma getrennt")
                feld(.schlechteNachbarn, "mit Komma getrennt")
            }
            Section("Quelle") {
                feld(.quelle, "z. B. Gärtnerei")
                feld(.quelleLink, "https://…")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf[.notiz], prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }

    private func mitgeliefert(_ schritt: Anbauschritt) -> String? { Anbauangaben(entwurf.basis).text(schritt) }

    @ViewBuilder
    private func feld(_ feld: Steckbrieffeld, _ hinweis: String = "unbekannt") -> some View {
        EingabeZeile(feld.bezeichnung, text: $entwurf[feld], hinweis: hinweis).accessibilityIdentifier("feld-\(feld.rawValue)")
        if !entwurf.feldGueltig(feld) { LifeNotice(.warnung, "Das versteht die App nicht. Bitte schreib es so: \(Self.beispiel(feld))") }
    }

    private static func beispiel(_ feld: Steckbrieffeld) -> String {
        switch feld {
        case .hoehe: "30 bis 120 cm"
        case .abstand: "40 cm"
        case .anbaupause: "4 Jahre"
        case .bluetenfarben: "weiß, rosa"
        case .dichte: "6"
        case .geselligkeit: "II"
        case .quelleLink: "https://www.beispiel.de"
        default: "Juli bis Oktober"
        }
    }

    private func wahl(_ feld: Steckbrieffeld, _ werte: [String], leer: Bool = true) -> some View {
        Picker(feld.bezeichnung, selection: $entwurf[feld]) {
            if leer { Text("unbekannt").tag("") }
            ForEach(werte, id: \.self) { Text($0).tag($0) }
        }
    }
}

/// Vorschläge zum An- und Abwählen. Was schon im Steckbrief steht, ist zunächst nicht gewählt.
private struct Vorschlagsliste: View {
    let angaben: [Angabe]
    let entwurf: SteckbriefEntwurf
    let uebernehmen: ([Angabe]) -> Void
    @State private var gewaehlt: Set<Steckbrieffeld>

    init(angaben: [Angabe], entwurf: SteckbriefEntwurf, uebernehmen: @escaping ([Angabe]) -> Void) {
        self.angaben = angaben
        self.entwurf = entwurf
        self.uebernehmen = uebernehmen
        _gewaehlt = State(initialValue: Set(angaben.map(\.feld).filter { entwurf[$0].isEmpty }))
    }

    var body: some View {
        Section {
            ForEach(angaben) { angabe in
                Toggle(isOn: Binding(get: { gewaehlt.contains(angabe.feld) },
                                     set: { if $0 { gewaehlt.insert(angabe.feld) } else { gewaehlt.remove(angabe.feld) } })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(angabe.feld.bezeichnung): \(angabe.wert)")
                        if !entwurf[angabe.feld].isEmpty, entwurf[angabe.feld] != angabe.wert {
                            Text("Bisher: \(entwurf[angabe.feld])").font(.footnote)
                        }
                        if angabe.beleg != angabe.wert { Text(angabe.beleg).font(.footnote).foregroundStyle(.secondary) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("vorschlag-\(angabe.feld.rawValue)")
            }
            Button("Auswahl übernehmen") { uebernehmen(angaben.filter { gewaehlt.contains($0.feld) }) }
                .disabled(gewaehlt.isEmpty)
                .accessibilityIdentifier("vorschlaege-uebernehmen")
        } header: {
            Text("Gefundene Angaben")
        } footer: {
            Text("Bitte vergleiche die Vorschläge mit der Textstelle. Gespeichert wird erst mit „Sichern“.")
        }
    }
}

private struct NachschlagenSeite: View {
    @Binding var entwurf: SteckbriefEntwurf
    @Environment(\.pflanzenauskunft) private var auskunft
    @Environment(\.dismiss) private var schliessen
    @State private var suchtext = ""
    @State private var laedt = false
    @State private var treffer: [Pflanzentreffer]?
    @State private var fund: (treffer: Pflanzentreffer, artikel: Pflanzenartikel, angaben: [Angabe])?
    @State private var meldung: String?

    var body: some View {
        Form {
            Section {
                EingabeZeile("Pflanze", text: $suchtext, hinweis: "Name").accessibilityIdentifier("suchbegriff")
                Button("Nachschlagen") { suchen() }
                    .disabled(laedt || suchtext.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("suche-starten")
                if laedt { ProgressView().frame(maxWidth: .infinity) }
                if let meldung { LifeNotice(.warnung, meldung) }
            } footer: {
                Text("Beim Tippen auf „Nachschlagen“ geht nur dieser Name an Wikipedia und Wikidata, sonst nichts aus deinem Garten.")
            }
            if let fund {
                Section("Artikel") {
                    if let adresse = Pflanzenartikel.adresse(titel: fund.artikel.titel, stand: fund.artikel.stand) {
                        Link("Wikipedia: \(fund.artikel.titel)", destination: adresse)
                    }
                    Button("Andere Pflanze wählen") { self.fund = nil }
                }
                Vorschlagsliste(angaben: fund.angaben, entwurf: entwurf) { angaben in
                    entwurf.uebernehmen(angaben)
                    entwurf.merken(wikipedia: fund.artikel.titel, stand: fund.artikel.stand, wikidata: fund.treffer.wikidata)
                    if entwurf.name.isEmpty { entwurf.name = fund.treffer.titel }
                    schliessen()
                }
            } else if let treffer {
                Section("Gefunden") {
                    if treffer.isEmpty { Text("Keine passende Pflanze. Versuche den botanischen Namen oder einen anderen Namen.") }
                    ForEach(treffer) { t in
                        Button { laden(t) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.titel).foregroundStyle(.primary)
                                if !t.botanisch.isEmpty { Text(t.botanisch).font(.subheadline).italic().foregroundStyle(.secondary) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .disabled(laedt)
                        .accessibilityIdentifier("treffer-\(t.titel)")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Nachschlagen")
        .onAppear { if suchtext.isEmpty { suchtext = entwurf.name } }
    }

    private func suchen() {
        fund = nil
        treffer = nil
        abrufen { treffer = try await auskunft.suchen(suchtext) }
    }

    private func laden(_ t: Pflanzentreffer) {
        abrufen {
            let artikel = try await auskunft.artikel(t)
            fund = (t, artikel, Angabenleser.lesen(artikel, treffer: t))
        }
    }

    private func abrufen(_ arbeit: @escaping @MainActor () async throws -> Void) {
        laedt = true
        meldung = nil
        Task {
            do { try await arbeit() } catch {
                meldung = error as? WetterFehler == .keineVerbindung
                    ? "Keine Verbindung zum Internet. Du kannst die Angaben auch von Hand eintragen."
                    : "Wikipedia antwortet gerade nicht. Bitte versuche es später noch einmal."
            }
            laedt = false
        }
    }
}

private struct TextEinfuegenSeite: View {
    @Binding var entwurf: SteckbriefEntwurf
    @Environment(\.dismiss) private var schliessen
    @State private var text = ""
    @State private var link = ""
    @State private var angaben: [Angabe]?

    private var linkGueltig: Bool { link.isEmpty || Angabenleser.pruefen(.quelleLink, link) != nil }

    var body: some View {
        Form {
            Section {
                TextField("Beschreibung", text: $text, prompt: Text("Beschreibung hier einfügen"), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(5...12)
                    .accessibilityIdentifier("einfuegetext")
                EingabeZeile("Link", text: $link, hinweis: "freiwillig, https://…").accessibilityIdentifier("einfuegelink")
                if !linkGueltig { LifeNotice(.warnung, "Bitte füge die ganze Adresse ein, sie beginnt mit https://") }
                Button("Angaben suchen") { angaben = Angabenleser.lesen(text) }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !linkGueltig)
                    .accessibilityIdentifier("angaben-suchen")
            } footer: {
                Text("Kopiere die Beschreibung von der Produktseite. Die App ruft die Seite nicht auf und speichert nicht den Text, nur die gewählten Werte und den Link.")
            }
            if let angaben {
                if angaben.isEmpty {
                    Section { Text("In diesem Text hat die App keine Angaben erkannt. Du kannst sie von Hand eintragen.") }
                } else {
                    Vorschlagsliste(angaben: angaben, entwurf: entwurf) { auswahl in
                        entwurf.uebernehmen(auswahl)
                        if !link.isEmpty {
                            entwurf[.quelleLink] = link
                            if entwurf[.quelle].isEmpty, let host = URL(string: link)?.host() { entwurf[.quelle] = host }
                        }
                        schliessen()
                    }
                    .id(text)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Text einfügen")
        .onChange(of: text) { angaben = nil }
    }
}
