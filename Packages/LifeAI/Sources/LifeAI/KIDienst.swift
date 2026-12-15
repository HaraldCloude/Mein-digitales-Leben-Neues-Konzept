// LifeAI – wählbare KI-Dienste mit Modell und Preisen, Frage, Antwort und Fehler (D028, D097).

import Foundation

/// Wählbarer KI-Dienst.
public enum KIDienst: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude, chatGPT

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .claude: "Claude"
        case .chatGPT: "ChatGPT"
        }
    }

    public var anbieter: String {
        switch self {
        case .claude: "Anthropic"
        case .chatGPT: "OpenAI"
        }
    }

    /// Modellkennung der Schnittstelle.
    public var modell: String {
        switch self {
        case .claude: "claude-opus-5-5"
        case .chatGPT: "gpt-6.2-sol"
        }
    }

    public var modellName: String {
        switch self {
        case .claude: "Claude Opus 5.5"
        case .chatGPT: "GPT-6.2 Sol"
        }
    }

    /// Seite, auf der die Person ihren Zugangsschlüssel selbst anlegt.
    public var schluesselSeite: URL {
        switch self {
        case .claude: URL(string: "https://platform.claude.com")!
        case .chatGPT: URL(string: "https://platform.openai.com/api-keys")!
        }
    }

    /// Seite des Anbieters mit den tatsächlich berechneten Kosten.
    public var abrechnungsSeite: URL {
        switch self {
        case .claude: URL(string: "https://platform.claude.com/spending/cost")!
        case .chatGPT: URL(string: "https://platform.openai.com/settings/organization/usage")!
        }
    }

    public var preis: KIPreis {
        switch self {
        case .claude: KIPreis(eingabe: 4, ausgabe: 20)
        case .chatGPT: KIPreis(eingabe: 2, ausgabe: 10)
        }
    }
}

/// Listenpreise in US-Dollar je 1 Million Token, gelesen am 15.12.2026 auf den Preisseiten beider Anbieter.
public struct KIPreis: Equatable, Sendable {
    public static let stand = "15.12.2026"
    /// Vorsichtige Umrechnung: 1 US-Dollar zählt als 1,20 Euro (Wechselkurs und Mehrwertsteuer).
    public static let euroJeDollar = 1.2

    public var eingabe: Double
    public var ausgabe: Double

    /// Kosten in millionstel Euro, aufgerundet. (Token × Dollar je Million Token = millionstel Dollar.)
    public func mikroEuro(eingabeToken: Int, ausgabeToken: Int) -> Int {
        let mikroDollar = Double(max(0, eingabeToken)) * eingabe + Double(max(0, ausgabeToken)) * ausgabe
        return Int((mikroDollar * Self.euroJeDollar).rounded(.up))
    }
}

/// Genau das, was an den Dienst geht. Die App zeigt beide Texte vor dem Senden an (D028).
public struct KIFrage: Equatable, Sendable {
    /// Obergrenze der Antwort samt Nachdenken des Modells.
    public static let hoechstAusgabe = 4000

    /// Regeln für die Antwort.
    public var anweisung: String
    /// Daten und Frage.
    public var inhalt: String

    public init(anweisung: String, inhalt: String) {
        self.anweisung = anweisung
        self.inhalt = inhalt
    }

    /// Das wird eine Frage höchstens kosten; bewusst hoch geschätzt (ein Token je zwei Zeichen, volle Antwortlänge).
    public func hoechstkosten(_ dienst: KIDienst) -> Int {
        dienst.preis.mikroEuro(eingabeToken: (anweisung.utf8.count + inhalt.utf8.count) / 2 + 200,
                               ausgabeToken: Self.hoechstAusgabe)
    }
}

public struct KIAntwort: Equatable, Sendable {
    public var text: String
    public var eingabeToken: Int
    public var ausgabeToken: Int
    /// Die Antwort wurde an der Höchstlänge abgeschnitten.
    public var abgeschnitten: Bool

    public init(text: String, eingabeToken: Int, ausgabeToken: Int, abgeschnitten: Bool = false) {
        self.text = text
        self.eingabeToken = eingabeToken
        self.ausgabeToken = ausgabeToken
        self.abgeschnitten = abgeschnitten
    }
}

public enum KIFehler: Error, Equatable, Sendable {
    case keinSchluessel
    case limitErreicht
    /// Die Anfrage kam nicht beim Dienst an.
    case keineVerbindung
    /// Verbindung nach dem Senden abgebrochen oder Antwort unlesbar: Kosten sind möglich.
    case ausgangUnklar
    case schluesselUngueltig
    /// Beim Dienst ist kein Guthaben da oder das Konto darf das Modell nicht nutzen.
    case kontoGesperrt
    case zuVieleAnfragen
    case dienstFehler(status: Int)
    /// Der Dienst hat geantwortet, aber ohne brauchbaren Text. Die Token werden trotzdem berechnet.
    case abgelehnt(eingabeToken: Int, ausgabeToken: Int)
    case ohneText(eingabeToken: Int, ausgabeToken: Int)

    /// Hinweis für die Person; enthält nie Rohtexte des Dienstes (sie können Teile des Schlüssels enthalten).
    public func text(_ dienst: KIDienst) -> String {
        switch self {
        case .keinSchluessel: "Für \(dienst.name) ist noch kein Zugangsschlüssel hinterlegt."
        case .limitErreicht: "Das Monatslimit reicht für diese Frage nicht mehr. Im nächsten Monat geht es weiter."
        case .keineVerbindung: "Keine Verbindung zu \(dienst.anbieter). Es wurde nichts berechnet."
        case .ausgangUnklar: "Die Verbindung zu \(dienst.anbieter) ist abgebrochen. Vorsichtshalber sind die Höchstkosten dieser Frage im Verbrauch gezählt."
        case .schluesselUngueltig: "\(dienst.anbieter) nimmt den Zugangsschlüssel nicht an. Prüfe ihn in den Einstellungen."
        case .kontoGesperrt: "Dein Konto bei \(dienst.anbieter) hat kein Guthaben oder darf dieses Modell nicht nutzen."
        case .zuVieleAnfragen: "\(dienst.anbieter) nimmt gerade keine weiteren Fragen an. Prüfe dein Guthaben dort oder versuche es später."
        case .dienstFehler(400): "\(dienst.anbieter) hat die Anfrage nicht angenommen (400). Prüfe dort auch dein Guthaben."
        case .dienstFehler(let status): "\(dienst.anbieter) meldet einen Fehler (\(status)). Versuche es später noch einmal."
        case .abgelehnt: "\(dienst.name) hat diese Frage abgelehnt. Formuliere sie anders."
        case .ohneText: "\(dienst.name) hat keine vollständige Antwort geliefert. Stelle die Frage kürzer."
        }
    }
}

/// Schickt eine bestätigte Frage an einen KI-Dienst.
public protocol KIAnbieter: Sendable {
    func frage(_ frage: KIFrage, dienst: KIDienst, schluessel: String) async throws(KIFehler) -> KIAntwort
}
