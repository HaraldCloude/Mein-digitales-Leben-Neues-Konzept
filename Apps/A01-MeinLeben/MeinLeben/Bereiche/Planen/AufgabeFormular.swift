// Mein Leben – Aufgabe eintragen oder ändern, Vorlage wählen (Etappe ML2).

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct AufgabeFormular: View {
    let aufgabe: Aufgabe?
    @Environment(\.modelContext) private var kontext
    @State private var entwurf: AufgabeEntwurf

    /// - Parameter faelligAm: Vorauswahl für eine neue Aufgabe; `nil` = ohne Termin.
    init(aufgabe: Aufgabe?, faelligAm: Date?) {
        self.aufgabe = aufgabe
        _entwurf = State(initialValue: aufgabe.map(AufgabeEntwurf.init) ?? AufgabeEntwurf(faelligAm: faelligAm))
    }

    var body: some View {
        FormularRahmen(titel: aufgabe == nil ? "Neue Aufgabe" : "Aufgabe bearbeiten", gueltig: entwurf.gueltig) {
            try AufgabenDienst(kontext: kontext).sichern(entwurf, in: aufgabe)
        } inhalt: {
            Section {
                EingabeZeile("Titel", text: $entwurf.titel, hinweis: "z. B. Müll rausbringen")
                    .accessibilityIdentifier("feld-titel")
                if aufgabe == nil {
                    NavigationLink("Aus Vorlage") { VorlagenWahl(entwurf: $entwurf) }
                        .accessibilityIdentifier("aus-vorlage")
                }
            }
            Section {
                if !entwurf.brauchtTermin {
                    Toggle("Mit Termin", isOn: $entwurf.mitTermin).accessibilityIdentifier("schalter-termin")
                }
                if entwurf.mitTermin || entwurf.brauchtTermin {
                    DatePicker(entwurf.brauchtTermin ? "Nächstes Mal am" : "Fällig am", selection: $entwurf.faelligAm, displayedComponents: .date)
                }
                RhythmusFelder(takt: $entwurf.takt, bezugstag: entwurf.faelligAm)
                if entwurf.takt.rhythmus.hoechsterAbstand != nil {
                    Picker("Zählt ab", selection: $entwurf.abErledigung) {
                        Text("festem Termin").tag(false)
                        Text("dem Abhaken").tag(true)
                    }
                    .accessibilityIdentifier("wahl-grundlage")
                }
            } footer: {
                Text(erklaerung)
            }
            Section {
                Picker("Priorität", selection: $entwurf.prioritaet) {
                    ForEach(Prioritaet.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-prioritaet")
                Picker("Kategorie", selection: $entwurf.kategorie) {
                    ForEach(Aufgabenkategorie.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-kategorie")
                Stepper(value: $entwurf.dauer, in: 5...480, step: 5) {
                    LabeledContent("Geschätzte Dauer", value: "\(entwurf.dauer) Minuten")
                }
            }
            Section("Schritte") {
                ForEach($entwurf.checkliste) { $punkt in
                    HStack {
                        TextField("Schritt", text: $punkt.titel)
                        Button("Schritt entfernen", systemImage: "minus.circle") { entwurf.checkliste.removeAll { $0.id == punkt.id } }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                }
                Button("Schritt hinzufügen", systemImage: "plus") { entwurf.checkliste.append(Checkpunkt(titel: "")) }
                    .accessibilityIdentifier("schritt-hinzufuegen")
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, axis: .vertical)
                    .lineLimit(3...8)
                    .accessibilityIdentifier("feld-notiz")
            }
        }
    }

    private var erklaerung: String {
        switch entwurf.takt.rhythmus {
        case .einmalig: entwurf.mitTermin ? "" : "Aufgaben ohne Termin findest du in der Ansicht „Ohne Termin“."
        case .tage, .wochen, .monate: entwurf.abErledigung ? "Der nächste Termin zählt ab dem Tag, an dem du abhakst."
            : "Der Takt bleibt fest, auch wenn du früher oder später abhakst."
        case .wochentage: entwurf.takt.wochentage.isEmpty ? "Bitte wähle mindestens einen Wochentag."
            : "Die Wochentage bleiben fest, auch wenn du früher oder später abhakst."
        case .jaehrlich: "Das Datum bleibt fest, auch wenn du früher oder später abhakst."
        }
    }
}

/// Eigene und mitgelieferte Vorlagen. Antippen füllt die Felder; alles lässt sich danach ändern.
private struct VorlagenWahl: View {
    @Binding var entwurf: AufgabeEntwurf
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var zurueck
    @Query(sort: \Aufgabenvorlage.titel) private var eigene: [Aufgabenvorlage]
    @State private var fehler = false

    var body: some View {
        List {
            Section {
                ForEach(eigene) { vorlage in
                    HStack {
                        knopf(vorlage.titel) { entwurf.uebernehmen(vorlage) }
                        Button("Vorlage „\(vorlage.titel)“ löschen", systemImage: "trash") {
                            do { try AufgabenDienst(kontext: kontext).loeschen(vorlage) } catch { fehler = true }
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .frame(minWidth: 44, minHeight: 44)
                    }
                }
            } header: {
                Text("Eigene Vorlagen")
            } footer: {
                if eigene.isEmpty { Text("Öffne eine Aufgabe und wähle „Als Vorlage sichern“.") }
            }
            ForEach(Vorlagenkatalog.gruppen, id: \.kategorie) { gruppe in
                Section(gruppe.kategorie.bezeichnung) {
                    ForEach(gruppe.vorlagen) { vorlage in knopf(vorlage.titel) { entwurf.uebernehmen(vorlage) } }
                }
            }
        }
        .navigationTitle("Vorlagen")
        .fehlerHinweis($fehler)
    }

    private func knopf(_ titel: String, _ aktion: @escaping () -> Void) -> some View {
        Button {
            aktion()
            zurueck()
        } label: {
            Text(titel).foregroundStyle(Color.primary).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("vorlage-\(titel)")
    }
}
