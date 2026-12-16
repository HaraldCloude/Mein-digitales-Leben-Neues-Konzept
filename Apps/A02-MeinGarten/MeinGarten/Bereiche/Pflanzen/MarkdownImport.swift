// Mein Garten – Steckbriefe aus einer Markdown-Datei übernehmen, mit Vorschau, Etappe MG5 (D117).

import LifeDesign
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Was mit einer Pflanze aus der Datei geschieht. Vorhandenes ändert sich nur auf ausdrückliche Wahl.
enum Importart: String, CaseIterable, Identifiable {
    case neu, nichts, ergaenzen, ersetzen

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .neu: "Neu anlegen"
        case .nichts: "Nicht übernehmen"
        case .ergaenzen: "Nur Fehlendes ergänzen"
        case .ersetzen: "Vorhandene Werte ersetzen"
        }
    }
}

struct Importvorschau: Identifiable {
    let id = UUID()
    var pflanzen: [Angabenleser.Importpflanze]
    var wahl: [UUID: Importart]
    private let bibliothek: Bibliothek

    init(pflanzen: [Angabenleser.Importpflanze], bibliothek: Bibliothek) {
        self.pflanzen = pflanzen
        self.bibliothek = bibliothek
        wahl = Dictionary(uniqueKeysWithValues: pflanzen.map { ($0.id, bibliothek.finde($0.steckbrief.name) == nil ? .neu : .nichts) })
    }

    func vorhanden(_ p: Angabenleser.Importpflanze) -> Steckbrief? { bibliothek.finde(p.steckbrief.name) }

    /// Die Steckbriefe, die gespeichert werden.
    var ergebnis: [Steckbrief] {
        var neu: [String: Steckbrief] = [:], reihe: [String] = []
        for p in pflanzen {
            let art = wahl[p.id] ?? .nichts
            guard art != .nichts else { continue }
            var ziel = p.steckbrief
            if art != .neu, let alt = vorhanden(p) {
                ziel = neu[alt.id] ?? alt
                for feld in Steckbrieffeld.allCases {
                    guard let wert = Angabenleser.wert(feld, in: p.steckbrief), feld != .gruppe || p.steckbrief.gruppe != .sonstige else { continue }
                    if art == .ersetzen || Angabenleser.wert(feld, in: ziel) == nil { Angabenleser.eintragen(feld, wert, in: &ziel) }
                }
            }
            if neu[ziel.id] == nil { reihe.append(ziel.id) }
            neu[ziel.id] = ziel
        }
        return reihe.compactMap { neu[$0] }
    }
}

struct MarkdownImportSeite: View {
    @State var vorschau: Importvorschau
    @Environment(\.modelContext) private var kontext

    var body: some View {
        FormularRahmen(titel: "Datei importieren", gueltig: !vorschau.ergebnis.isEmpty) {
            try GartenDienst(kontext: kontext).sichern(vorschau.ergebnis)
        } inhalt: {
            Section {
                Text(vorschau.pflanzen.count == 1 ? "Eine Pflanze gefunden." : "\(vorschau.pflanzen.count) Pflanzen gefunden.")
                Text("Noch ist nichts gespeichert. Prüfe die Angaben und tippe dann auf „Sichern“.").foregroundStyle(.secondary)
            }
            ForEach(vorschau.pflanzen) { p in
                let vorhanden = vorschau.vorhanden(p)
                Section(p.steckbrief.name) {
                    if let vorhanden { LifeNotice(.info, "„\(vorhanden.name)“ steht schon in der Bibliothek.") }
                    Picker("Übernehmen", selection: Binding(get: { vorschau.wahl[p.id] ?? .nichts }, set: { vorschau.wahl[p.id] = $0 })) {
                        ForEach(Importart.allCases.filter { vorhanden != nil || $0 == .neu || $0 == .nichts }) { Text($0.bezeichnung).tag($0) }
                    }
                    .accessibilityIdentifier("import-\(p.steckbrief.name)")
                    ForEach(Steckbrieffeld.allCases.filter { $0 != .gruppe || p.steckbrief.gruppe != .sonstige }) { feld in
                        if let wert = Angabenleser.wert(feld, in: p.steckbrief) { LabeledContent(feld.bezeichnung, value: wert) }
                    }
                    if !p.nichtErkannt.isEmpty {
                        LifeNotice(.warnung, "Nicht erkannt und nicht übernommen: \(p.nichtErkannt.joined(separator: "; "))")
                    }
                }
            }
        }
    }
}

extension View {
    /// Dateiauswahl und Vorschau.
    func markdownImport(waehlt: Binding<Bool>, bibliothek: @escaping () -> Bibliothek) -> some View {
        modifier(MarkdownAuswahl(waehlt: waehlt, bibliothek: bibliothek))
    }
}

private struct MarkdownAuswahl: ViewModifier {
    @Binding var waehlt: Bool
    let bibliothek: () -> Bibliothek
    @State private var vorschau: Importvorschau?
    @State private var meldung: String?

    /// Mehr als ein Megabyte Text ist kein Steckbrief.
    private static let hoechstens = 1_000_000

    /// Oberflächen-Tests können die Dateiauswahl des Systems nicht bedienen und bekommen einen erfundenen Text.
    private static let testtext: String? = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")
        ? "# Musterkresse\n- Botanischer Name: Exemplum majus\n- Höhe: 30 bis 80 cm\n- Lieblingsfarbe: Orange\n\n# Tomate\n- Pflanzabstand: 60 cm" : nil

    func body(content: Content) -> some View {
        content
            .onChange(of: waehlt) {
                guard waehlt, let text = Self.testtext else { return }
                waehlt = false
                zeigen(text, name: "Test")
            }
            .fileImporter(isPresented: Self.testtext == nil ? $waehlt : .constant(false), allowedContentTypes: [UTType(filenameExtension: "md") ?? .plainText, .plainText]) { ergebnis in
                guard case .success(let datei) = ergebnis else { return }
                lesen(datei)
            }
            .sheet(item: $vorschau) { MarkdownImportSeite(vorschau: $0) }
            .alert("Import nicht möglich", isPresented: Binding(get: { meldung != nil }, set: { if !$0 { meldung = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(meldung ?? "") }
    }

    private func lesen(_ datei: URL) {
        let freigegeben = datei.startAccessingSecurityScopedResource()
        defer { if freigegeben { datei.stopAccessingSecurityScopedResource() } }
        guard let daten = try? Data(contentsOf: datei), daten.count <= Self.hoechstens, let text = String(data: daten, encoding: .utf8) else {
            meldung = "Die Datei lässt sich nicht als Text lesen oder ist zu groß."
            return
        }
        zeigen(text, name: datei.deletingPathExtension().lastPathComponent)
    }

    private func zeigen(_ text: String, name: String) {
        let pflanzen = Angabenleser.markdown(text, dateiname: name)
        if pflanzen.isEmpty {
            meldung = "In der Datei steht keine Pflanze in der erwarteten Form. Beginne mit „# Name“ und schreibe darunter Zeilen wie „- Höhe: 30 cm“."
        } else {
            vorschau = Importvorschau(pflanzen: pflanzen, bibliothek: bibliothek())
        }
    }
}
