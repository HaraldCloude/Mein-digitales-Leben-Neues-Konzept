// Mein Garten – Beet anlegen oder ändern.

import LifeDesign
import SwiftData
import SwiftUI

struct BeetFormular: View {
    let beet: Beet?
    @Environment(\.modelContext) private var kontext
    @Query private var alleGaerten: [Garten]
    @Query(sort: \Beetvorlage.name) private var vorlagen: [Beetvorlage]
    @State private var entwurf: BeetEntwurf

    /// - Parameters garten, bereich: Vorauswahl für ein neues Beet.
    init(beet: Beet?, garten: UUID? = nil, bereich: UUID? = nil) {
        self.beet = beet
        _entwurf = State(initialValue: beet.map(BeetEntwurf.init) ?? BeetEntwurf(garten: garten, bereich: bereich))
    }

    /// Wählbar sind offene Gärten und der, in dem das Beet schon liegt.
    private var gaerten: [Garten] { alleGaerten.filter { !$0.archiviert || $0.kennung == entwurf.garten }.nachFavorit() }

    var body: some View {
        let bereiche = gaerten.first { $0.kennung == entwurf.garten }?.obersteBereiche.alsBaum() ?? []
        FormularRahmen(titel: beet == nil ? "Neues Beet" : "Beet bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: beet)
        } inhalt: {
            if beet == nil { vorlagenWahl }
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Hochbeet Süd")
                    .accessibilityIdentifier("feld-name")
                NavigationLink {
                    MehrfachListe(titel: "Typen", auswahl: $entwurf.typen,
                                  gruppen: BeetTyp.Merkmal.allCases.map { ($0.rawValue, $0.typen) })
                } label: {
                    LabeledContent("Typen", value: auswahlText(entwurf.typen))
                }
                .accessibilityIdentifier("wahl-typen")
                EingabeZeile("Nutzung", text: $entwurf.ziel, hinweis: "z. B. Salat und Kräuter")
                Toggle("Favorit", isOn: $entwurf.favorit)
            }
            Section("Ort") {
                if gaerten.count > 1 {
                    Picker("Garten", selection: $entwurf.garten) {
                        ForEach(gaerten) { Text($0.name).tag(Optional($0.kennung)) }
                    }
                    .onChange(of: entwurf.garten) { entwurf.bereich = nil }
                    .accessibilityIdentifier("wahl-garten")
                }
                if !bereiche.isEmpty {
                    Picker("Bereich", selection: $entwurf.bereich) {
                        Text("Ohne Bereich").tag(UUID?.none)
                        ForEach(bereiche, id: \.bereich.kennung) { Text($0.bereich.name).tag(Optional($0.bereich.kennung)) }
                    }
                    .accessibilityIdentifier("wahl-bereich")
                }
                LichtWahl(titel: "Lage", auswahl: $entwurf.lage)
                EingabeZeile("Zugang", text: $entwurf.zugang, hinweis: "freiwillig")
            }
            Section("Maße") {
                GroessenZeile(text: $entwurf.groesse, gueltig: entwurf.groesseGueltig)
                EingabeZeile("Höhe in cm", text: $entwurf.hoehe, hinweis: "freiwillig")
                    .zahlenTastatur(mitKomma: true)
                if !entwurf.hoeheGueltig { LifeNotice(.warnung, "Bitte gib die Höhe als Zahl ein, z. B. 80.") }
            }
            NotizAbschnitt(text: $entwurf.notiz)
        }
    }

    private var vorlagenWahl: some View {
        Section {
            Menu {
                if !vorlagen.isEmpty {
                    Section("Eigene") {
                        ForEach(vorlagen) { vorlage in Button(vorlage.name) { entwurf.anwenden(vorlage) } }
                    }
                }
                Section("Mitgeliefert") {
                    ForEach(MitgelieferteVorlage.alle) { vorlage in Button(vorlage.name) { entwurf.anwenden(vorlage) } }
                }
            } label: {
                // Die ganze Zeile öffnet die Auswahl, nicht nur der Text.
                HStack {
                    Text("Vorlage wählen")
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.footnote).accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .accessibilityIdentifier("wahl-vorlage")
        } footer: {
            Text("Freiwillig. Eine Vorlage füllt nur Felder aus, du kannst alles ändern.")
        }
    }
}

extension View {
    /// Ziffernblock auf dem iPhone. Auf dem iPad wäre er ein schwebendes Fenster, das den ersten Tipp auf
    /// „Sichern“ verschluckt; dort erscheint deshalb die normale Tastatur mit den Zahlen.
    func zahlenTastatur(mitKomma: Bool) -> some View {
        #if os(iOS)
        keyboardType(UIDevice.current.userInterfaceIdiom == .pad ? .numbersAndPunctuation : mitKomma ? .decimalPad : .numberPad)
        #else
        self
        #endif
    }
}
