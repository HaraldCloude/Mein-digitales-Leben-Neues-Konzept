// Mein Garten – Beet anlegen oder ändern.

import LifeDesign
import SwiftData
import SwiftUI

struct BeetFormular: View {
    let beet: Beet?
    @Environment(\.modelContext) private var kontext
    @State private var entwurf: BeetEntwurf

    init(beet: Beet?) {
        self.beet = beet
        _entwurf = State(initialValue: beet.map(BeetEntwurf.init) ?? BeetEntwurf())
    }

    var body: some View {
        FormularRahmen(titel: beet == nil ? "Neues Beet" : "Beet bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: beet)
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Hochbeet Süd")
                    .accessibilityIdentifier("feld-name")
                Picker("Art", selection: $entwurf.art) {
                    ForEach(BeetArt.allCases) { Text($0.bezeichnung).tag($0) }
                }
            }
            Section {
                Picker("Lage", selection: $entwurf.lage) {
                    Text("Keine Angabe").tag(BeetLage?.none)
                    ForEach(BeetLage.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                EingabeZeile("Größe in m²", text: $entwurf.groesse, hinweis: "freiwillig")
                    .accessibilityIdentifier("feld-groesse")
                    .zahlenTastatur(mitKomma: true)
                if !entwurf.groesseGueltig {
                    LifeNotice(.warnung, "Bitte gib die Größe als Zahl ein, z. B. 2,5.")
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(2...6)
            }
        }
    }
}

/// Beschriftung links, Eingabe rechts: So bleibt auch bei ausgefüllten Feldern klar, was wo steht.
struct EingabeZeile: View {
    let titel: String
    @Binding var text: String
    let hinweis: String

    init(_ titel: String, text: Binding<String>, hinweis: String = "") {
        self.titel = titel
        _text = text
        self.hinweis = hinweis
    }

    var body: some View {
        LabeledContent(titel) {
            TextField(titel, text: $text, prompt: Text(hinweis))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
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

/// Gemeinsamer Rahmen der Eingabe-Fenster: „Abbrechen“ verwirft, „Sichern“ speichert und schließt.
struct FormularRahmen<Inhalt: View>: View {
    let titel: String
    let gueltig: Bool
    let sichern: () throws -> Void
    let inhalt: Inhalt
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    init<Ergebnis>(titel: String, gueltig: Bool, sichern: @escaping () throws -> Ergebnis, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.gueltig = gueltig
        self.sichern = { _ = try sichern() }
        self.inhalt = inhalt()
    }

    var body: some View {
        NavigationStack {
            Form { inhalt }
                .formStyle(.grouped)
                .navigationTitle(titel)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Sichern") {
                            do {
                                try sichern()
                                schliessen()
                            } catch { fehler = true }
                        }
                        .disabled(!gueltig)
                        .accessibilityIdentifier("sichern")
                    }
                }
                .fehlerHinweis($fehler)
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 460)
        #endif
    }
}
