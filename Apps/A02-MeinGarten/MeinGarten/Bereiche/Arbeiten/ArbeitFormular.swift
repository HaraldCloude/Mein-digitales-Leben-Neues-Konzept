// Mein Garten – Gartenarbeit eintragen oder ändern, Etappe MG2.

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct ArbeitFormular: View {
    let arbeit: Gartenarbeit?
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @State private var entwurf: ArbeitEntwurf

    /// - Parameter zuordnung: Vorauswahl für eine neue Arbeit.
    init(arbeit: Gartenarbeit?, zuordnung: Zuordnung) {
        self.arbeit = arbeit
        _entwurf = State(initialValue: arbeit.map(ArbeitEntwurf.init) ?? ArbeitEntwurf(zuordnung: zuordnung))
    }

    var body: some View {
        FormularRahmen(titel: arbeit == nil ? "Neue Arbeit" : "Arbeit bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: arbeit)
        } inhalt: {
            Section {
                Picker("Art", selection: $entwurf.art) {
                    ForEach(ArbeitsArt.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-art")
                EingabeZeile("Titel", text: $entwurf.titel,
                             hinweis: entwurf.art == .sonstiges ? "z. B. Zaun streichen" : entwurf.art.bezeichnung)
                    .accessibilityIdentifier("feld-titel")
                Picker("Für", selection: $entwurf.zuordnung) {
                    Text("Ganzer Garten").tag(Zuordnung.garten)
                    if !beete.isEmpty {
                        Section("Beete") { ForEach(beete) { Text($0.name).tag(Zuordnung.beet($0.kennung)) } }
                    }
                    if !waehlbarePflanzen.isEmpty {
                        Section("Pflanzen") {
                            ForEach(waehlbarePflanzen) { Text(pflanzenName($0)).tag(Zuordnung.pflanze($0.kennung)) }
                        }
                    }
                }
            }
            Section {
                DatePicker(entwurf.rhythmus == .einmalig ? "Fällig am" : "Nächstes Mal am", selection: $entwurf.faelligAm,
                           displayedComponents: .date)
                Picker("Wiederholung", selection: $entwurf.rhythmus) {
                    ForEach(ArbeitEntwurf.Rhythmus.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-wiederholung")
                switch entwurf.rhythmus {
                case .tage, .wochen:
                    Stepper(value: $entwurf.abstand, in: 1...(entwurf.rhythmus == .tage ? 365 : 52)) {
                        LabeledContent("Abstand", value: entwurf.wiederholung.text)
                    }
                    .accessibilityIdentifier("abstand")
                case .wochentage: wochentage
                case .einmalig, .jaehrlich: EmptyView()
                }
            } footer: {
                Text(erklaerung)
            }
            .onChange(of: entwurf.rhythmus) {
                if entwurf.rhythmus == .wochen { entwurf.abstand = min(entwurf.abstand, 52) }
                if entwurf.rhythmus == .wochentage, entwurf.wochentage.isEmpty {
                    entwurf.wochentage = [Calendar.current.component(.weekday, from: entwurf.faelligAm)]
                }
            }
            Section {
                Toggle("Erinnern", isOn: $entwurf.erinnern)
                    .accessibilityIdentifier("schalter-erinnern")
            } footer: {
                Text("Die Uhrzeit stellst du in den Einstellungen ein.")
            }
        }
    }

    private var waehlbarePflanzen: [Pflanze] {
        pflanzen.filter { $0.pflanzenStatus == .aktiv || entwurf.zuordnung == .pflanze($0.kennung) }
    }

    private func pflanzenName(_ pflanze: Pflanze) -> String {
        [pflanze.name, pflanze.sorte].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private var erklaerung: String {
        switch entwurf.rhythmus {
        case .einmalig: "Nach dem Abhaken steht die Arbeit nur noch im Verlauf."
        case .tage, .wochen: "Gezählt wird ab dem Tag, an dem du abhakst."
        case .wochentage: entwurf.wochentage.isEmpty ? "Bitte wähle mindestens einen Wochentag."
            : "Die Wochentage bleiben fest, auch wenn du früher oder später abhakst."
        case .jaehrlich: "Das Datum bleibt fest, auch wenn du früher oder später abhakst."
        }
    }

    private var wochentage: some View {
        ForEach(Wiederholung.wochenfolge, id: \.self) { tag in
            Toggle(["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"][tag - 1],
                   isOn: Binding { entwurf.wochentage.contains(tag) } set: {
                       if $0 { entwurf.wochentage.insert(tag) } else { entwurf.wochentage.remove(tag) }
                   })
        }
    }
}
