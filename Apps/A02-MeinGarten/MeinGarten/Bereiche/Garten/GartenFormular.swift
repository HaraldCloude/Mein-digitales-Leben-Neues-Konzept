// Mein Garten – Garten oder Gartenbereich anlegen und ändern, Etappe MG4.

import LifeDesign
import SwiftData
import SwiftUI

struct GartenFormular: View {
    let garten: Garten?
    @Environment(\.modelContext) private var kontext
    @Environment(\.gartenWetter) private var wetter
    @State private var entwurf: GartenEntwurf

    init(garten: Garten?) {
        self.garten = garten
        _entwurf = State(initialValue: garten.map(GartenEntwurf.init) ?? GartenEntwurf())
    }

    /// Orte, die Mein Wetter heute gemeldet hat, und der schon gewählte.
    private var orte: [String] { Set(wetter.infos.map(\.ort) + [entwurf.wetterort].compactMap(\.self)).sorted() }

    var body: some View {
        FormularRahmen(titel: garten == nil ? "Neuer Garten" : "Garten bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: garten)
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Hausgarten").accessibilityIdentifier("feld-name")
                NavigationLink {
                    MehrfachListe(titel: "Art", auswahl: $entwurf.arten, gruppen: [(nil, GartenArt.allCases)])
                } label: {
                    LabeledContent("Art", value: auswahlText(entwurf.arten))
                }
                .accessibilityIdentifier("wahl-gartenart")
                GroessenZeile(text: $entwurf.groesse, gueltig: entwurf.groesseGueltig)
                Toggle("Favorit", isOn: $entwurf.favorit)
            } footer: {
                Text("Favoriten stehen oben. Der erste Garten ist bei neuen Beeten vorausgewählt.")
            }
            Section("Standort") {
                EingabeZeile("Adresse", text: $entwurf.adresse, hinweis: "freiwillig")
                LichtWahl(titel: "Licht", auswahl: $entwurf.licht)
                Picker("Ausrichtung", selection: $entwurf.ausrichtung) {
                    Text("Keine Angabe").tag(Himmelsrichtung?.none)
                    ForEach(Himmelsrichtung.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                EingabeZeile("Wind und Mikroklima", text: $entwurf.mikroklima, hinweis: "freiwillig")
                EingabeZeile("Zugang", text: $entwurf.zugang, hinweis: "freiwillig")
            }
            Section {
                Picker("Wetterort", selection: $entwurf.wetterort) {
                    Text("Nicht zugeordnet").tag(String?.none)
                    ForEach(orte, id: \.self) { Text($0).tag(Optional($0)) }
                }
                .accessibilityIdentifier("wahl-wetterort")
            } footer: {
                Text(orte.isEmpty ? "Gib in Mein Wetter einem Ort die Rolle „Garten“, dann kannst du ihn hier wählen."
                     : "Frost und Gießempfehlung kommen dann von diesem Ort aus Mein Wetter.")
            }
            NotizAbschnitt(text: $entwurf.notiz)
        }
    }
}

struct BereichFormular: View {
    let bereich: Gartenbereich?
    let garten: Garten
    @Environment(\.modelContext) private var kontext
    @State private var entwurf: BereichEntwurf

    init(bereich: Gartenbereich?, garten: Garten, eltern: UUID? = nil) {
        self.bereich = bereich
        self.garten = garten
        _entwurf = State(initialValue: bereich.map(BereichEntwurf.init) ?? BereichEntwurf(eltern: eltern))
    }

    var body: some View {
        let gesperrt = bereich?.mitNachfahren ?? []
        let moeglich = garten.obersteBereiche.alsBaum().filter { !gesperrt.contains($0.bereich.kennung) }
        FormularRahmen(titel: bereich == nil ? "Neuer Bereich" : "Bereich bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: bereich, garten: garten)
        } inhalt: {
            Section {
                Picker("Art", selection: $entwurf.art) {
                    ForEach(BereichsArt.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-bereichsart")
                EingabeZeile("Name", text: $entwurf.name,
                             hinweis: entwurf.art == .sonstiges ? "z. B. Spielecke" : entwurf.art.bezeichnung)
                    .accessibilityIdentifier("feld-name")
                if !moeglich.isEmpty {
                    Picker("Liegt in", selection: $entwurf.eltern) {
                        Text(garten.name).tag(UUID?.none)
                        ForEach(moeglich, id: \.bereich.kennung) { Text($0.bereich.name).tag(Optional($0.bereich.kennung)) }
                    }
                }
            }
            Section {
                GroessenZeile(text: $entwurf.groesse, gueltig: entwurf.groesseGueltig)
                LichtWahl(titel: "Licht", auswahl: $entwurf.licht)
            }
            NotizAbschnitt(text: $entwurf.notiz)
        }
    }
}

// MARK: - Bausteine der Formulare

func auswahlText<Wert: Mehrfachauswahl>(_ auswahl: Set<Wert>) -> String {
    auswahl.isEmpty ? "Keine Angabe" : Wert.allCases.filter(auswahl.contains).map(\.bezeichnung).joined(separator: ", ")
}

/// Liste zum Ankreuzen, mehrere Werte möglich.
struct MehrfachListe<Wert: Mehrfachauswahl>: View {
    let titel: String
    @Binding var auswahl: Set<Wert>
    let gruppen: [(titel: String?, werte: [Wert])]

    var body: some View {
        Form {
            ForEach(gruppen.indices, id: \.self) { i in
                Section(gruppen[i].titel ?? "") {
                    ForEach(gruppen[i].werte) { wert in
                        Toggle(wert.bezeichnung, isOn: Binding { auswahl.contains(wert) } set: {
                            if $0 { auswahl.insert(wert) } else { auswahl.remove(wert) }
                        })
                        .accessibilityIdentifier("wert-\(wert.rawValue)")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(titel)
    }
}

struct GroessenZeile: View {
    @Binding var text: String
    let gueltig: Bool

    var body: some View {
        EingabeZeile("Größe in m²", text: $text, hinweis: "freiwillig")
            .accessibilityIdentifier("feld-groesse")
            .zahlenTastatur(mitKomma: true)
        if !gueltig { LifeNotice(.warnung, "Bitte gib die Größe als Zahl ein, z. B. 2,5.") }
    }
}

struct LichtWahl: View {
    let titel: String
    @Binding var auswahl: BeetLage?

    var body: some View {
        Picker(titel, selection: $auswahl) {
            Text("Keine Angabe").tag(BeetLage?.none)
            ForEach(BeetLage.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
        }
    }
}

struct NotizAbschnitt: View {
    @Binding var text: String

    var body: some View {
        Section("Notiz") {
            TextField("Notiz", text: $text, prompt: Text("freiwillig"), axis: .vertical)
                .labelsHidden()
                .lineLimit(2...6)
        }
    }
}
