// Mein Garten – Zu- und Abgänge, Fotos und Wunschliste, Etappe MG5.

import Foundation
import SwiftData

enum Bewegungsart: String, CaseIterable, Identifiable, Codable, Sendable {
    case gekauft, gezogen, vermehrt, geschenkt, sonstigerZugang
    case abgestorben, abgegeben, entfernt, geerntet, sonstigerAbgang
    /// Die Anzahl wurde beim Bearbeiten der Pflanze geändert.
    case korrektur

    var id: String { rawValue }

    static let zugaenge: [Bewegungsart] = [.gekauft, .gezogen, .vermehrt, .geschenkt, .sonstigerZugang]
    static let abgaenge: [Bewegungsart] = [.abgestorben, .abgegeben, .entfernt, .geerntet, .sonstigerAbgang]

    var bezeichnung: String {
        switch self {
        case .gekauft: "Gekauft"
        case .gezogen: "Selbst gezogen"
        case .vermehrt: "Geteilt oder vermehrt"
        case .geschenkt: "Geschenkt bekommen"
        case .sonstigerZugang: "Sonstiger Zugang"
        case .abgestorben: "Abgestorben"
        case .abgegeben: "Abgegeben"
        case .entfernt: "Entfernt"
        case .geerntet: "Abgeerntet"
        case .sonstigerAbgang: "Sonstiger Abgang"
        case .korrektur: "Anzahl berichtigt"
        }
    }
}

/// Ein Zu- oder Abgang. Den Anfangsbestand rechnet die App aus, deshalb brauchen ältere Pflanzen keinen Eintrag.
@Model
final class Bestandsbewegung {
    var kennung: UUID = UUID()
    /// Bewegungsart als Text.
    var art: String = Bewegungsart.sonstigerZugang.rawValue
    /// Zugang über 0, Abgang unter 0.
    var menge: Int = 0
    var datum: Date = Date.now
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var pflanze: Pflanze?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var bewegungsart: Bewegungsart { Bewegungsart(rawValue: art) ?? (menge < 0 ? .sonstigerAbgang : .sonstigerZugang) }
    var mengeText: String { menge > 0 ? "+\(menge)" : "−\(abs(menge))" }
}

/// Foto einer Pflanze oder einer Ernte (MG7): verkleinert und ohne Aufnahmeort, nur in der App.
@Model
final class Pflanzenfoto {
    var kennung: UUID = UUID()
    var aufgenommenAm: Date = Date.now
    @Attribute(.externalStorage) var bild: Data = Data()
    var pflanze: Pflanze?
    var ernte: Ernte?

    init(kennung: UUID = UUID(), aufgenommenAm: Date = .now, bild: Data) {
        self.kennung = kennung
        self.aufgenommenAm = aufgenommenAm
        self.bild = bild
    }
}

enum Dringlichkeit: Int, CaseIterable, Identifiable, Codable, Sendable {
    case hoch = 0, normal, irgendwann

    var id: Int { rawValue }

    var bezeichnung: String {
        switch self {
        case .hoch: "Bald"
        case .normal: "Normal"
        case .irgendwann: "Irgendwann"
        }
    }
}

/// Ein Wunsch zählt nie zum Bestand. Erst „In den Garten übernehmen“ legt eine Pflanze an.
@Model
final class Pflanzenwunsch {
    var kennung: UUID = UUID()
    var name: String = ""
    var sorte: String = ""
    var anzahl: Int = 1
    var dringlichkeit: Int = Dringlichkeit.normal.rawValue
    /// Kennung des Steckbriefs; leer = keiner.
    var steckbrief: String = ""
    /// Kennung des Wunschbeetes; gibt es das Beet nicht mehr, gilt „ohne Beet“.
    var beet: UUID?
    var notiz: String = ""
    var angelegtAm: Date = Date.now

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var stufe: Dringlichkeit { Dringlichkeit(rawValue: dringlichkeit) ?? .normal }

    var beschreibung: String {
        [sorte.isEmpty ? nil : sorte, anzahl > 1 ? "\(anzahl) Stück" : nil, notiz.isEmpty ? nil : notiz].compactMap(\.self).joined(separator: " · ")
    }
}
