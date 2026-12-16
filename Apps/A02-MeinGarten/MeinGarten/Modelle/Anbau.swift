// Mein Garten – Anbauplan je Beet und Anzucht (Modulkonzept M02.05), Etappe MG8.

import Foundation
import SwiftData

enum Anbaustand: String, CaseIterable, Identifiable, Codable, Sendable {
    case geplant, angebaut, beendet, ausgefallen

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .geplant: "Geplant"
        case .angebaut: "Wächst im Beet"
        case .beendet: "Beendet"
        case .ausgefallen: "Ausgefallen"
        }
    }
}

/// Was wann in einem Beet steht. Auch frühere Jahre lassen sich eintragen, damit die Fruchtfolge stimmt.
@Model
final class Anbau {
    var kennung: UUID = UUID()
    var name: String = ""
    var sorte: String = ""
    /// Kennung des gewählten Steckbriefs; leer = die App sucht nach dem Namen.
    var steckbrief: String = ""
    var beginn: Date = Date.now
    /// `nil` = noch offen; für Hinweise zählt dann das ganze Jahr.
    var ende: Date?
    /// Anbaustand als Text.
    var stand: String = Anbaustand.geplant.rawValue
    var anzahl: Int?
    var notiz: String = ""
    /// Letzter Name des Beetes, falls es gelöscht wird.
    var beetName: String = ""
    var angelegtAm: Date = Date.now
    var beet: Beet?
    var pflanze: Pflanze?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var anbaustand: Anbaustand { Anbaustand(rawValue: stand) ?? .geplant }
    var anzeigebeet: String { beet?.name ?? beetName }
    var jahr: Int { Calendar.current.component(.year, from: beginn) }

    /// „15. Apr. bis 30. Juli“
    var zeitraum: String {
        let form = Date.FormatStyle.dateTime.day().month(.abbreviated)
        guard let ende else { return "ab \(beginn.formatted(form))" }
        let selbesJahr = Calendar.current.isDate(beginn, equalTo: ende, toGranularity: .year)
        return "\(beginn.formatted(form)) bis \(ende.formatted(selbesJahr ? form : form.year()))"
    }

    func steckbrief(in bibliothek: Bibliothek) -> Steckbrief? { bibliothek[steckbrief] ?? bibliothek.finde(name) }
}

/// Eine Aussaat im Haus oder Frühbeet, von den Samen bis zum Auspflanzen.
@Model
final class Anzucht {
    var kennung: UUID = UUID()
    var name: String = ""
    var sorte: String = ""
    var steckbrief: String = ""
    var gesaetAm: Date = Date.now
    /// Zahl der Samen.
    var gesaet: Int = 0
    /// `nil` = noch nicht gezählt.
    var gekeimt: Int?
    var gekeimtAm: Date?
    /// In größere Töpfe gesetzt.
    var pikiertAm: Date?
    /// Nach dem Keimen eingegangen oder weggegeben.
    var verloren: Int = 0
    var ausgepflanzt: Int = 0
    /// Standort der Anzucht, z. B. Fensterbank.
    var ort: String = ""
    var notiz: String = ""
    var beendet: Bool = false
    /// Letzter Name des Saatguts, falls es aus dem Bestand gelöscht wird.
    var saatgutName: String = ""
    var angelegtAm: Date = Date.now
    var saatgut: Lagerartikel?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    /// Gekeimte Samen in Prozent.
    var keimquote: Int? { gekeimt.flatMap { gesaet > 0 ? Int((Double($0) / Double(gesaet) * 100).rounded()) : nil } }
    /// Jungpflanzen, die noch in der Anzucht stehen.
    var uebrig: Int { max(0, (gekeimt ?? 0) - verloren - ausgepflanzt) }
    var laeuft: Bool { !beendet && (gekeimt == nil || uebrig > 0) }
    var anzeigesaatgut: String { saatgut?.anzeigename ?? saatgutName }

    var standText: String {
        guard let gekeimt else { return beendet ? "beendet" : "noch nicht gekeimt" }
        if gekeimt == 0 { return "nichts gekeimt" }
        if uebrig > 0 && !beendet { return "\(uebrig) \(uebrig == 1 ? "Jungpflanze" : "Jungpflanzen")\(pikiertAm == nil ? "" : ", pikiert")" }
        return ausgepflanzt > 0 ? "\(ausgepflanzt) ausgepflanzt" : "beendet"
    }

    func steckbrief(in bibliothek: Bibliothek) -> Steckbrief? { bibliothek[steckbrief] ?? bibliothek.finde(name) }
}

extension Lagerartikel {
    /// „Radieschen (Jahrgang 2025)“
    var anzeigename: String { charge.isEmpty ? name : "\(name) (\(charge))" }
}
