// Mein Wetter – Einstellungen des KI-Assistenten: Dienst, Zugangsschlüssel, Verbrauch (Etappe W8, D097).

import LifeAI
import SwiftUI

struct KIEinstellungenAnsicht: View {
    @Bindable var ki: KIAssistent

    var body: some View {
        Form {
            Section {
                Picker("Dienst", selection: $ki.dienst) {
                    ForEach(KIDienst.allCases) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("ki-dienst")
            } header: {
                Text("Dienst")
            } footer: {
                Text("Modell: \(ki.dienst.modellName) von \(ki.dienst.anbieter). Vor jeder Frage siehst du, was gesendet wird.")
            }
            SchluesselAbschnitt(ki: ki, dienst: ki.dienst).id(ki.dienst)
            KIVerbrauchAbschnitt(verbrauch: ki.verbrauch)
            Section {
                ForEach(KIDienst.allCases) { Link("Kosten bei \($0.anbieter) ansehen", destination: $0.abrechnungsSeite) }
            } header: {
                Text("Abrechnung")
            } footer: {
                Text("Verbindlich ist die Abrechnung beim Anbieter. Dort steht auch, was außerhalb dieser App verbraucht wurde.")
            }
            if !ki.verbrauch.fruehere.isEmpty {
                Section("Frühere Monate") {
                    ForEach(ki.verbrauch.fruehere, id: \.kennung) { eintrag in
                        LabeledContent(eintrag.kennung, value: Anzeige.euro(eintrag.monat.summe))
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Wetter-Assistent")
    }
}

private struct SchluesselAbschnitt: View {
    let ki: KIAssistent
    let dienst: KIDienst
    @State private var eingabe = ""
    @State private var fehlgeschlagen = false
    @State private var fragtEntfernen = false

    var body: some View {
        Section {
            if ki.eingerichtet.contains(dienst) {
                Label("Schlüssel ist hinterlegt", systemImage: "checkmark.circle.fill")
                    .accessibilityIdentifier("ki-schluessel-da")
                Button("Schlüssel entfernen", role: .destructive) { fragtEntfernen = true }
                    .accessibilityIdentifier("ki-schluessel-entfernen")
                    .confirmationDialog("Schlüssel für \(dienst.name) von diesem Gerät entfernen?", isPresented: $fragtEntfernen, titleVisibility: .visible) {
                        Button("Entfernen", role: .destructive) { fehlgeschlagen = !ki.setzeSchluessel(nil, fuer: dienst) }
                    }
            } else {
                SecureField("Zugangsschlüssel einfügen", text: $eingabe)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .textContentType(.oneTimeCode)   // sonst bietet iOS an, den Schlüssel als Passwort zu sichern
                    #endif
                    .accessibilityIdentifier("ki-schluessel-feld")
                Button("Schlüssel speichern") {
                    fehlgeschlagen = !ki.setzeSchluessel(eingabe, fuer: dienst)
                    if !fehlgeschlagen { eingabe = "" }
                }
                .disabled(eingabe.isEmpty)
                .accessibilityIdentifier("ki-schluessel-speichern")
                Link("Schlüssel bei \(dienst.anbieter) anlegen", destination: dienst.schluesselSeite)
            }
            if fehlgeschlagen { Text("Das hat nicht geklappt. Prüfe, ob der Schlüssel vollständig ist.").foregroundStyle(.red) }
        } header: {
            Text("Zugangsschlüssel für \(dienst.name)")
        } footer: {
            Text("Der Schlüssel bleibt im Schlüsselbund dieses Geräts und kommt nicht in Sicherungen. Das Konto bei \(dienst.anbieter) wird getrennt von einem \(dienst.name)-Abo abgerechnet.")
        }
    }
}

/// Verbrauch des laufenden Monats mit Balken; färbt sich an den Warnschwellen.
struct KIVerbrauchAbschnitt: View {
    let verbrauch: KIVerbrauch

    var body: some View {
        let monat = verbrauch.aktuell
        let prozent = verbrauch.prozent
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(Anzeige.euro(monat.summe)) von \(Anzeige.euro(verbrauch.limit))")
                    Spacer()
                    Text("\(prozent) %").monospacedDigit()
                }
                ProgressView(value: min(1, Double(monat.summe) / Double(max(1, verbrauch.limit))))
                    .tint(prozent >= 90 ? .red : prozent >= 50 ? .orange : .blue)
                if let schwelle = KIVerbrauch.warnschwellen.last(where: { prozent >= $0 }) {
                    Label("Mehr als \(schwelle) % des Monatslimits sind verbraucht.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("ki-verbrauch")
            ForEach(KIDienst.allCases) { dienst in
                let anzahl = monat.fragen[dienst.rawValue] ?? 0
                LabeledContent("\(dienst.name), \(anzahl) \(anzahl == 1 ? "Frage" : "Fragen")", value: Anzeige.euro(monat.kosten[dienst.rawValue] ?? 0))
            }
            if verbrauch.abgleichMoeglich {
                LabeledContent("Davon auf diesem Gerät", value: Anzeige.euro(verbrauch.diesesGeraet.summe))
                    .accessibilityIdentifier("ki-dieses-geraet")
                LabeledContent("Geräte mit Verbrauch", value: "\(verbrauch.geraete)")
            } else {
                Label("Der iCloud-Abgleich ist nicht verfügbar. Es zählt nur dieses Gerät.", systemImage: "icloud.slash")
                    .font(.footnote)
                    .accessibilityIdentifier("ki-ohne-icloud")
            }
        } header: {
            Text("Gesamtverbrauch in diesem Monat")
        } footer: {
            Text("Berechnet aus der Textmenge, die der Anbieter zu jeder Antwort meldet, und den Listenpreisen vom \(KIPreis.stand). 1 US-Dollar zählt als 1,20 €. Gezählt werden alle deine Geräte, die bei derselben iCloud angemeldet sind; neue Fragen erscheinen dort nach kurzer Zeit. In die iCloud gehen nur Beträge und Anzahl. Warnung bei 50, 80 und 90 %, am Limit ist Schluss.")
        }
    }
}

extension View {
    /// Meldung, sobald eine Frage 50, 80 oder 90 % des Monatslimits überschreitet.
    func kiWarnung(_ ki: KIAssistent) -> some View {
        alert("\(ki.warnung ?? 0) % des Monatslimits erreicht",
              isPresented: Binding(get: { ki.warnung != nil }, set: { if !$0 { ki.warnung = nil } })) {
            Button("OK") { ki.warnung = nil }
        } message: {
            Text("Für KI-Fragen sind in diesem Monat noch \(Anzeige.euro(ki.verbrauch.rest)) frei.")
        }
    }
}
