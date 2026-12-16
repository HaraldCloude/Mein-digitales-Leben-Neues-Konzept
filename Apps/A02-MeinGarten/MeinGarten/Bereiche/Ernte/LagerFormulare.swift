// Mein Garten – Eingaben zum Gartenbestand: Artikel, Buchung, Keimtest, Ausleihe, Etappe MG7.

import LifeDesign
import SwiftData
import SwiftUI

struct LagerFormular: View {
    @State var entwurf: LagerEntwurf
    var artikel: Lagerartikel?
    @Environment(\.modelContext) private var kontext
    @Query private var alle: [Lagerartikel]

    private var orte: [String] {
        Set(alle.map(\.lagerort)).filter { !$0.isEmpty }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var body: some View {
        FormularRahmen(titel: artikel == nil ? "Neuer Artikel" : "Artikel bearbeiten", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).sichern(entwurf, in: artikel)
        } inhalt: {
            Section {
                EingabeZeile("Name", text: $entwurf.name, hinweis: "z. B. Radieschen").accessibilityIdentifier("feld-name")
                Picker("Gruppe", selection: $entwurf.gruppe) { ForEach(Lagergruppe.allCases) { Text($0.bezeichnung).tag($0) } }
                    .accessibilityIdentifier("wahl-gruppe")
                    .onChange(of: entwurf.gruppe) { if artikel == nil { entwurf.einheit = entwurf.gruppe.einheit } }
                EingabeZeile("Charge oder Jahrgang", text: $entwurf.charge, hinweis: "freiwillig").accessibilityIdentifier("feld-charge")
            }
            Section {
                if artikel == nil {
                    EingabeZeile("Menge", text: $entwurf.menge).accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                    if !entwurf.mengeGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl ab 0 ein.") }
                }
                Picker("Einheit", selection: $entwurf.einheit) { ForEach(Mengeneinheit.allCases) { Text($0.bezeichnung).tag($0) } }
                    .disabled(artikel?.bewegungen?.isEmpty == false)
                EingabeZeile("Mindestbestand", text: $entwurf.mindestbestand, hinweis: "freiwillig")
                    .accessibilityIdentifier("feld-mindestbestand").zahlenTastatur(mitKomma: true)
                if !entwurf.mindestbestandGueltig { LifeNotice(.warnung, "Bitte gib eine Zahl über 0 ein oder lass das Feld leer.") }
            } footer: {
                Text(artikel == nil ? "Liegt weniger da als der Mindestbestand, zeigt die App „Wird knapp“."
                     : "Die Menge änderst du auf der Seite des Artikels mit Zugang, Verbrauch oder Inventur.")
            }
            Section {
                EingabeZeile("Lagerort", text: $entwurf.lagerort, hinweis: "z. B. Keller").accessibilityIdentifier("feld-lagerort")
                if !orte.isEmpty {
                    Menu("Bekannten Lagerort wählen") { ForEach(orte, id: \.self) { ort in Button(ort) { entwurf.lagerort = ort } } }
                }
                Toggle("Haltbarkeit angeben", isOn: $entwurf.begrenztHaltbar).accessibilityIdentifier("schalter-haltbar")
                if entwurf.begrenztHaltbar { DatePicker("Haltbar bis", selection: $entwurf.haltbarBis, displayedComponents: .date) }
            }
            Section("Notiz") {
                TextField("Notiz", text: $entwurf.notiz, prompt: Text("freiwillig"), axis: .vertical).labelsHidden().lineLimit(2...6)
            }
        }
    }
}

struct BuchungFormular: View {
    let artikel: Lagerartikel
    @State var entwurf: BuchungEntwurf
    @Environment(\.modelContext) private var kontext

    var body: some View {
        let einheit = artikel.mengeneinheit
        let aenderung = entwurf.aenderung(bestand: artikel.menge)
        let inventur = entwurf.art == .inventur
        FormularRahmen(titel: inventur ? "Inventur" : entwurf.art == .zugang ? "Zugang" : "Abgang", gueltig: aenderung != nil) {
            try GartenDienst(kontext: kontext).buchen(entwurf, bei: artikel)
        } inhalt: {
            Section {
                if entwurf.art == .verbrauch || entwurf.art == .abgang {
                    Picker("Grund", selection: $entwurf.art) { ForEach([Lagerbuchung.verbrauch, .abgang]) { Text($0.bezeichnung).tag($0) } }
                }
                EingabeZeile("\(inventur ? "Gezählt" : "Menge") in \(einheit.bezeichnung)", text: $entwurf.menge)
                    .accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: true)
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig")
            } footer: {
                Text(aenderung.map { "Danach: \(einheit.text(Menge.runden(artikel.menge + $0)))" } ?? "Jetzt eingetragen: \(artikel.mengeText)")
            }
            if !entwurf.menge.isEmpty && aenderung == nil {
                LifeNotice(.warnung, inventur ? "Bitte gib eine Zahl ab 0 ein."
                           : entwurf.art == .zugang ? "Bitte gib eine Zahl über 0 ein."
                           : "Bitte gib eine Zahl über 0 und höchstens \(Zahleneingabe.text(artikel.menge)) ein.")
            }
        }
    }
}

struct KeimtestFormular: View {
    let artikel: Lagerartikel
    @State private var entwurf = KeimtestEntwurf()
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Keimtest", gueltig: entwurf.werte != nil) {
            try GartenDienst(kontext: kontext).eintragen(entwurf, bei: artikel)
        } inhalt: {
            Section {
                EingabeZeile("Ausgelegte Körner", text: $entwurf.geprueft).accessibilityIdentifier("feld-geprueft").zahlenTastatur(mitKomma: false)
                EingabeZeile("Davon gekeimt", text: $entwurf.gekeimt).accessibilityIdentifier("feld-gekeimt").zahlenTastatur(mitKomma: false)
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig")
            } footer: {
                Text("Das Ergebnis gilt für diese Probe. Im Beet kann es anders ausfallen. Der Bestand ändert sich dadurch nicht.")
            }
            if !entwurf.gekeimt.isEmpty && entwurf.werte == nil {
                LifeNotice(.warnung, "Bitte gib ganze Zahlen ein. Es können nicht mehr Körner keimen, als du ausgelegt hast.")
            }
        }
    }
}

struct AusleiheFormular: View {
    let artikel: Lagerartikel
    @State private var entwurf = AusleiheEntwurf()
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Verleihen", gueltig: entwurf.gueltig) {
            try GartenDienst(kontext: kontext).verleihen(entwurf, artikel: artikel)
        } inhalt: {
            Section {
                EingabeZeile("An", text: $entwurf.an, hinweis: "z. B. Nachbarin").accessibilityIdentifier("feld-an")
                DatePicker("Seit", selection: $entwurf.seit, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig")
            }
        }
    }
}
