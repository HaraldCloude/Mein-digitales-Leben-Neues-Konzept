// Mein Garten – Bestandsverlauf und Fotos auf der Seite einer Pflanze, Etappe MG5.

import LifeDesign
import PhotosUI
import SwiftData
import SwiftUI

struct BestandAbschnitt: View {
    let pflanze: Pflanze
    @Environment(\.modelContext) private var kontext
    @State private var zugang = false
    @State private var abgang = false
    @State private var alle = false
    @State private var fehler = false

    // Blätter und Hinweise hängen an der Zeile, die sie auslöst: Am Abschnitt bekäme jede Zeile ein eigenes.
    var body: some View {
        let verlauf = pflanze.verlauf
        Section {
            LabeledContent("Anzahl", value: String(pflanze.anzahl))
            Button { zugang = true } label: { Label("Zugang eintragen", systemImage: "plus.circle") }
                .accessibilityIdentifier("zugang")
                .sheet(isPresented: $zugang) { BewegungFormular(pflanze: pflanze, entwurf: BewegungEntwurf(zugang: true)) }
            Button { abgang = true } label: { Label("Abgang eintragen", systemImage: "minus.circle") }
                .disabled(pflanze.anzahl == 0)
                .accessibilityIdentifier("abgang")
                .sheet(isPresented: $abgang) { BewegungFormular(pflanze: pflanze, entwurf: BewegungEntwurf(zugang: false)) }
            if !verlauf.isEmpty {
                ForEach(alle ? verlauf : Array(verlauf.prefix(5))) { zeile($0) }
                if verlauf.count > 5 && !alle { Button("Alle \(verlauf.count) Einträge zeigen") { alle = true } }
                LabeledContent("Anfangsbestand", value: String(pflanze.anfangsbestand)).foregroundStyle(.secondary)
                Button("Letzten Eintrag zurücknehmen") {
                    do { try GartenDienst(kontext: kontext).zuruecknehmen(verlauf[0]) } catch { fehler = true }
                }
                .accessibilityIdentifier("bewegung-zuruecknehmen")
                .fehlerHinweis($fehler)
            }
        } header: {
            Text("Bestand")
        }
    }

    private func zeile(_ b: Bestandsbewegung) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(b.bewegungsart.bezeichnung)
                Text(b.datum.formatted(date: .abbreviated, time: .omitted) + (b.notiz.isEmpty ? "" : " · \(b.notiz)"))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text(b.mengeText).monospacedDigit().accessibilityLabel(b.menge > 0 ? "plus \(b.menge)" : "minus \(abs(b.menge))")
        }
        .accessibilityElement(children: .combine)
    }
}

struct BewegungFormular: View {
    let pflanze: Pflanze
    @State var entwurf: BewegungEntwurf
    @Environment(\.modelContext) private var kontext

    var body: some View {
        let aenderung = entwurf.aenderung(bestand: pflanze.anzahl)
        FormularRahmen(titel: entwurf.zugang ? "Zugang" : "Abgang", gueltig: aenderung != nil) {
            try GartenDienst(kontext: kontext).buchen(entwurf, bei: pflanze)
        } inhalt: {
            Section {
                Picker("Grund", selection: $entwurf.art) { ForEach(entwurf.arten) { Text($0.bezeichnung).tag($0) } }
                EingabeZeile("Anzahl", text: $entwurf.menge).accessibilityIdentifier("feld-menge").zahlenTastatur(mitKomma: false)
                DatePicker("Datum", selection: $entwurf.datum, in: ...Date(), displayedComponents: .date)
                EingabeZeile("Notiz", text: $entwurf.notiz, hinweis: "freiwillig")
            } footer: {
                if let aenderung {
                    Text("Danach: \(pflanze.anzahl + aenderung) Stück." + (pflanze.anzahl + aenderung == 0 ? " Die Pflanze steht dann unter „Früher“." : ""))
                }
            }
            if aenderung == nil {
                LifeNotice(.warnung, entwurf.zugang ? "Bitte gib eine ganze Zahl ab 1 ein." : "Bitte gib eine Zahl von 1 bis \(pflanze.anzahl) ein.")
            }
        }
    }
}

/// Pflanzenfotos (MG5) und Fotos zu Gesundheitsfällen und Tagebucheinträgen (MG12).
protocol GespeichertesFoto: PersistentModel {
    var kennung: UUID { get }
    var aufgenommenAm: Date { get }
    var bild: Data { get }
    @MainActor func loeschen(mit dienst: GartenDienst) throws
}

extension Pflanzenfoto: GespeichertesFoto {
    func loeschen(mit dienst: GartenDienst) throws { try dienst.loeschen(self) }
}

extension Gartenbild: GespeichertesFoto {
    func loeschen(mit dienst: GartenDienst) throws { try dienst.loeschen(self) }
}

struct FotoAbschnitt<Foto: GespeichertesFoto>: View {
    let bilder: [Foto]
    let sichern: ([Fotowerkzeug.Foto]) throws -> Void
    @State private var auswahl: [PhotosPickerItem] = []
    @State private var gezeigt: Foto?
    @State private var laedt = false
    @State private var fehler = false

    var body: some View {
        Section {
            if !bilder.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(bilder) { foto in
                            Button { gezeigt = foto } label: {
                                FotoBild(foto: foto, laengsteSeite: 360)
                                    .frame(width: 120, height: 120)
                                    .clipShape(.rect(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Foto vom \(foto.aufgenommenAm.formatted(date: .long, time: .omitted))")
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
            PhotosPicker(selection: $auswahl, maxSelectionCount: 10, matching: .images) {
                Label("Fotos hinzufügen", systemImage: "photo.badge.plus")
            }
            .disabled(laedt)
            .accessibilityIdentifier("fotos-hinzufuegen")
            .onChange(of: auswahl) {
                guard !auswahl.isEmpty else { return }
                let gewaehlt = auswahl
                auswahl = []
                Task { await hinzufuegen(gewaehlt) }
            }
            .sheet(item: $gezeigt) { FotoSeite(foto: $0) }
            .alert("Nicht alle Fotos ließen sich übernehmen", isPresented: $fehler) { Button("OK", role: .cancel) {} }
            if laedt { ProgressView().frame(maxWidth: .infinity) }
        } header: {
            Text("Fotos")
        } footer: {
            Text("Die App speichert eine verkleinerte Kopie ohne Aufnahmeort. Deine Fotos-App bleibt unverändert.")
        }
    }

    private func hinzufuegen(_ gewaehlt: [PhotosPickerItem]) async {
        laedt = true
        defer { laedt = false }
        var fotos: [Fotowerkzeug.Foto] = []
        for eintrag in gewaehlt {
            guard let daten = try? await eintrag.loadTransferable(type: Data.self),
                  let foto = await Task.detached(operation: { Fotowerkzeug.verkleinern(daten) }).value else { continue }
            fotos.append(foto)
        }
        do { try sichern(fotos) } catch { fehler = true }
        if fotos.count < gewaehlt.count { fehler = true }
    }
}

private struct FotoBild<Foto: GespeichertesFoto>: View {
    let foto: Foto
    let laengsteSeite: Int
    var fuellend = true
    @State private var bild: CGImage?

    var body: some View {
        ZStack {
            if let bild {
                Image(decorative: bild, scale: 1).resizable().aspectRatio(contentMode: fuellend ? .fill : .fit)
            } else {
                Rectangle().fill(.quaternary)
            }
        }
        .task(id: foto.kennung) {
            let (daten, seite) = (foto.bild, laengsteSeite)
            bild = await Task.detached { Fotowerkzeug.bild(daten, laengsteSeite: seite) }.value
        }
    }
}

private struct FotoSeite<Foto: GespeichertesFoto>: View {
    let foto: Foto
    @Environment(\.modelContext) private var kontext
    @Environment(\.dismiss) private var schliessen
    @State private var fragtLoeschen = false
    @State private var fehler = false

    var body: some View {
        let datum = foto.aufgenommenAm.formatted(date: .long, time: .omitted)
        NavigationStack {
            FotoBild(foto: foto, laengsteSeite: Fotowerkzeug.laengsteSeite, fuellend: false)
                .accessibilityElement()
                .accessibilityLabel("Foto vom \(datum)")
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(datum)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Fertig") { schliessen() } }
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Foto löschen", systemImage: "trash", role: .destructive) { fragtLoeschen = true }
                    }
                }
                .confirmationDialog("Foto löschen?", isPresented: $fragtLoeschen, titleVisibility: .visible) {
                    Button("Löschen", role: .destructive) {
                        do {
                            schliessen()
                            try foto.loeschen(mit: GartenDienst(kontext: kontext))
                        } catch { fehler = true }
                    }
                    Button("Abbrechen", role: .cancel) {}
                } message: { Text("Gelöscht wird nur die Kopie in Mein Garten.") }
                .fehlerHinweis($fehler)
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 480)
        #endif
    }
}
