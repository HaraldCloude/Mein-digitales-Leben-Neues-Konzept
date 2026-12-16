// Mein Garten – Steckbriefe aus Dateien übernehmen (Markdown, Text, PDF), mit Vorschau, Etappen MG5 und MG8 (D117, D121).

import LifeDesign
import PDFKit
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
    /// Namen der Dateien, in denen nichts zu finden war.
    let ohneFund: [String]
    var wahl: [UUID: Importart]
    private let bibliothek: Bibliothek

    init(pflanzen: [Angabenleser.Importpflanze], bibliothek: Bibliothek, ohneFund: [String] = []) {
        self.pflanzen = pflanzen
        self.ohneFund = ohneFund
        self.bibliothek = bibliothek
        wahl = Dictionary(uniqueKeysWithValues: pflanzen.map { ($0.id, bibliothek.finde($0.steckbrief.name) == nil ? .neu : .nichts) })
    }

    func vorhanden(_ p: Angabenleser.Importpflanze) -> Steckbrief? { bibliothek.finde(p.steckbrief.name) }

    /// Gemeinsame Wahl für alles, was es schon gibt; `nil`, wenn die Wahl gemischt ist.
    var wahlFuerVorhandene: Importart? {
        get {
            let arten = Set(pflanzen.filter { vorhanden($0) != nil }.map { wahl[$0.id] ?? .nichts })
            return arten.count == 1 ? arten.first : nil
        }
        set {
            guard let newValue else { return }
            for p in pflanzen where vorhanden(p) != nil { wahl[p.id] = newValue }
        }
    }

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
        FormularRahmen(titel: "Steckbriefe importieren", gueltig: !vorschau.ergebnis.isEmpty) {
            try GartenDienst(kontext: kontext).sichern(vorschau.ergebnis)
        } inhalt: {
            Section {
                Text(vorschau.pflanzen.count == 1 ? "Eine Pflanze gefunden." : "\(vorschau.pflanzen.count) Pflanzen gefunden.")
                Text("Noch ist nichts gespeichert. Prüfe die Angaben und tippe dann auf „Sichern“.").foregroundStyle(.secondary)
                if vorschau.pflanzen.count(where: { vorschau.vorhanden($0) != nil }) > 1 {
                    Picker("Alle schon vorhandenen", selection: $vorschau.wahlFuerVorhandene) {
                        if vorschau.wahlFuerVorhandene == nil { Text("Einzeln gewählt").tag(Importart?.none) }
                        ForEach([Importart.nichts, .ergaenzen, .ersetzen]) { Text($0.bezeichnung).tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("import-alle")
                }
                if !vorschau.ohneFund.isEmpty {
                    LifeNotice(.warnung, "Hier hat die App nichts gefunden: \(vorschau.ohneFund.joined(separator: ", "))")
                }
            }
            ForEach(vorschau.pflanzen) { p in
                let vorhanden = vorschau.vorhanden(p)
                Section(p.steckbrief.name) {
                    if p.ausFliesstext { LifeNotice(.info, "Aus frei geschriebenem Text gelesen. Bitte prüfe jede Angabe.") }
                    if let vorhanden { LifeNotice(.info, "„\(vorhanden.name)“ steht schon in der Bibliothek.") }
                    Picker("Übernehmen", selection: Binding(get: { vorschau.wahl[p.id] ?? .nichts }, set: { vorschau.wahl[p.id] = $0 })) {
                        ForEach(Importart.allCases.filter { vorhanden != nil || $0 == .neu || $0 == .nichts }) { Text($0.bezeichnung).tag($0) }
                    }
                    .accessibilityIdentifier("import-\(p.steckbrief.name)")
                    ForEach(Steckbrieffeld.allCases.filter { $0 != .gruppe || p.steckbrief.gruppe != .sonstige }) { feld in
                        if let wert = Angabenleser.wert(feld, in: p.steckbrief) {
                            if feld == .notiz && wert.count > 120 {
                                DisclosureGroup("Notiz") { Text(wert).font(.subheadline) }
                            } else {
                                LabeledContent(feld.bezeichnung, value: wert)
                            }
                        }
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

    /// Mehr als ein Megabyte Text ist kein Steckbrief; PDF-Dateien enthalten oft Bilder.
    private static let hoechstens = (text: 1_000_000, pdf: 30_000_000)

    /// Oberflächen-Tests können die Dateiauswahl des Systems nicht bedienen und bekommen einen erfundenen Text.
    private static let testtext: [(name: String, text: String?)]? = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest") ? [
        ("Musterrübe", "---\ntype: pflanze\ngruppe: gemüse\nhoehe_cm: \"30-50\"\nlicht:\n  - sonne\ntags:\n  - garten\n---\n\n# Musterrübe\n\n## Beschreibung\n\nErfundene Rübe für den Test. Sie steht nur hier, damit die Vorschau eine lange Notiz zeigt, die sich aufklappen lässt.\n\n### Aussaatzeit\n\n- **Vorkultur innen:** Nicht üblich\n- **Direktsaat Freiland:** April bis Juni\n"),
        ("Test", "# Musterkresse\n- Botanischer Name: Exemplum majus\n- Höhe: 30 bis 80 cm\n- Lieblingsfarbe: Orange\n\n# Tomate\n- Pflanzabstand: 60 cm")] : nil

    func body(content: Content) -> some View {
        content
            .onChange(of: waehlt) {
                guard waehlt, let texte = Self.testtext else { return }
                waehlt = false
                zeigen(texte)
            }
            .fileImporter(isPresented: Self.testtext == nil ? $waehlt : .constant(false), allowedContentTypes: [UTType(filenameExtension: "md") ?? .plainText, .plainText, .pdf], allowsMultipleSelection: true) { ergebnis in
                guard case .success(let dateien) = ergebnis else { return }
                zeigen(dateien.map { ($0.deletingPathExtension().lastPathComponent, Self.text($0)) })
            }
            .sheet(item: $vorschau) { MarkdownImportSeite(vorschau: $0) }
            .alert("Import nicht möglich", isPresented: Binding(get: { meldung != nil }, set: { if !$0 { meldung = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(meldung ?? "") }
    }

    /// `nil`, wenn die Datei zu groß ist oder keinen Text enthält, z. B. ein eingescanntes PDF.
    private static func text(_ datei: URL) -> String? {
        let freigegeben = datei.startAccessingSecurityScopedResource()
        defer { if freigegeben { datei.stopAccessingSecurityScopedResource() } }
        let pdf = UTType(filenameExtension: datei.pathExtension)?.conforms(to: .pdf) == true
        guard let groesse = try? datei.resourceValues(forKeys: [.fileSizeKey]).fileSize, groesse <= (pdf ? hoechstens.pdf : hoechstens.text),
              let daten = try? Data(contentsOf: datei) else { return nil }
        return pdf ? PDFDocument(data: daten)?.string : String(data: daten, encoding: .utf8)
    }

    private func zeigen(_ dateien: [(name: String, text: String?)]) {
        var pflanzen: [Angabenleser.Importpflanze] = [], ohneFund: [String] = []
        for datei in dateien {
            let funde = datei.text.map { Angabenleser.datei($0, dateiname: datei.name) } ?? []
            if funde.isEmpty { ohneFund.append(datei.name) } else { pflanzen += funde }
        }
        if pflanzen.isEmpty {
            meldung = "Die App hat keine Angaben zu einer Pflanze gefunden. Am besten klappt es mit „# Name“ und darunter Zeilen wie „- Höhe: 30 cm“. Eingescannte PDF-Dateien enthalten keinen lesbaren Text."
        } else {
            vorschau = Importvorschau(pflanzen: pflanzen, bibliothek: bibliothek(), ohneFund: ohneFund)
        }
    }
}
