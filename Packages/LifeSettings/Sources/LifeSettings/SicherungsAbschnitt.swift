// LifeSettings – Abschnitt „Sicherung“ (LifeBackup, DATA_MODEL.md 7), Phase P11.
//
// Sichern: Passwort festlegen (zweimal), Speicherort wählen.
// Wiederherstellen: Datei wählen, Passwort eingeben, Rückfrage, dann ersetzen.

import LifeBackup
import LifeDesign
import LifeNotify
import LifeTime
import SwiftUI
import UniformTypeIdentifiers

struct SicherungsAbschnitt: View {
    let konfiguration: GrundblockKonfiguration

    private enum Schritt: Identifiable {
        case passwortFestlegen, passwortEingeben(Data)
        var id: String {
            switch self {
            case .passwortFestlegen: "festlegen"
            case .passwortEingeben: "eingeben"
            }
        }
    }

    @State private var schritt: Schritt?
    @State private var exportDokument: SicherungsDokument?
    @State private var exportiert = false
    @State private var waehltDatei = false
    @State private var bereit: GeleseneSicherung?
    @State private var meldung: LifeNotice?
    @State private var letzte: Date?
    @State private var abstand = 30

    var body: some View {
        Section {
            if let sicherung = konfiguration.sicherung {
                LabeledContent("Letzte Sicherung", value: letzte.map { Zeitangaben().seit($0) } ?? "noch nie")
                    .accessibilityIdentifier("letzte-sicherung")
                    .fileExporter(isPresented: $exportiert, document: exportDokument, contentType: .data,
                                  defaultFilename: Sicherungsdatei.dateiname(appName: konfiguration.app.name)) { ergebnis in
                        switch ergebnis {
                        case .success:
                            konfiguration.sicherungsStand.letzteSicherung = Date()
                            letzte = konfiguration.sicherungsStand.letzteSicherung
                            meldung = LifeNotice(.erledigt, "Sicherung gespeichert.")
                        case .failure:
                            meldung = LifeNotice(.fehler, "Die Sicherung konnte nicht gespeichert werden.")
                        }
                        exportDokument = nil
                    }
                    .fileImporter(isPresented: $waehltDatei, allowedContentTypes: [.data]) { ergebnis in
                        guard case .success(let url) = ergebnis else { return }
                        let zugriff = url.startAccessingSecurityScopedResource()
                        defer { if zugriff { url.stopAccessingSecurityScopedResource() } }
                        guard let daten = try? Data(contentsOf: url) else {
                            meldung = LifeNotice(.fehler, "Die Datei konnte nicht gelesen werden.")
                            return
                        }
                        schritt = .passwortEingeben(daten)
                    }
                    .sheet(item: $schritt) { schritt in
                        switch schritt {
                        case .passwortFestlegen:
                            PasswortAnsicht(festlegen: true) { passwort in erstellen(sicherung, passwort: passwort) }
                        case .passwortEingeben(let daten):
                            PasswortAnsicht(festlegen: false) { passwort in pruefen(daten, sicherung, passwort: passwort) }
                        }
                    }
                    .confirmationDialog("Daten ersetzen?", isPresented: Binding(get: { bereit != nil }, set: { if !$0 { bereit = nil } }),
                                        titleVisibility: .visible) {
                        Button("Ersetzen", role: .destructive) { wiederherstellen(sicherung) }
                        Button("Abbrechen", role: .cancel) { bereit = nil }
                    } message: {
                        Text("Die Sicherung vom \(bereit.map { Zeitangaben().datumKurz($0.erstelltAm) } ?? "") ersetzt alle aktuellen Daten von \(konfiguration.app.name).")
                    }
                Button("Sicherung erstellen") { schritt = .passwortFestlegen }
                    .accessibilityIdentifier("sicherung-erstellen")
                Button("Sicherung wiederherstellen") { waehltDatei = true }
                    .accessibilityIdentifier("sicherung-wiederherstellen")
                if let mitteilungen = konfiguration.mitteilungen {
                    Picker("Erinnern nach", selection: $abstand) {
                        ForEach(MitteilungsEinstellungen.sicherungsAbstaende, id: \.self) { Text("\($0) Tagen").tag($0) }
                    }
                    .onChange(of: abstand) { mitteilungen.einstellungen.sicherungsTage = abstand }
                    .accessibilityIdentifier("sicherung-abstand")
                }
                if let meldung { meldung }
            } else {
                LifeNotice(.info, "Keine eigenen Daten zum Sichern",
                           nebentext: "„Alle Apps sichern“ ist noch nicht eingebaut. Bis dahin sichert jede App sich selbst.")
            }
        } header: {
            Text("Sicherung")
        } footer: {
            if konfiguration.sicherung != nil {
                Text("Die Sicherung wird mit deinem Passwort verschlüsselt. Das Passwort wird nicht gespeichert: Ohne Passwort lässt sich die Sicherung nicht wiederherstellen.")
            }
        }
        .onAppear {
            letzte = konfiguration.sicherungsStand.letzteSicherung
            abstand = konfiguration.mitteilungen?.einstellungen.sicherungsTage ?? 30
        }
    }

    /// Liefert eine Fehlermeldung oder `nil` bei Erfolg.
    private func erstellen(_ sicherung: SicherungsAnbindung, passwort: String) -> String? {
        do {
            let inhalt = try sicherung.exportieren()
            let daten = try Sicherungsdatei.erstellen(inhalt: inhalt, appNummer: konfiguration.app.nummer,
                                                      appName: konfiguration.app.name, datenVersion: sicherung.datenVersion,
                                                      passwort: passwort)
            exportDokument = SicherungsDokument(daten: daten)
            schritt = nil
            exportiert = true
            return nil
        } catch let fehler as SicherungsFehler {
            return fehler.text
        } catch {
            return SicherungsFehler.verschluesselnFehlgeschlagen.text
        }
    }

    private func pruefen(_ daten: Data, _ sicherung: SicherungsAnbindung, passwort: String) -> String? {
        do {
            bereit = try Sicherungsdatei.lesen(daten, passwort: passwort, appNummer: konfiguration.app.nummer,
                                               hoechsteDatenVersion: sicherung.datenVersion)
            schritt = nil
            return nil
        } catch {
            return error.text
        }
    }

    private func wiederherstellen(_ sicherung: SicherungsAnbindung) {
        guard let bereit else { return }
        do {
            try sicherung.wiederherstellen(bereit.inhalt, bereit.datenVersion)
            meldung = LifeNotice(.erledigt, "Sicherung wiederhergestellt.")
        } catch {
            meldung = LifeNotice(.fehler, "Die Sicherung konnte nicht wiederhergestellt werden.")
        }
        self.bereit = nil
    }
}

/// Passwort festlegen (zweimal eingeben) oder eingeben.
struct PasswortAnsicht: View {
    let festlegen: Bool
    /// Liefert eine Fehlermeldung oder `nil`, wenn es weitergeht.
    let weiter: (String) -> String?
    @Environment(\.dismiss) private var schliessen
    @State private var passwort = ""
    @State private var wiederholung = ""
    @State private var fehler: String?

    private var bereit: Bool {
        festlegen ? Sicherungsdatei.passwortReicht(passwort) && passwort == wiederholung : !passwort.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Passwort", text: $passwort)
                        .textContentType(festlegen ? .newPassword : .password)
                        .accessibilityIdentifier("passwort")
                    if festlegen {
                        SecureField("Passwort wiederholen", text: $wiederholung)
                            .textContentType(.newPassword)
                            .accessibilityIdentifier("passwort-wiederholen")
                    }
                } footer: {
                    if festlegen {
                        Text("Mindestens \(Sicherungsdatei.mindestlaenge) Zeichen. Merke dir das Passwort gut: Ohne Passwort lässt sich die Sicherung nicht wiederherstellen.")
                    }
                }
                if let fehler {
                    LifeNotice(.fehler, fehler)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(festlegen ? "Passwort festlegen" : "Passwort eingeben")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Weiter") { fehler = weiter(passwort) }
                        .disabled(!bereit)
                        .accessibilityIdentifier("passwort-weiter")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 260)
        #endif
    }
}
