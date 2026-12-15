// Mein Wetter – KI-Wetterassistent (Mein Wetter 2.0, Etappe W8, Konzept Bereich 10).
// Ablauf: Frage eingeben → Vorschau mit dem vollständigen Inhalt → „Senden“ → Antwort. Nichts geht ohne Vorschau hinaus (D028).

import LifeAI
import LifeConnect
import SwiftData
import SwiftUI

struct AssistentAnsicht: View {
    let dienste: AppDienste
    @Environment(\.modelContext) private var kontext
    @Environment(\.calendar) private var kalender
    @Environment(\.dismiss) private var schliessen
    @State private var orte: [Ort] = []
    @State private var ortKennung: UUID?
    @State private var text = ""
    @State private var bereitetVor = false
    @State private var vorschau: Vorschau?
    @State private var ergebnis: KIAssistent.Ergebnis?
    @State private var gestellteFrage = ""
    @State private var fehler: String?

    struct Vorschau: Hashable, Identifiable {
        let id = UUID()
        var frage: KIFrage
        var dienst: KIDienst
        var text: String
        static func == (a: Self, b: Self) -> Bool { a.id == b.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    private var ki: KIAssistent { dienste.ki }
    private var eingabe: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        @Bindable var ki = dienste.ki
        NavigationStack {
            Form {
                if !ki.eingerichtet.contains(ki.dienst) {
                    Section {
                        Text("Für \(ki.dienst.name) ist noch kein Zugangsschlüssel hinterlegt.")
                        NavigationLink("Assistent einrichten") { KIEinstellungenAnsicht(ki: ki) }
                            .accessibilityIdentifier("assistent-einrichten")
                    }
                }
                frageAbschnitt(dienst: $ki.dienst)
                if let fehler {
                    Section { Label(fehler, systemImage: "exclamationmark.triangle").accessibilityIdentifier("assistent-fehler") }
                }
                if let ergebnis { antwortAbschnitt(ergebnis) }
                KIVerbrauchAbschnitt(verbrauch: ki.verbrauch)
            }
            .formStyle(.grouped)
            .navigationTitle("Wetter-Assistent")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { schliessen() }.accessibilityIdentifier("assistent-schliessen")
                }
            }
            .navigationDestination(item: $vorschau) { v in
                VorschauAnsicht(vorschau: v, verbrauch: ki.verbrauch) {
                    vorschau = nil
                    Task { await senden(v) }
                }
            }
            .kiWarnung(ki)
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 620)
        #endif
        .onAppear {
            orte = OrteDienst(kontext: kontext).orte()
            if ortKennung == nil { ortKennung = (orte.first(where: \.istWohnort) ?? orte.first)?.kennung }
        }
    }

    private func frageAbschnitt(dienst: Binding<KIDienst>) -> some View {
        Section {
            if orte.isEmpty {
                Text("Füge zuerst im Bereich „Orte“ einen Ort hinzu.").foregroundStyle(.secondary)
            } else {
                Picker("Ort", selection: $ortKennung) {
                    ForEach(orte, id: \.kennung) { Text($0.name).tag(Optional($0.kennung)) }
                }
                .accessibilityIdentifier("assistent-ort")
            }
            Picker("Dienst", selection: dienst) {
                ForEach(KIDienst.allCases) { Text($0.name).tag($0) }
            }
            .accessibilityIdentifier("assistent-dienst")
            TextField("Deine Frage zum Wetter", text: $text, axis: .vertical)
                .lineLimit(2...5)
                .onChange(of: text) { if text.count > Wetterfrage.hoechstlaenge { text = String(text.prefix(Wetterfrage.hoechstlaenge)) } }
                .accessibilityIdentifier("assistent-frage")
            ForEach(Wetterfrage.beispiele, id: \.self) { beispiel in
                Button(beispiel) { text = beispiel }
                    .font(.callout)
                    .accessibilityIdentifier("assistent-beispiel")
            }
            Button {
                Task { await vorbereiten() }
            } label: {
                HStack {
                    Text("Vorschau ansehen").bold()
                    if bereitetVor || ki.laeuft { Spacer(); ProgressView() }
                }
            }
            .disabled(eingabe.isEmpty || ortKennung == nil || bereitetVor || ki.laeuft || !ki.eingerichtet.contains(ki.dienst))
            .accessibilityIdentifier("assistent-vorschau")
        } footer: {
            Text(ki.laeuft ? "\(ki.dienst.name) antwortet …" : "Es wird noch nichts gesendet. Zuerst siehst du, was an \(ki.dienst.anbieter) geht.")
        }
    }

    private func antwortAbschnitt(_ e: KIAssistent.Ergebnis) -> some View {
        Section {
            Text(gestellteFrage).foregroundStyle(.secondary)
            Text(e.antwort.text).textSelection(.enabled).accessibilityIdentifier("assistent-antwort")
            if e.antwort.abgeschnitten { Text("Die Antwort wurde gekürzt.").foregroundStyle(.secondary) }
        } header: {
            Text("Antwort")
        } footer: {
            Text("Von \(e.dienst.modellName), Kosten etwa \(Anzeige.euro(e.kosten)). KI-Antworten können falsch sein. Bei Unwetter gelten die amtlichen Warnungen. Wetterdaten: Deutscher Wetterdienst über Bright Sky, ohne nahe Station Open-Meteo.")
        }
    }

    /// Sammelt die Daten über dieselben Wege wie die Wetteransicht und öffnet die Vorschau.
    private func vorbereiten() async {
        guard let ort = orte.first(where: { $0.kennung == ortKennung }) else { return }
        bereitetVor = true
        defer { bereitetVor = false }
        fehler = nil
        let (dienst, frage, jetzt) = (ki.dienst, eingabe, Date())
        let wetter = WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext)
        let abfrage = Ortsabfrage(ort)
        do {
            let vorhersage = try await wetter.wetter(abfrage, erzwingen: false).vorhersage
            let warnungen = ort.ohneWarngebiet ? nil : try? await wetter.warnungen(abfrage, erzwingen: false).warnungen
            var giessen: Gartenrechnung.Giessempfehlung?
            if ort.ortRolle == .garten, let vorher = try? await dienste.garten.letzteTage(ort.koordinate, kalender: kalender) {
                giessen = Gartenrechnung.giessempfehlung(stunden: vorher + vorhersage.stunden, heute: jetzt,
                                                         breite: ort.koordinate.breitengrad, kalender: kalender)
            }
            vorschau = Vorschau(frage: Wetterfrage.erstellen(frage: frage, ort: ort.name, vorhersage: vorhersage, warnungen: warnungen,
                                                            giessen: giessen, jetzt: jetzt, kalender: kalender),
                                dienst: dienst, text: frage)
        } catch {
            fehler = "Das Wetter für \(ort.name) ist gerade nicht abrufbar: \(WetterViewModel.hinweisText(error))"
        }
    }

    private func senden(_ v: Vorschau) async {
        (ergebnis, fehler, gestellteFrage) = (nil, nil, v.text)
        do {
            ergebnis = try await ki.fragen(v.frage, an: v.dienst)
            text = ""
        } catch {
            fehler = error.text(v.dienst)
        }
    }
}

/// Zeigt genau das, was gesendet wird. Erst „Senden“ schickt es ab.
private struct VorschauAnsicht: View {
    let vorschau: AssistentAnsicht.Vorschau
    let verbrauch: KIVerbrauch
    let senden: () -> Void

    private var hoechstkosten: Int { vorschau.frage.hoechstkosten(vorschau.dienst) }
    private var passt: Bool { hoechstkosten <= verbrauch.rest }

    var body: some View {
        Form {
            Section {
                LabeledContent("Empfänger", value: "\(vorschau.dienst.anbieter) (\(vorschau.dienst.modellName))")
                LabeledContent("Kostet höchstens", value: Anzeige.euro(hoechstkosten))
                LabeledContent("Noch frei im Monat", value: Anzeige.euro(verbrauch.rest))
                if passt {
                    Button("An \(vorschau.dienst.name) senden", systemImage: "paperplane.fill", action: senden)
                        .bold()
                        .accessibilityIdentifier("assistent-senden")
                } else {
                    Label("Das Monatslimit reicht für diese Frage nicht mehr.", systemImage: "nosign")
                        .accessibilityIdentifier("assistent-gesperrt")
                }
            } footer: {
                Text("Gesendet wird nur der Text unten, dazu dein Zugangsschlüssel zur Anmeldung. Für das Speichern beim Empfänger gelten dessen Regeln.")
            }
            Section("Frage und Wetterdaten") {
                Text(vorschau.frage.inhalt).font(.footnote).textSelection(.enabled)
                    .accessibilityIdentifier("assistent-inhalt")
            }
            Section("Regeln für die Antwort") {
                Text(vorschau.frage.anweisung).font(.footnote).textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Das wird gesendet")
    }
}
