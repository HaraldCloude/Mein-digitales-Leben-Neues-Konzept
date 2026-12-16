// Mein Garten – Gartenarbeit eintragen oder ändern, Etappe MG2.

import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct ArbeitFormular: View {
    let arbeit: Gartenarbeit?
    @Environment(\.modelContext) private var kontext
    @Query private var alleGaerten: [Garten]
    @Query(sort: \Gartenbereich.name) private var alleBereiche: [Gartenbereich]
    @Query(sort: \Beet.name) private var alleBeete: [Beet]
    @Query(sort: \Pflanze.name) private var pflanzen: [Pflanze]
    @Query(sort: \EigeneArbeitsvorlage.name) private var eigene: [EigeneArbeitsvorlage]
    @State private var entwurf: ArbeitEntwurf

    /// - Parameter zuordnung: Vorauswahl für eine neue Arbeit.
    init(arbeit: Gartenarbeit?, zuordnung: Zuordnung) {
        self.arbeit = arbeit
        _entwurf = State(initialValue: arbeit.map(ArbeitEntwurf.init) ?? ArbeitEntwurf(zuordnung: zuordnung))
    }

    init(vorlage: Arbeitsvorlage) {
        arbeit = nil
        _entwurf = State(initialValue: ArbeitEntwurf(vorlage))
    }

    var body: some View {
        FormularRahmen(titel: arbeit == nil ? "Neue Arbeit" : "Arbeit bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: arbeit)
        } inhalt: {
            if arbeit == nil {
                Section {
                    Picker("Vorlage", selection: Binding(get: { entwurf.vorlage }, set: { id in
                        if let v = eigene.finde(id) { entwurf.waehlen(v) } else { entwurf.vorlage = "" }
                    })) {
                        Text("Keine").tag("")
                        if !eigene.isEmpty { Section("Eigene Vorlagen") { ForEach(eigene) { Text($0.name).tag($0.kennung.uuidString) } } }
                        ForEach(Vorlagengruppe.allCases) { gruppe in
                            Section(gruppe.bezeichnung) { ForEach(Arbeitsvorlage.mitgeliefert.filter { $0.gruppe == gruppe }) { Text($0.name).tag($0.id) } }
                        }
                    }
                    .accessibilityIdentifier("wahl-vorlage")
                } footer: {
                    Text("Eine Vorlage füllt Art, Titel, Dauer und Schritte aus. Alles lässt sich ändern.")
                }
            }
            if let v = eigene.finde(entwurf.vorlage), v.schnittrecht == true, Schnittrecht.schutzzeit(entwurf.faelligAm) {
                Section { LifeNotice(.warnung, "Der Termin liegt in der Schutzzeit vom 1. März bis 30. September. \(Schnittrecht.nester)") }
            }
            Section {
                Picker("Art", selection: $entwurf.art) {
                    ForEach(ArbeitsArt.allCases) { Text($0.bezeichnung).tag($0) }
                }
                .accessibilityIdentifier("wahl-art")
                EingabeZeile("Titel", text: $entwurf.titel,
                             hinweis: entwurf.art == .sonstiges ? "z. B. Zaun streichen" : entwurf.art.bezeichnung)
                    .accessibilityIdentifier("feld-titel")
                Picker("Für", selection: $entwurf.zuordnung) {
                    Text("Alle Gärten").tag(Zuordnung.ueberall)
                    if !gaerten.isEmpty {
                        Section("Gärten") { ForEach(gaerten) { Text($0.name).tag(Zuordnung.garten($0.kennung)) } }
                    }
                    if !bereiche.isEmpty {
                        Section("Bereiche") { ForEach(bereiche) { Text(name($0.name, $0.garten)).tag(Zuordnung.bereich($0.kennung)) } }
                    }
                    if !beete.isEmpty {
                        Section("Beete") { ForEach(beete) { Text(name($0.name, $0.garten)).tag(Zuordnung.beet($0.kennung)) } }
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
            Section("Ablauf") {
                MinutenZeile(titel: "Geschätzte Minuten", text: $entwurf.minuten)
                TextField("Schritte", text: $entwurf.anleitung, prompt: Text("Schritte, je Zeile einer"), axis: .vertical)
                    .labelsHidden().lineLimit(2...12).accessibilityIdentifier("feld-schritte")
            }
            Section {
                Toggle("Erinnern", isOn: $entwurf.erinnern)
                    .accessibilityIdentifier("schalter-erinnern")
            } footer: {
                Text("Die Uhrzeit stellst du in den Einstellungen ein.")
            }
        }
    }

    // Was im Archiv liegt, ist nur noch wählbar, wenn die Arbeit schon dafür gilt.
    private var gaerten: [Garten] {
        alleGaerten.filter { !$0.archiviert || entwurf.zuordnung == .garten($0.kennung) }.nachFavorit()
    }
    private var bereiche: [Gartenbereich] {
        alleBereiche.filter { $0.garten?.archiviert != true || entwurf.zuordnung == .bereich($0.kennung) }
    }
    private var beete: [Beet] { alleBeete.filter { !$0.ruht || entwurf.zuordnung == .beet($0.kennung) } }

    private func name(_ name: String, _ garten: Garten?) -> String {
        gaerten.count > 1 ? garten.map { "\(name) (\($0.name))" } ?? name : name
    }

    private var waehlbarePflanzen: [Pflanze] {
        pflanzen.filter { ($0.pflanzenStatus == .aktiv && $0.beet?.ruht != true) || entwurf.zuordnung == .pflanze($0.kennung) }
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
