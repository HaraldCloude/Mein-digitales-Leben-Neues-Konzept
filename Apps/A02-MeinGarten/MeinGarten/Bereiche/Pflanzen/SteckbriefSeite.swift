// Mein Garten – Steckbrief einer Pflanze mit Quellen, Etappe MG5.

import LifeConnect
import LifeDesign
import SwiftData
import SwiftUI

struct SteckbriefSeite: View {
    let id: String
    @Query private var eigene: [EigenerSteckbrief]

    var body: some View {
        let bibliothek = Bibliothek(eigene: eigene)
        if let steckbrief = bibliothek[id] {
            SteckbriefInhalt(steckbrief: steckbrief, herkunft: bibliothek.herkunft(id))
        } else {
            LifeEmptyState("Diesen Steckbrief gibt es nicht mehr", symbol: "book.closed")
        }
    }
}

private struct SteckbriefInhalt: View {
    let steckbrief: Steckbrief
    let herkunft: Bibliothek.Herkunft
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var bearbeitet = false
    @State private var pflanzt = false
    @State private var wuenscht = false
    @State private var fragtLoeschen = false
    @State private var fehler = false

    private static let eigeneFelder: [Steckbrieffeld] = [.abstand, .aussaat, .ernte, .boden, .schnitt, .winterhaerte]

    var body: some View {
        let fehlend = Self.eigeneFelder.filter { Angabenleser.wert($0, in: steckbrief) == nil }
        List {
            Section("Name") {
                LabeledContent("Botanisch", value: steckbrief.botanisch.isEmpty ? "unbekannt" : steckbrief.botanisch)
                if let name = steckbrief.akzeptierterName { LabeledContent("Heute akzeptiert", value: name) }
                angabe(.familie)
                if !steckbrief.weitereNamen.isEmpty { LabeledContent("Auch", value: steckbrief.weitereNamen.joined(separator: ", ")) }
            }
            Section {
                angabe(.lebensdauer)
                LabeledContent("Höhe", value: steckbrief.hoehe.map { $0.text + (steckbrief.hoeheInBluete == true ? " (in der Blüte)" : "") } ?? "unbekannt")
                angabe(.bluete)
                angabe(.licht)
                angabe(.wasser)
            } header: {
                Text("Eigenschaften")
            } footer: {
                if herkunft == .mitgeliefert, steckbrief.licht != nil || steckbrief.wasser != nil {
                    Text("Licht und Wasser beschreiben, wo die Pflanze in der Natur wächst. Im Beet kann sie anderes vertragen.")
                }
            }
            giftigkeit
            Section("Anbau und Pflege") {
                ForEach(Self.eigeneFelder.filter { !fehlend.contains($0) }) { angabe($0) }
                if !fehlend.isEmpty {
                    Text("Unbekannt: \(fehlend.map(\.bezeichnung).joined(separator: ", ")). Über „Bearbeiten“ kannst du es selbst eintragen.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let notiz = steckbrief.notiz { Section("Notiz") { Text(notiz) } }
            Section {
                Button("In den Garten eintragen") { pflanzt = true }.accessibilityIdentifier("steckbrief-pflanzen")
                Button("Auf die Wunschliste") { wuenscht = true }.accessibilityIdentifier("steckbrief-wuenschen")
            }
            quellen
            if herkunft != .mitgeliefert {
                Section {
                    Button(herkunft == .eigen ? "Steckbrief löschen" : "Eigene Änderungen verwerfen", role: .destructive) { fragtLoeschen = true }
                        .accessibilityIdentifier("steckbrief-loeschen")
                }
            }
        }
        .navigationTitle(steckbrief.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Bearbeiten") { bearbeitet = true }.accessibilityIdentifier("bearbeiten")
            }
            ToolbarItem(placement: .secondaryAction) {
                ShareLink("Als Text weitergeben", item: Angabenleser.markdown(steckbrief))
            }
        }
        .sheet(isPresented: $bearbeitet) { SteckbriefFormular(steckbrief: steckbrief) }
        .sheet(isPresented: $pflanzt) { PflanzeFormular(steckbrief: steckbrief) }
        .sheet(isPresented: $wuenscht) { WunschFormular(entwurf: WunschEntwurf(steckbrief)) }
        .confirmationDialog(herkunft == .eigen ? "„\(steckbrief.name)“ löschen?" : "Änderungen an „\(steckbrief.name)“ verwerfen?",
                            isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button(herkunft == .eigen ? "Löschen" : "Verwerfen", role: .destructive) {
                do {
                    try GartenDienst(kontext: kontext).steckbriefLoeschen(steckbrief.id)
                    if herkunft == .eigen { schliessen() }
                } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text(herkunft == .eigen ? "Deine Pflanzen im Garten bleiben erhalten." : "Danach gilt wieder der mitgelieferte Steckbrief.")
        }
        .fehlerHinweis($fehler)
    }

    private func angabe(_ feld: Steckbrieffeld) -> some View {
        LabeledContent(feld.bezeichnung, value: Angabenleser.wert(feld, in: steckbrief) ?? "unbekannt")
    }

    private var giftigkeit: some View {
        Section {
            if steckbrief.botanisch.isEmpty {
                Text("Unbekannt. Ohne botanischen Namen lässt sich die amtliche Liste nicht prüfen.")
                    .fixedSize(horizontal: false, vertical: true)
            } else if let eintrag = Giftliste.eintrag(fuer: steckbrief.botanisch) {
                LifeNotice(.warnung, "\(eintrag.risiko) für kleine Kinder. Giftige Teile: \(eintrag.teile).")
                if let name = eintrag.nameInDerListe { Text("In der Liste steht sie als „\(name)“.").foregroundStyle(.secondary) }
            } else {
                Text("Steht nicht auf der amtlichen Liste. Das heißt nicht, dass die Pflanze ungiftig ist.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Link("Amtliche Liste öffnen", destination: Giftliste.adresse)
        } header: {
            Text("Giftigkeit")
        } footer: {
            Text("Bundesinstitut für Risikobewertung, Stand Juli 2021. Im Notfall den Giftnotruf oder 112 anrufen.")
        }
    }

    private var quellen: some View {
        Section {
            if herkunft != .mitgeliefert {
                Text(herkunft == .eigen ? "Von dir angelegt" : "Von dir geändert. Die Quellen unten gelten für die unveränderten Angaben.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let quelle = steckbrief.quelle { LabeledContent("Quelle", value: quelle) }
            if let adresse = steckbrief.quelleAdresse { Link(adresse.host() ?? "Link öffnen", destination: adresse) }
            if let titel = steckbrief.wikipedia, let adresse = Pflanzenartikel.adresse(titel: titel, stand: steckbrief.wikipediaStand) {
                Link("Wikipedia: \(titel)", destination: adresse)
            }
            if let kennung = steckbrief.wikidata, let adresse = URL(string: "https://www.wikidata.org/wiki/\(kennung)") {
                Link("Wikidata: \(kennung)", destination: adresse)
            }
            if let kennung = steckbrief.ipni, let adresse = URL(string: "https://powo.science.kew.org/taxon/urn:lsid:ipni.org:names:\(kennung)") {
                Link("Kew Gardens: Plants of the World", destination: adresse)
            }
        } header: {
            Text("Quellen")
        } footer: {
            if herkunft != .eigen {
                Text("Höhe, Blütezeit und Lebensdauer: Wikipedia (CC BY-SA 4.0). Namen: Wikidata (CC0) und WCVP, Kew Gardens (CC BY 4.0). Licht und Wasser: vereinfacht nach EIVE 1.0 (CC BY 4.0).")
            } else if steckbrief.wikipedia != nil {
                Text("Wikipedia-Texte stehen unter CC BY-SA 4.0, Wikidata unter CC0.")
            }
        }
    }
}
