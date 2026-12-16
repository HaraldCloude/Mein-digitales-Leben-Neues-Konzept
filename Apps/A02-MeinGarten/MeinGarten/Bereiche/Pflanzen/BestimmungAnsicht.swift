// Mein Garten – Pflanze per Foto bestimmen, Etappe MG6 (D118): Fotos zeigen, erst auf Knopfdruck senden, Vorschläge ansehen,
// selbst entscheiden. Die Fotos bleiben im Arbeitsspeicher und sind nach dem Schließen weg.

import LifeConnect
import LifeDesign
import PhotosUI
import SwiftData
import SwiftUI

struct BestimmungAnsicht: View {
    private struct Bild: Identifiable {
        let id = UUID()
        let daten: Data
    }

    @Environment(Bestimmungszugang.self) private var zugang
    @Environment(\.dismiss) private var schliessen
    @State private var bilder: [Bild] = []
    @State private var auswahl: [PhotosPickerItem] = []
    @State private var laedt = false
    @State private var nichtLesbar = false
    @State private var zeigtKamera = false
    @State private var kameraGesperrt = false
    @State private var anfrage: Task<Void, Never>?
    @State private var ergebnis: Bestimmung?
    @State private var meldung: String?
    @State private var abgelehnt = false

    private var frei: Int { PlantNetBestimmung.hoechstensFotos - bilder.count }
    private var sendet: Bool { anfrage != nil }
    private var gesperrt: Bool { frei == 0 || sendet || laedt }

    var body: some View {
        NavigationStack {
            Form {
                fotos
                if !zugang.eingerichtet {
                    BestimmungsSchluessel(zugang: zugang)
                } else if !bilder.isEmpty, ergebnis == nil {
                    senden
                    if abgelehnt { BestimmungsSchluessel(zugang: zugang) }
                }
                if let ergebnis { vorschlaege(ergebnis) }
            }
            .formStyle(.grouped)
            .navigationTitle("Per Foto bestimmen")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { schliessen() }.accessibilityIdentifier("bestimmung-schliessen")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        #endif
        .onAppear { if bilder.isEmpty { bilder = zugang.vorgabe.map { Bild(daten: $0) } } }
        .onChange(of: zugang.eingerichtet) { (meldung, abgelehnt) = (nil, false) }
        .onDisappear { anfrage?.cancel() }
    }

    // MARK: Fotos

    private var fotos: some View {
        Section {
            if !bilder.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                    ForEach(Array(bilder.enumerated()), id: \.element.id) { i, bild in vorschau(bild, nummer: i + 1) }
                }
                .padding(.vertical, 4)
            }
            #if os(iOS)
            if Kamera.vorhanden {
                Button { Task { if await Kamera.anfragen() == .erteilt { zeigtKamera = true } else { kameraGesperrt = true } } } label: {
                    Label("Foto aufnehmen", systemImage: "camera")
                }
                .foregroundStyle(gesperrt ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                .disabled(gesperrt)
                .accessibilityIdentifier("foto-aufnehmen")
                .fullScreenCover(isPresented: $zeigtKamera) {
                    KameraAnsicht { daten in Task { await hinzufuegen([daten]) } }.ignoresSafeArea()
                }
                .alert("Die Kamera ist für Mein Garten nicht erlaubt", isPresented: $kameraGesperrt) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("Du kannst sie in den Einstellungen dieser App unter „Freigaben“ erlauben oder ein vorhandenes Foto auswählen.")
                }
            }
            #endif
            PhotosPicker(selection: $auswahl, maxSelectionCount: max(1, frei), matching: .images) {
                Label("Fotos auswählen", systemImage: "photo.on.rectangle")
            }
            .foregroundStyle(gesperrt ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
            .disabled(gesperrt)
            .accessibilityIdentifier("fotos-auswaehlen")
            .onChange(of: auswahl) {
                guard !auswahl.isEmpty else { return }
                let gewaehlt = auswahl
                auswahl = []
                Task {
                    laedt = true
                    var daten: [Data] = []
                    for eintrag in gewaehlt { if let d = try? await eintrag.loadTransferable(type: Data.self) { daten.append(d) } }
                    if daten.count < gewaehlt.count { nichtLesbar = true }
                    await hinzufuegen(daten)
                }
            }
            .alert("Nicht alle Fotos ließen sich lesen", isPresented: $nichtLesbar) { Button("OK", role: .cancel) {} }
            if laedt { ProgressView().frame(maxWidth: .infinity) }
        } header: {
            Text("Fotos")
        } footer: {
            Text("Bis zu \(PlantNetBestimmung.hoechstensFotos) Fotos derselben Pflanze. Am besten klappt es mit Blatt, Blüte und Frucht, jeweils nah und scharf.")
        }
    }

    private func vorschau(_ bild: Bild, nummer: Int) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let cg = Fotowerkzeug.bild(bild.daten, laengsteSeite: 360) {
                    Image(decorative: cg, scale: 1).resizable().scaledToFill()
                }
            }
            .clipShape(.rect(cornerRadius: 12))
            .accessibilityElement()
            .accessibilityLabel("Foto \(nummer)")
            .accessibilityAddTraits(.isImage)
            .overlay(alignment: .topTrailing) {
                Button {
                    bilder.removeAll { $0.id == bild.id }
                    (ergebnis, meldung) = (nil, nil)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.65))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(sendet)
                .accessibilityLabel("Foto \(nummer) entfernen")
                .accessibilityIdentifier("foto-entfernen-\(nummer)")
            }
    }

    private func hinzufuegen(_ daten: [Data]) async {
        laedt = true
        defer { laedt = false }
        for original in daten where frei > 0 {
            if let foto = await Task.detached(operation: { Fotowerkzeug.verkleinern(original) }).value {
                bilder.append(Bild(daten: foto.daten))
                (ergebnis, meldung) = (nil, nil)
            } else { nichtLesbar = true }
        }
    }

    // MARK: Senden

    private var senden: some View {
        Section {
            LabeledContent("Empfänger", value: "Pl@ntNet")
            LabeledContent("Inhalt", value: "\(bilder.count == 1 ? "1 Foto" : "\(bilder.count) Fotos"), \(groesse)")
            Button(sendet ? "Wird bestimmt …" : "An Pl@ntNet senden") { bestimmen() }
                .disabled(sendet || laedt)
                .accessibilityIdentifier("bestimmung-senden")
            if sendet { ProgressView().frame(maxWidth: .infinity) }
            if let meldung { LifeNotice(.warnung, meldung) }
        } header: {
            Text("Das wird gesendet")
        } footer: {
            Text("Nur die Fotos oben, verkleinert und ohne Aufnahmeort, dazu dein Zugangsschlüssel. Nichts aus deinem Garten. Laut Pl@ntNet werden die Fotos nicht gespeichert.")
        }
    }

    private var groesse: String {
        Int64(bilder.reduce(0) { $0 + $1.daten.count }).formatted(.byteCount(style: .file).locale(Locale(identifier: "de_DE")))
    }

    private func bestimmen() {
        (meldung, abgelehnt) = (nil, false)
        let fotos = bilder.map(\.daten)
        anfrage = Task {
            do throws(Bestimmungsfehler) { ergebnis = try await zugang.bestimmen(fotos) } catch {
                (meldung, abgelehnt) = (error.meldung, error == .schluesselAbgelehnt)
            }
            anfrage = nil
        }
    }

    // MARK: Vorschläge

    @ViewBuilder
    private func vorschlaege(_ ergebnis: Bestimmung) -> some View {
        Section {
            BestimmungsWarnung()
            ForEach(ergebnis.vorschlaege) { v in
                NavigationLink { VorschlagSeite(vorschlag: v) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(v.anzeigename)
                            if !v.namen.isEmpty { Text(v.botanisch).font(.subheadline).italic().foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Text(v.prozentText).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("bestimmung-\(v.botanisch)")
            }
        } header: {
            Text("Vorschläge")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Die Prozente schätzt Pl@ntNet." + (ergebnis.nochFrei.map { " Heute sind noch \($0) Bestimmungen frei." } ?? ""))
                Link("Bestimmt mit Pl@ntNet", destination: PlantNetBestimmung.webseite)
            }
        }
    }
}

private struct BestimmungsWarnung: View {
    var body: some View {
        LifeNotice(.warnung, "Das Ergebnis kann falsch sein und sagt nicht, ob eine Pflanze essbar oder giftig ist. Iss nichts, was du nur per Foto bestimmt hast.")
    }
}

/// Eine mögliche Art: ansehen und, wenn sie stimmt, übernehmen.
private struct VorschlagSeite: View {
    let vorschlag: Bestimmungsvorschlag
    @Query private var eigene: [EigenerSteckbrief]
    @State private var pflanzt = false
    @State private var wuenscht = false
    @State private var legtAn = false
    @State private var erledigt: String?

    var body: some View {
        let bekannt = Bibliothek(eigene: eigene).finde(botanisch: vorschlag.botanisch)
        Form {
            Section {
                LabeledContent("Botanisch", value: vorschlag.botanisch)
                if vorschlag.namen.count > 1 { LabeledContent("Auch", value: vorschlag.namen.dropFirst().joined(separator: ", ")) }
                if !vorschlag.familie.isEmpty { LabeledContent("Familie", value: vorschlag.familie) }
                LabeledContent("Wahrscheinlichkeit", value: vorschlag.prozentText)
            } footer: {
                Text("Vergleiche die Pflanze mit Bildern im Netz oder in einem Buch, bevor du sie übernimmst.")
            }
            Section {
                BestimmungsWarnung()
                if let eintrag = Giftliste.eintrag(fuer: vorschlag.botanisch) {
                    LifeNotice(.warnung, "\(eintrag.risiko) für kleine Kinder laut amtlicher Liste. Giftige Teile: \(eintrag.teile).")
                }
            }
            Section {
                if let erledigt { LifeNotice(.erledigt, erledigt) }
                Button("In den Garten eintragen") { pflanzt = true }
                    .accessibilityIdentifier("bestimmung-pflanzen")
                    .sheet(isPresented: $pflanzt) {
                        PflanzeFormular(entwurf: vorschlag.pflanze(bekannt)) { erledigt = "Steht jetzt unter „Im Garten“." }
                    }
                Button("Auf die Wunschliste") { wuenscht = true }
                    .accessibilityIdentifier("bestimmung-wuenschen")
                    .sheet(isPresented: $wuenscht) {
                        WunschFormular(entwurf: vorschlag.wunsch(bekannt), nachSichern: { erledigt = "Steht jetzt auf der Wunschliste." })
                    }
                if let bekannt {
                    NavigationLink("Steckbrief „\(bekannt.name)“ ansehen") { SteckbriefSeite(id: bekannt.id) }
                        .accessibilityIdentifier("bestimmung-steckbrief")
                } else {
                    Button("Als Steckbrief anlegen") { legtAn = true }
                        .accessibilityIdentifier("bestimmung-anlegen")
                        .sheet(isPresented: $legtAn) {
                            SteckbriefFormular(vorausgefuellt: vorschlag.steckbrief) { erledigt = "Steht jetzt in der Bibliothek." }
                        }
                }
            } header: {
                Text("Übernehmen")
            } footer: {
                Text("Vor dem Sichern kannst du alles ändern.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle(vorschlag.anzeigename)
    }
}

/// Schlüssel eingeben oder entfernen; in den Einstellungen und beim ersten Bestimmen.
struct BestimmungsSchluessel: View {
    let zugang: Bestimmungszugang
    @State private var eingabe = ""
    @State private var fehlgeschlagen = false
    @State private var fragtEntfernen = false

    var body: some View {
        Section {
            if zugang.eingerichtet {
                Label("Schlüssel ist hinterlegt", systemImage: "checkmark.circle.fill").accessibilityIdentifier("plantnet-schluessel-da")
                Button("Schlüssel entfernen", role: .destructive) { fragtEntfernen = true }
                    .accessibilityIdentifier("plantnet-schluessel-entfernen")
                    .confirmationDialog("Schlüssel für Pl@ntNet von diesem Gerät entfernen?", isPresented: $fragtEntfernen, titleVisibility: .visible) {
                        Button("Entfernen", role: .destructive) { fehlgeschlagen = !zugang.setze(nil) }
                        Button("Abbrechen", role: .cancel) {}
                    }
            } else {
                SecureField("Zugangsschlüssel einfügen", text: $eingabe)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .textContentType(.oneTimeCode)   // sonst bietet iOS an, den Schlüssel als Passwort zu sichern
                    #endif
                    .submitLabel(.done)
                    .onSubmit { if !eingabe.isEmpty { speichern() } }
                    .accessibilityIdentifier("plantnet-schluessel-feld")
                Button("Schlüssel speichern") { speichern() }
                .disabled(eingabe.isEmpty)
                .accessibilityIdentifier("plantnet-schluessel-speichern")
                Link("1. Kostenloses Konto anlegen", destination: PlantNetBestimmung.kontoSeite)
                Link("2. Schlüssel anzeigen und kopieren", destination: PlantNetBestimmung.schluesselSeite)
            }
            if fehlgeschlagen { LifeNotice(.warnung, "Das hat nicht geklappt. Prüfe, ob der Schlüssel vollständig und ohne Leerzeichen ist.") }
        } header: {
            Text("Zugang zu Pl@ntNet")
        } footer: {
            Text("Für die Bestimmung per Foto brauchst du einen eigenen Schlüssel, kostenlos für bis zu 500 Bestimmungen am Tag. Er bleibt im Schlüsselbund dieses Geräts und kommt nicht in Sicherungen.")
        }
    }

    private func speichern() {
        fehlgeschlagen = !zugang.setze(eingabe)
        if !fehlgeschlagen { eingabe = "" }
    }
}
