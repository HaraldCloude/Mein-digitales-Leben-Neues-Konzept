// Mein Garten – Arbeitsbibliothek: 48 Vorlagen und eigene (Modulkonzept M02.07), Etappe MG9.

import LifeDesign
import SwiftData
import SwiftUI

struct ArbeitsvorlagenAnsicht: View {
    @Query(sort: \EigeneArbeitsvorlage.name) private var eigene: [EigeneArbeitsvorlage]
    @State private var suchtext = ""
    @State private var neu = false

    var body: some View {
        let meine = eigene.map(\.vorlage).filter { $0.passt(zu: suchtext) }
        let alle = Arbeitsvorlage.mitgeliefert.filter { $0.passt(zu: suchtext) }
        List {
            if !meine.isEmpty { Section("Eigene Vorlagen") { ForEach(meine) { zeile($0) } } }
            ForEach(Vorlagengruppe.allCases) { gruppe in
                let liste = alle.filter { $0.gruppe == gruppe }
                if !liste.isEmpty { Section(gruppe.bezeichnung) { ForEach(liste) { zeile($0) } } }
            }
            if suchtext.isEmpty { Section {} footer: { Text(allgemeinHinweis) } }
        }
        .overlay { if meine.isEmpty && alle.isEmpty { ContentUnavailableView.search(text: suchtext) } }
        .navigationTitle("Arbeitsvorlagen")
        .searchable(text: $suchtext, placement: .immerSichtbar, prompt: "Vorlage, Werkzeug oder Schritt")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { neu = true } label: { Label("Eigene Vorlage anlegen", systemImage: "plus") }.accessibilityIdentifier("vorlage-anlegen")
            }
        }
        .sheet(isPresented: $neu) { VorlagenFormular(entwurf: VorlagenEntwurf()) }
    }

    private func zeile(_ v: Arbeitsvorlage) -> some View {
        NavigationLink(v.name, value: Ziel.arbeitsvorlage(v.id)).accessibilityIdentifier("vorlage-\(v.name)")
    }
}

private let allgemeinHinweis = "Die Schritte sind allgemein gehalten und keine geprüfte Anleitung für eine bestimmte Pflanze. Wann eine Arbeit passt, hängt von Pflanze, Ort und Wetter ab."

struct ArbeitsvorlageSeite: View {
    private enum Blatt: String, Identifiable {
        case arbeit, bearbeiten, kopie
        var id: String { rawValue }
    }

    let id: String
    @Query private var eigene: [EigeneArbeitsvorlage]
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var blatt: Blatt?
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        if let v = eigene.finde(id) { inhalt(v) } else { LifeEmptyState("Diese Vorlage gibt es nicht mehr", symbol: "list.clipboard") }
    }

    private func inhalt(_ v: Arbeitsvorlage) -> some View {
        List {
            Section {
                Button { blatt = .arbeit } label: { Label("Arbeit daraus eintragen", systemImage: "plus") }.accessibilityIdentifier("vorlage-verwenden")
            }
            VorlagenHinweise(vorlage: v)
            Section {
                ForEach(Array(v.schritte.enumerated()), id: \.offset) { Text("\($0.offset + 1). \($0.element)") }
            } header: {
                Text("Schritte")
            } footer: {
                if !v.eigen { Text(allgemeinHinweis) }
            }
            Section("Angaben") {
                LabeledContent("Art", value: v.art.bezeichnung)
                LabeledContent("Geschätzte Dauer", value: dauerText(v.geplanteMinuten))
            }
            liste("Werkzeug", v.werkzeug)
            liste("Material", v.material)
            Section {
                Button("Als eigene Vorlage kopieren") { blatt = .kopie }.accessibilityIdentifier("vorlage-kopieren")
                if v.eigen {
                    Button("Vorlage löschen", role: .destructive) { fragtLoeschen = true }.accessibilityIdentifier("vorlage-loeschen")
                }
            }
        }
        .navigationTitle(v.name)
        .toolbar {
            if v.eigen {
                ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { blatt = .bearbeiten }.accessibilityIdentifier("bearbeiten") }
            }
        }
        .sheet(item: $blatt) { blatt in
            switch blatt {
            case .arbeit: ArbeitFormular(vorlage: v)
            case .bearbeiten: VorlagenFormular(entwurf: VorlagenEntwurf(v), vorlage: eigene.first { $0.kennung.uuidString == id })
            case .kopie: VorlagenFormular(entwurf: VorlagenEntwurf(v))
            }
        }
        .confirmationDialog("„\(v.name)“ löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                guard let vorlage = eigene.first(where: { $0.kennung.uuidString == id }) else { return }
                do { try GartenDienst(kontext: kontext).loeschen(vorlage); schliessen() } catch { fehler = true }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Arbeiten, die du daraus eingetragen hast, behalten ihre Schritte. Das Löschen lässt sich nicht rückgängig machen.")
        }
        .fehlerHinweis($fehler)
    }

    @ViewBuilder
    private func liste(_ titel: String, _ eintraege: [String]) -> some View {
        if !eintraege.isEmpty { Section(titel) { ForEach(eintraege, id: \.self) { Text($0) } } }
    }
}

/// Sicherheit, Schnittzeit und Frost; auf der Vorlage und auf jeder Arbeit, die daraus entstanden ist.
struct VorlagenHinweise: View {
    let vorlage: Arbeitsvorlage
    /// Tag der Arbeit; `nil` = heute.
    var tag: Date?
    var garten: Garten?
    @Environment(\.gartenWetter) private var wetter

    var body: some View {
        if vorlage.schnittrecht == true {
            Section {
                if Schnittrecht.schutzzeit(tag ?? Date()) {
                    LifeNotice(.warnung, tag == nil ? "Gerade gilt die Schutzzeit vom 1. März bis 30. September." : "Der Termin liegt in der Schutzzeit vom 1. März bis 30. September.")
                        .accessibilityIdentifier("schutzzeit")
                }
                Text(Schnittrecht.nester)
                Text(Schnittrecht.text).font(.callout)
                Link("§ 39 Bundesnaturschutzgesetz lesen", destination: Schnittrecht.quelle).accessibilityIdentifier("schnittrecht-quelle")
            } header: {
                Text("Vögel und Schnittzeit")
            } footer: {
                Text("Kurz zusammengefasst, keine Rechtsauskunft. Im Zweifel hilft die Naturschutzbehörde oder deine Gemeinde.")
            }
        }
        if vorlage.frostfrei == true, wetter.frost(fuer: garten) {
            Section { LifeNotice(.warnung, "Mein Wetter meldet Frost. Für diese Arbeit warte besser auf frostfreies Wetter.") }
        }
        if !vorlage.sicherheit.isEmpty {
            Section("Sicherheit") {
                ForEach(vorlage.sicherheit, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
            }
        }
    }
}

struct VorlagenFormular: View {
    @State var entwurf: VorlagenEntwurf
    var vorlage: EigeneArbeitsvorlage?
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: vorlage == nil ? "Neue Vorlage" : "Vorlage bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: vorlage)
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Teich reinigen").accessibilityIdentifier("feld-name")
                Picker("Art", selection: $entwurf.art) { ForEach(ArbeitsArt.allCases) { Text($0.bezeichnung).tag($0) } }
                MinutenZeile(titel: "Geschätzte Minuten", text: $entwurf.minuten)
            }
            mehrzeilig("Schritte", $entwurf.schritte, "Je Zeile ein Schritt", "feld-schritte")
            mehrzeilig("Werkzeug", $entwurf.werkzeug, "Je Zeile ein Werkzeug", "feld-werkzeug")
            mehrzeilig("Material", $entwurf.material, "Je Zeile ein Material", "feld-material")
            mehrzeilig("Sicherheit", $entwurf.sicherheit, "Je Zeile ein Hinweis", "feld-sicherheit")
            Section {
                Toggle("Hinweis auf Vögel und Schnittzeit", isOn: $entwurf.schnittrecht)
                Toggle("Nur bei frostfreiem Wetter", isOn: $entwurf.frostfrei)
            }
        }
    }

    private func mehrzeilig(_ titel: String, _ text: Binding<String>, _ hinweis: String, _ kennung: String) -> some View {
        Section(titel) {
            TextField(titel, text: text, prompt: Text(hinweis), axis: .vertical).labelsHidden().lineLimit(2...12).accessibilityIdentifier(kennung)
        }
    }
}

struct MinutenZeile: View {
    let titel: String
    @Binding var text: String

    var body: some View {
        EingabeZeile(titel, text: $text, hinweis: "freiwillig").accessibilityIdentifier("feld-minuten").zahlenTastatur(mitKomma: false)
        if !Minuteneingabe(text).gueltig { LifeNotice(.warnung, "Bitte gib ganze Minuten von 1 bis \(Minuteneingabe.hoechstens) ein oder lass das Feld leer.") }
    }
}
