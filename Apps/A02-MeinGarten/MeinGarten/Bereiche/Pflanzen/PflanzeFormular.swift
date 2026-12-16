// Mein Garten – Pflanze eintragen oder ändern.

import LifeDesign
import SwiftData
import SwiftUI

struct PflanzeFormular: View {
    let pflanze: Pflanze?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Beet.name) private var beete: [Beet]
    @State private var entwurf: PflanzeEntwurf
    private let wunsch: Pflanzenwunsch?
    private let nachSichern: () -> Void

    /// Beete im Archiv sind nur noch wählbar, wenn die Pflanze schon dort steht.
    private var waehlbar: [Beet] { beete.filter { !$0.ruht || $0.kennung == entwurf.beet } }
    private var mehrereGaerten: Bool { Set(waehlbar.map { $0.garten?.kennung }).count > 1 }

    /// - Parameter beet: Vorauswahl für eine neue Pflanze.
    init(pflanze: Pflanze?, beet: UUID?) {
        self.init(pflanze: pflanze, entwurf: pflanze.map { PflanzeEntwurf($0) } ?? PflanzeEntwurf(beet: beet))
    }

    /// Neue Pflanze zu einem Steckbrief.
    init(steckbrief: Steckbrief) {
        var entwurf = PflanzeEntwurf()
        (entwurf.name, entwurf.steckbrief) = (steckbrief.name, steckbrief.id)
        self.init(pflanze: nil, entwurf: entwurf)
    }

    /// Wunsch übernehmen; mit „Sichern“ verschwindet er von der Wunschliste.
    init(wunsch: Pflanzenwunsch, beete: [Beet], nachSichern: @escaping () -> Void) {
        self.init(pflanze: nil, entwurf: PflanzeEntwurf(wunsch, beete: beete), wunsch: wunsch, nachSichern: nachSichern)
    }

    /// Neue Pflanze mit ausgefülltem Entwurf, z. B. nach der Bestimmung per Foto.
    init(entwurf: PflanzeEntwurf, nachSichern: @escaping () -> Void) {
        self.init(pflanze: nil, entwurf: entwurf, wunsch: nil, nachSichern: nachSichern)
    }

    private init(pflanze: Pflanze?, entwurf: PflanzeEntwurf, wunsch: Pflanzenwunsch? = nil, nachSichern: @escaping () -> Void = {}) {
        self.pflanze = pflanze
        self.wunsch = wunsch
        self.nachSichern = nachSichern
        _entwurf = State(initialValue: entwurf)
    }

    var body: some View {
        FormularRahmen(titel: pflanze == nil ? "Neue Pflanze" : "Pflanze bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: pflanze, erfuellt: wunsch)
            nachSichern()
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Tomate")
                    .accessibilityIdentifier("feld-name")
                EingabeZeile("Sorte", text: $entwurf.sorte, hinweis: "freiwillig")
                    .accessibilityIdentifier("feld-sorte")
                EingabeZeile("Anzahl", text: $entwurf.anzahl)
                    .accessibilityIdentifier("feld-anzahl")
                    .zahlenTastatur(mitKomma: false)
                if !entwurf.anzahlGueltig {
                    LifeNotice(.warnung, "Bitte gib eine ganze Zahl ab 1 ein.")
                }
                SteckbriefWahl(auswahl: $entwurf.steckbrief, name: entwurf.name)
            }
            Section {
                Picker("Beet", selection: $entwurf.beet) {
                    Text("Ohne Beet").tag(UUID?.none)
                    ForEach(waehlbar) { Text($0.nameMitGarten(mehrereGaerten)).tag(Optional($0.kennung)) }
                }
                Picker("Status", selection: $entwurf.status) {
                    ForEach(PflanzenStatus.allCases) { Text($0.bezeichnung).tag($0) }
                }
                Toggle("Frostempfindlich", isOn: $entwurf.frostempfindlich)
                    .accessibilityIdentifier("schalter-frost")
                Toggle("Pflanzdatum angeben", isOn: $entwurf.gepflanzt)
                if entwurf.gepflanzt {
                    DatePicker("Gepflanzt am", selection: $entwurf.gepflanztAm, displayedComponents: .date)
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
