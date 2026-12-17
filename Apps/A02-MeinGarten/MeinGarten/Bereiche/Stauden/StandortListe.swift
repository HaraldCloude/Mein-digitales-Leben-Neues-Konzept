// Mein Garten – Stauden nach Standort suchen und die eigenen Beete prüfen, Etappe MG11.

import LifeDesign
import SwiftData
import SwiftUI

struct StandortListe: View {
    @Query private var eigene: [EigenerSteckbrief]
    @Query(sort: \Beet.name) private var beete: [Beet]
    @Query private var pflanzen: [Pflanze]
    @State private var beet: UUID?
    @State private var licht: Lichtbedarf?
    @State private var wasser: Wasserbedarf?
    @State private var farbe: Bluetenfarbe?

    private var suche: Staudensuche {
        Staudensuche(licht: Set([licht].compactMap(\.self)), wasser: Set([wasser].compactMap(\.self)), farben: Set([farbe].compactMap(\.self)))
    }

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        let stauden = bibliothek.alle.filter { $0.gruppe == .stauden }
        let mitLage = beete.filter { !$0.ruht && $0.beetLage != nil }
        let pruefung = Standortpruefung(pflanzen.filter { $0.pflanzenStatus == .aktiv && $0.beet?.ruht != true }, bibliothek)
        List {
            if !pflanzen.isEmpty {
                Section {
                    NavigationLink(value: Ziel.standortpruefung) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Passen meine Pflanzen zum Beet?")
                            Text(anzahl(pruefung.hinweise.count, "Hinweis", "Hinweise")).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .accessibilityIdentifier("standort-pruefen")
                }
            }
            Section {
                if !mitLage.isEmpty {
                    Picker("Für das Beet", selection: $beet) {
                        Text("Keins gewählt").tag(UUID?.none)
                        ForEach(mitLage) { Text($0.nameMitGarten(true)).tag(Optional($0.kennung)) }
                    }
                    .accessibilityIdentifier("standort-beet")
                    .onChange(of: beet) { if let lage = mitLage.first(where: { $0.kennung == beet })?.beetLage { licht = lage.licht } }
                }
                Picker("Licht", selection: $licht) {
                    Text("Egal").tag(Lichtbedarf?.none)
                    ForEach(Lichtbedarf.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                .accessibilityIdentifier("standort-licht")
                Picker("Boden", selection: $wasser) {
                    Text("Egal").tag(Wasserbedarf?.none)
                    ForEach(Wasserbedarf.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                .accessibilityIdentifier("standort-wasser")
                Picker("Blütenfarbe", selection: $farbe) {
                    Text("Egal").tag(Bluetenfarbe?.none)
                    ForEach(Bluetenfarbe.allCases) { Text($0.bezeichnung).tag(Optional($0)) }
                }
                .accessibilityIdentifier("standort-farbe")
            } header: {
                Text("Stauden suchen")
            } footer: {
                Text("Licht und Boden beschreiben, wo die Pflanze in der Natur wächst (EIVE 1.0). Im Garten kann sie auch anderes vertragen.")
            }
            let passt = stauden.filter { suche.urteil($0) == .passt }, offen = stauden.filter { suche.urteil($0) == .teilsUnbekannt }
            Section(suche.leer ? "Alle Stauden (\(passt.count))" : "Passt (\(passt.count))") {
                if passt.isEmpty { Text("Keine Staude, bei der alle gewählten Angaben bekannt sind und passen.") }
                ForEach(passt) { StaudenLink(steckbrief: $0) }
            }
            if !offen.isEmpty {
                Section {
                    DisclosureGroup("Vielleicht, Angaben fehlen (\(offen.count))") { ForEach(offen) { StaudenLink(steckbrief: $0) } }
                } footer: {
                    Text("Hier spricht nichts dagegen, aber mindestens eine gewählte Angabe ist unbekannt.")
                }
            }
        }
        .onChange(of: licht) { if let b = mitLage.first(where: { $0.kennung == beet }), b.beetLage?.licht != licht { beet = nil } }
    }
}

struct StaudenLink: View {
    let steckbrief: Steckbrief

    var body: some View {
        NavigationLink(value: Ziel.steckbrief(steckbrief.id)) { StaudenZeile(steckbrief: steckbrief) }
            .accessibilityIdentifier("staude-\(steckbrief.name)")
    }
}

struct StaudenZeile: View {
    let steckbrief: Steckbrief

    var body: some View {
        let s = steckbrief
        VStack(alignment: .leading, spacing: 2) {
            Text(s.name)
            Text([s.licht?.bezeichnung ?? "Licht unbekannt", s.wasser?.bezeichnung ?? "Boden unbekannt", s.hoehe?.text].compactMap(\.self).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
            let bluete = s.istFarn ? "Farn" : [s.bluete?.text, s.bluetenfarben.flatMap(Bluetenfarbe.text)].compactMap(\.self).joined(separator: " · ")
            if !bluete.isEmpty { Text(bluete).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
    }
}

struct StandortpruefungSeite: View {
    @Query private var eigene: [EigenerSteckbrief]
    @Query private var pflanzen: [Pflanze]

    var body: some View {
        let p = Standortpruefung(pflanzen.filter { $0.pflanzenStatus == .aktiv && $0.beet?.ruht != true }, Bibliothek(eigene: eigene))
        List {
            Section {
                if p.hinweise.isEmpty {
                    Text(p.passend == 0 ? "Noch lässt sich nichts vergleichen." : "Keine Hinweise.")
                }
                ForEach(p.hinweise) { h in
                    NavigationLink(value: Ziel.pflanze(h.id)) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(h.name) in „\(h.beet)“")
                                Text((h.deutlich ? "Deutlicher Unterschied. " : "Kleiner Unterschied. ") + h.text).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        } icon: { Image(systemName: h.deutlich ? "exclamationmark.triangle.fill" : "info.circle") }
                            .accessibilityElement(children: .combine)
                    }
                    .accessibilityIdentifier("hinweis-\(h.name)")
                }
            } footer: {
                Text("Ein Hinweis ist kein Fehler. Wächst die Pflanze gut, steht sie richtig. Zum Licht passen \(p.passend) \(p.passend == 1 ? "Pflanze" : "Pflanzen").")
            }
            if !p.ungeprueft.isEmpty {
                Section("Nicht geprüft") {
                    ForEach(p.ungeprueft, id: \.id) { u in NavigationLink(u.text, value: Ziel.pflanze(u.id)) }
                }
            }
        }
        .navigationTitle("Standort prüfen")
    }
}
