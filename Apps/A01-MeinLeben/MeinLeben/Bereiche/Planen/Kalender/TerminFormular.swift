// Mein Leben – eigenen Termin eintragen oder ändern (Etappe ML3).

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct TerminFormular: View {
    let termin: Kalendertermin?
    let umfang: Serienumfang
    let vorkommen: Date?
    let gesichert: () -> Void
    @Environment(\.modelContext) private var kontext
    @State private var entwurf: TerminEntwurf

    init(tag: Date) {
        (termin, umfang, vorkommen, gesichert) = (nil, .alle, nil, {})
        _entwurf = State(initialValue: TerminEntwurf(tag: tag))
    }

    /// - Parameter vorkommen: Anfang des angetippten Termins einer Serie.
    init(termin: Kalendertermin, umfang: Serienumfang, vorkommen: Date, gesichert: @escaping () -> Void) {
        (self.termin, self.umfang, self.vorkommen, self.gesichert) = (termin, umfang, vorkommen, gesichert)
        _entwurf = State(initialValue: TerminEntwurf(termin, vorkommen: umfang == .alle ? nil : vorkommen))
    }

    var body: some View {
        FormularRahmen(titel: termin == nil ? "Neuer Termin" : "Termin bearbeiten", gueltig: entwurf.gueltig()) {
            try TerminDienst(kontext: kontext).sichern(entwurf, in: termin, umfang: umfang, vorkommen: vorkommen)
            gesichert()
        } inhalt: {
            Section {
                EingabeZeile("Titel", text: $entwurf.titel, hinweis: "z. B. Friseur").accessibilityIdentifier("feld-termintitel")
                EingabeZeile("Ort", text: $entwurf.ort, hinweis: "freiwillig").accessibilityIdentifier("feld-ort")
            }
            Section {
                Toggle("Ganztägig", isOn: $entwurf.ganztaegig).accessibilityIdentifier("schalter-ganztaegig")
                DatePicker("Beginn", selection: $entwurf.beginn, displayedComponents: teile)
                    .onChange(of: entwurf.beginn) { vorher, nachher in
                        // Die Dauer bleibt, wenn sich der Beginn ändert.
                        entwurf.ende = entwurf.ende.addingTimeInterval(nachher.timeIntervalSince(vorher))
                    }
                DatePicker("Ende", selection: $entwurf.ende, displayedComponents: teile)
            } footer: {
                Text(hinweisZeit)
            }
            if umfang != .nurDieser {
                Section {
                    RhythmusFelder(takt: $entwurf.takt, bezugstag: entwurf.beginn)
                    if entwurf.takt.rhythmus != .einmalig {
                        Toggle("Serie endet", isOn: $entwurf.mitSerienende).accessibilityIdentifier("schalter-serienende")
                        if entwurf.mitSerienende {
                            DatePicker("Letzter Tag", selection: $entwurf.serienende, displayedComponents: .date)
                        }
                    }
                } footer: {
                    if entwurf.takt.rhythmus == .wochentage, entwurf.takt.wochentage.isEmpty { Text("Bitte wähle mindestens einen Wochentag.") }
                }
            }
            Section {
                Picker("Kategorie", selection: $entwurf.kategorie) {
                    ForEach(Aufgabenkategorie.allCases) { Text($0.bezeichnung).tag($0) }
                }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, axis: .vertical).lineLimit(3...8)
            }
        }
    }

    private var teile: DatePickerComponents { entwurf.ganztaegig ? .date : [.date, .hourAndMinute] }

    private var hinweisZeit: String {
        let k = Calendar.current
        if entwurf.ganztaegig ? k.startOfDay(for: entwurf.ende) < k.startOfDay(for: entwurf.beginn) : entwurf.ende < entwurf.beginn {
            return "Das Ende liegt vor dem Beginn."
        }
        if termin != nil, umfang == .alle, entwurf.takt.rhythmus != .einmalig { return "Beginn und Ende des ersten Termins der Serie." }
        return ""
    }
}
