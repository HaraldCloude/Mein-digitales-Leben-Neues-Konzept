// LifeDesign – Bausteine für Eingabe-Fenster (aus Mein Garten MG1, gemeinsam seit Mein Leben ML2).

import SwiftUI

/// Beschriftung links, Eingabe rechts: So bleibt auch bei ausgefüllten Feldern klar, was wo steht.
public struct EingabeZeile: View {
    let titel: String
    @Binding var text: String
    let hinweis: String
    @FocusState private var aktiv: Bool

    public init(_ titel: String, text: Binding<String>, hinweis: String = "") {
        self.titel = titel
        _text = text
        self.hinweis = hinweis
    }

    public var body: some View {
        LabeledContent(titel) {
            TextField(titel, text: $text, prompt: Text(hinweis))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .focused($aktiv)
        }
        // Auch ein Tipp auf die Beschriftung öffnet die Eingabe; bei großer Schrift steht sie über dem Feld.
        .contentShape(.rect)
        .onTapGesture { aktiv = true }
    }
}

/// Gemeinsamer Rahmen der Eingabe-Fenster: „Abbrechen“ verwirft, „Sichern“ speichert und schließt.
public struct FormularRahmen<Inhalt: View>: View {
    let titel: String
    let gueltig: Bool
    let sichern: () throws -> Void
    let inhalt: Inhalt
    @Environment(\.dismiss) private var schliessen
    @State private var fehler = false

    public init<Ergebnis>(titel: String, gueltig: Bool, sichern: @escaping () throws -> Ergebnis, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.gueltig = gueltig
        self.sichern = { _ = try sichern() }
        self.inhalt = inhalt()
    }

    public var body: some View {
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

extension View {
    /// Zeigt, wenn Speichern oder Löschen nicht geklappt hat.
    public func fehlerHinweis(_ fehler: Binding<Bool>) -> some View {
        alert("Das hat nicht geklappt", isPresented: fehler) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Die Änderung wurde nicht gespeichert. Bitte versuche es noch einmal.")
        }
    }
}
