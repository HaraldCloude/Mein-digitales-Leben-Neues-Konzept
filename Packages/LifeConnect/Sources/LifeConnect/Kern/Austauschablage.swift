// LifeConnect – Austauschablage: Meldungen der Apps an Mein Leben (DATA_MODEL.md 4.3, ARCHITECTURE.md 3.1), Phase P11.
//
// Jede App schreibt eine eigene JSON-Datei mit Versionsnummer; Mein Leben liest alle.
// Die Ablage liegt im Ordner der App-Gruppe und braucht das bezahlte Apple-Entwicklerkonto (O16).
// Ohne Konto ist sie „nicht verfügbar“: Die Kacheln zeigen dann einen Hinweis (D032).

import Foundation

// MARK: - Formate

public struct Tagesaufgabe: Sendable, Codable, Hashable, Identifiable {
    public var id: String
    public var titel: String
    public var faelligAm: Date
    /// Wird nur von der meldenden App gesetzt (D018).
    public var erledigt: Bool
    public var sprungziel: Sprungziel?

    public init(id: String, titel: String, faelligAm: Date, erledigt: Bool = false, sprungziel: Sprungziel? = nil) {
        self.id = id
        self.titel = titel
        self.faelligAm = faelligAm
        self.erledigt = erledigt
        self.sprungziel = sprungziel
    }
}

public struct Mitteilung: Sendable, Codable, Hashable, Identifiable {
    public var id: String
    public var titel: String
    public var text: String
    public var erstelltAm: Date
    public var gueltigBis: Date?
    public var sprungziel: Sprungziel?

    public init(id: String, titel: String, text: String, erstelltAm: Date, gueltigBis: Date? = nil, sprungziel: Sprungziel? = nil) {
        self.id = id
        self.titel = titel
        self.text = text
        self.erstelltAm = erstelltAm
        self.gueltigBis = gueltigBis
        self.sprungziel = sprungziel
    }
}

public struct WetterKurzinfo: Sendable, Codable, Hashable {
    /// Nur der Name, keine Koordinaten.
    public var ort: String
    public var temperatur: Double?
    public var symbol: Wettersymbol
    public var hoechstwert: Double?
    public var tiefstwert: Double?
    /// Überschrift der schwersten aktiven Warnung.
    public var warnung: String?
    public var stand: Date

    public init(ort: String, temperatur: Double?, symbol: Wettersymbol, hoechstwert: Double?, tiefstwert: Double?,
                warnung: String?, stand: Date) {
        self.ort = ort
        self.temperatur = temperatur
        self.symbol = symbol
        self.hoechstwert = hoechstwert
        self.tiefstwert = tiefstwert
        self.warnung = warnung
        self.stand = stand
    }
}

/// Gießempfehlung eines Garten-Ortes für Mein Garten (Mein Wetter 2.0, Etappe W7). Nur der Name, keine Koordinaten.
public struct GartenKurzinfo: Sendable, Codable, Hashable {
    public var ort: String
    /// Liter je m², die heute gegossen werden sollten; 0 = nicht gießen.
    public var giessenLiter: Int
    public var begruendung: String
    /// z. B. „Frost bis −2°“; `nil` = kein Frost erwartet.
    public var frost: String?
    public var stand: Date

    public init(ort: String, giessenLiter: Int, begruendung: String, frost: String?, stand: Date) {
        self.ort = ort
        self.giessenLiter = giessenLiter
        self.begruendung = begruendung
        self.frost = frost
        self.stand = stand
    }
}

/// Gute Zeit für Sport draußen am Wohnort, für Mein Sport (Etappe W7).
public struct Trainingsfenster: Sendable, Codable, Hashable {
    /// z. B. „Radfahren“.
    public var sportart: String
    public var ort: String
    public var beginn: Date
    public var ende: Date

    public init(sportart: String, ort: String, beginn: Date, ende: Date) {
        self.sportart = sportart
        self.ort = ort
        self.beginn = beginn
        self.ende = ende
    }
}

/// Wetter für das zuletzt gewählte Reiseziel, für Meine Reisen (Etappe W7).
public struct ReiseKurzinfo: Sendable, Codable, Hashable {
    public struct Tag: Sendable, Codable, Hashable {
        /// „yyyy-MM-dd“ in der Zeitzone des Ziels.
        public var tag: String
        public var hoechst: Double?
        public var tiefst: Double?
        public var regen: Double?
        /// `false` = Durchschnitt früherer Jahre, keine Vorhersage.
        public var istVorhersage: Bool

        public init(tag: String, hoechst: Double?, tiefst: Double?, regen: Double?, istVorhersage: Bool) {
            self.tag = tag
            self.hoechst = hoechst
            self.tiefst = tiefst
            self.regen = regen
            self.istVorhersage = istVorhersage
        }
    }

    public var ziel: String
    public var von: Date
    public var bis: Date
    public var tage: [Tag]
    public var stand: Date

    public init(ziel: String, von: Date, bis: Date, tage: [Tag], stand: Date) {
        self.ziel = ziel
        self.von = von
        self.bis = bis
        self.tage = tage
        self.stand = stand
    }
}

/// Inhalt der Datei einer App.
public struct Meldungen: Sendable, Codable, Hashable {
    /// Version des Formats. Neuere Felder werden von älteren Apps übersprungen.
    public static let aktuelleVersion = 1

    public var version: Int
    public var appNummer: String
    public var geschriebenAm: Date
    public var aufgaben: [Tagesaufgabe]
    public var mitteilungen: [Mitteilung]
    public var wetter: WetterKurzinfo?
    /// Ab Mein Wetter 2.0 (W7); ältere Dateien haben diese Felder nicht.
    public var garten: [GartenKurzinfo]?
    public var trainingsfenster: [Trainingsfenster]?
    public var reise: ReiseKurzinfo?

    public init(app: AppKennung, geschriebenAm: Date, aufgaben: [Tagesaufgabe] = [], mitteilungen: [Mitteilung] = [],
                wetter: WetterKurzinfo? = nil) {
        self.version = Self.aktuelleVersion
        self.appNummer = app.nummer
        self.geschriebenAm = geschriebenAm
        self.aufgaben = aufgaben
        self.mitteilungen = mitteilungen
        self.wetter = wetter
    }

    /// Entfernt erledigte und abgelaufene Einträge sowie alles, was älter als 7 Tage ist (DATA_MODEL.md 4.3).
    public func aufgeraeumt(jetzt: Date) -> Meldungen {
        let grenze = jetzt.addingTimeInterval(-7 * 86_400)
        var neu = self
        neu.aufgaben = aufgaben.filter { !$0.erledigt && $0.faelligAm >= grenze }
        neu.mitteilungen = mitteilungen.filter { ($0.gueltigBis ?? .distantFuture) > jetzt && $0.erstelltAm >= grenze }
        neu.garten = garten?.filter { $0.stand >= jetzt.addingTimeInterval(-86_400) }
        neu.trainingsfenster = trainingsfenster?.filter { $0.ende > jetzt }
        if let reise, reise.bis < jetzt.addingTimeInterval(-86_400) { neu.reise = nil }
        return neu
    }
}

// MARK: - Ablage

public enum AblageFehler: Error, Equatable, Sendable {
    /// Keine App-Gruppe (ohne bezahltes Konto).
    case nichtVerfuegbar
    case schreibenFehlgeschlagen
}

public protocol Austauschablage: Sendable {
    var istVerfuegbar: Bool { get }
    /// Ersetzt die Datei dieser App.
    func schreiben(_ meldungen: Meldungen) throws(AblageFehler)
    /// Liest die Dateien aller Apps. Unlesbare oder zu neue Dateien werden übersprungen.
    func lesenAlle() -> [Meldungen]
}

/// Ablage in einem Ordner: eine Datei `A10.json` je App.
public struct OrdnerAblage: Austauschablage {
    let ordner: URL?

    public init(ordner: URL?) { self.ordner = ordner }

    /// Ordner der App-Gruppe. Ohne passende Berechtigung (kein bezahltes Konto) nicht verfügbar.
    public static func appGruppe(_ kennung: String = "group.io.github.haraldcloude.meindigitalesleben") -> OrdnerAblage {
        OrdnerAblage(ordner: FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: kennung)?
            .appending(path: "Austauschablage", directoryHint: .isDirectory))
    }

    public var istVerfuegbar: Bool { ordner != nil }

    public func schreiben(_ meldungen: Meldungen) throws(AblageFehler) {
        guard let ordner else { throw .nichtVerfuegbar }
        do {
            try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            let kodierer = JSONEncoder()
            kodierer.dateEncodingStrategy = .iso8601
            kodierer.outputFormatting = [.prettyPrinted, .sortedKeys]
            try kodierer.encode(meldungen).write(to: ordner.appending(path: "\(meldungen.appNummer).json"), options: .atomic)
        } catch {
            throw .schreibenFehlgeschlagen
        }
    }

    public func lesenAlle() -> [Meldungen] {
        guard let ordner,
              let dateien = try? FileManager.default.contentsOfDirectory(at: ordner, includingPropertiesForKeys: nil)
        else { return [] }
        let leser = JSONDecoder()
        leser.dateDecodingStrategy = .iso8601
        return dateien
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { datei in
                guard let daten = try? Data(contentsOf: datei),
                      let meldungen = try? leser.decode(Meldungen.self, from: daten),
                      meldungen.version <= Meldungen.aktuelleVersion
                else { return nil }
                return meldungen
            }
    }
}
