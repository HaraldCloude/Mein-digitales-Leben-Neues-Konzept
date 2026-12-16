// Mein Garten – „Gemüse anbauen“: Anbaukalender, Anbauplan und Anzucht (Modulkonzept M02.05), Etappe MG8.

import LifeDesign
import SwiftData
import SwiftUI

struct AnbauAnsicht: View {
    private enum Teil: String, CaseIterable, Identifiable {
        case kalender = "Kalender", plan = "Plan", anzucht = "Anzucht"
        var id: String { rawValue }
    }

    private enum Blatt: String, Identifiable {
        case anbau, anzucht
        var id: String { rawValue }
    }

    @State private var teil = Teil.kalender
    @State private var blatt: Blatt?
    @Query private var beete: [Beet]

    var body: some View {
        Group {
            switch teil {
            case .kalender: KalenderListe()
            case .plan: PlanListe(hatBeet: beete.contains { !$0.ruht }) { blatt = .anbau }
            case .anzucht: AnzuchtListe { blatt = .anzucht }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaBar(edge: .top, spacing: 0) {
            Picker("Ansicht", selection: $teil) { ForEach(Teil.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("anbau-teil")
        }
        .navigationTitle("Gemüse anbauen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                switch teil {
                case .anzucht:
                    Button { blatt = .anzucht } label: { Label("Anzucht eintragen", systemImage: "plus") }.accessibilityIdentifier("anzucht-anlegen")
                default:
                    Button { blatt = .anbau } label: { Label("Anbau eintragen", systemImage: "plus") }
                        .disabled(!beete.contains { !$0.ruht })
                        .accessibilityIdentifier("anbau-anlegen")
                }
            }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .anbau: AnbauFormular(entwurf: AnbauEntwurf())
            case .anzucht: AnzuchtFormular(entwurf: AnzuchtEntwurf())
            }
        }
    }
}

/// Was im gewählten Monat üblich ist.
private struct KalenderListe: View {
    @Query private var eigene: [EigenerSteckbrief]
    @Query private var anbauten: [Anbau]
    @Query private var pflanzen: [Pflanze]
    @State private var monat = Calendar.current.component(.month, from: Date())
    @State private var nurMeine = false

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let meine = meineArten(bibliothek)
        let arten = bibliothek.alle.map { Anbauangaben($0) }.filter { $0.hatZeiten && (!nurMeine || meine.contains($0.steckbrief.id)) }
        let ohne = bibliothek.alle.filter { [.gemuese, .kraeuter].contains($0.gruppe) && !Anbauangaben($0).hatZeiten && (!nurMeine || meine.contains($0.id)) }
        List {
            Section {
                Picker("Monat", selection: $monat) {
                    ForEach(1...12, id: \.self) { Text(Monatsspanne.namen[$0 - 1]).tag($0) }
                }
                .accessibilityIdentifier("kalender-monat")
                Toggle("Nur was ich plane oder anbaue", isOn: $nurMeine).accessibilityIdentifier("kalender-meine")
            } footer: {
                Text("Übliche Zeiten für Mitteleuropa, nicht für deinen Ort. Entscheidend sind Wetter, Sorte und die Angaben auf der Samentüte.")
            }
            let treffer = Anbauschritt.allCases.map { s in (schritt: s, arten: arten.filter { $0.zeiten(s).contains { $0.beruehrt(monat: monat) } }) }
            if treffer.allSatisfy(\.arten.isEmpty) {
                Section { Text(nurMeine && meine.isEmpty ? "Du hast noch nichts geplant oder angebaut." : "Für diesen Monat nennt keine Quelle etwas.") }
            }
            ForEach(treffer.filter { !$0.arten.isEmpty }, id: \.schritt) { gruppe in
                Section {
                    ForEach(gruppe.arten, id: \.steckbrief.id) { a in
                        NavigationLink(value: Ziel.steckbrief(a.steckbrief.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(a.steckbrief.name)
                                Text((a.text(gruppe.schritt) ?? "") + (a.istEigen(gruppe.schritt) ? " (eigene Angabe)" : ""))
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        .accessibilityIdentifier("\(gruppe.schritt.rawValue)-\(a.steckbrief.name)")
                    }
                } header: {
                    Label(gruppe.schritt.bezeichnung, systemImage: gruppe.schritt.symbol)
                }
            }
            if !ohne.isEmpty {
                Section {
                    DisclosureGroup("Zeiten unbekannt (\(ohne.count))") {
                        ForEach(ohne) { s in NavigationLink(s.name, value: Ziel.steckbrief(s.id)) }
                    }
                } footer: {
                    Text("Dafür nennt keine freie Quelle Monate. Du kannst sie im Steckbrief selbst eintragen, zum Beispiel von der Samentüte.")
                }
            }
            Section {} footer: {
                Text("Quellen: Wikipedia und Wikibooks (CC BY-SA 4.0). Nennt die Quelle nur einen Beginn („ab März“), steht die Art nur in diesem Monat. Den genauen Artikel findest du im Steckbrief.")
            }
        }
    }

    private func meineArten(_ bibliothek: Bibliothek) -> Set<String> {
        Set(anbauten.filter { [.geplant, .angebaut].contains($0.anbaustand) }.compactMap { $0.steckbrief(in: bibliothek)?.id }
            + pflanzen.filter { $0.pflanzenStatus == .aktiv }.compactMap { $0.steckbrief(in: bibliothek)?.id })
    }
}

/// Der eigene Plan, nach Jahr und Beet.
private struct PlanListe: View {
    @Query(sort: [SortDescriptor(\Anbau.beginn), SortDescriptor(\Anbau.name)]) private var anbauten: [Anbau]
    let hatBeet: Bool
    let neu: () -> Void
    /// `nil` = noch nicht gewählt.
    @State private var gewaehlt: Int?

    var body: some View {
        if anbauten.isEmpty {
            LifeEmptyState("Noch kein Anbauplan", symbol: "calendar",
                           text: hatBeet ? "Trage ein, was wann in welches Beet soll. Auch frühere Jahre helfen, damit die App auf die Fruchtfolge achten kann."
                           : "Lege zuerst im Bereich „Garten“ ein Beet an. Dann kannst du eintragen, was wann hineinsoll.") {
                if hatBeet { Button("Anbau eintragen", action: neu).buttonStyle(.bordered).accessibilityIdentifier("anbau-anlegen-leer") }
            }
        } else {
            let heute = Calendar.current.component(.year, from: Date())
            // Steht dieses Jahr nichts mehr an, beginnt die Ansicht mit dem nächsten geplanten Jahr.
            let jahr = gewaehlt ?? anbauten.filter { [.geplant, .angebaut].contains($0.anbaustand) && $0.jahr >= heute }.map(\.jahr).min() ?? heute
            let jahre = Set(anbauten.map(\.jahr) + [heute, jahr]).sorted(by: >)
            let treffer = anbauten.filter { $0.jahr == jahr }
            List {
                Section {
                    Picker("Jahr", selection: Binding(get: { jahr }, set: { gewaehlt = $0 })) { ForEach(jahre, id: \.self) { Text(String($0)).tag($0) } }
                        .accessibilityIdentifier("plan-jahr")
                }
                if treffer.isEmpty { Section { Text("Für \(String(jahr)) ist nichts eingetragen.") } }
                let beete = Dictionary(grouping: treffer) { $0.anzeigebeet }
                ForEach(beete.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }, id: \.self) { name in
                    Section(name.isEmpty ? "Ohne Beet" : name) {
                        ForEach(beete[name] ?? []) { AnbauLink(anbau: $0) }
                        if let beet = beete[name]?.first?.beet {
                            NavigationLink("Fruchtfolge und Nachbarn", value: Ziel.beetAnbau(beet.kennung))
                                .accessibilityIdentifier("fruchtfolge-\(name)")
                        }
                    }
                }
            }
        }
    }
}

struct AnbauLink: View {
    let anbau: Anbau

    private var untertitel: String {
        [anbau.sorte, anbau.anzahl.map { "\($0) Stück" } ?? "", anbau.zeitraum].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        NavigationLink(value: Ziel.anbauEintrag(anbau.kennung)) {
            MengenZeile {
                Text(anbau.name)
                Text(untertitel).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } rechts: {
                Text(anbau.anbaustand.bezeichnung).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("anbau-\(anbau.name)")
    }
}
