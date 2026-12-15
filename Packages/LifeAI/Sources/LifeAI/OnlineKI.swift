// LifeAI – Abruf bei Anthropic (Messages API) und OpenAI (Responses API).
// Für Swift gibt es von beiden keine amtliche Bibliothek, deshalb direkte HTTPS-Anfragen.

import Foundation

public typealias KIAbruf = @Sendable (URLRequest) async throws -> (Data, URLResponse)

public struct OnlineKI: KIAnbieter {
    private let abruf: KIAbruf

    public init(abruf: @escaping KIAbruf = OnlineKI.netz) { self.abruf = abruf }

    /// Ohne Zwischenspeicher und Cookies auf dem Gerät.
    public static let netz: KIAbruf = { anfrage in
        let sitzung = URLSession(configuration: .ephemeral)
        defer { sitzung.finishTasksAndInvalidate() }
        return try await sitzung.data(for: anfrage)
    }

    public func frage(_ frage: KIFrage, dienst: KIDienst, schluessel: String) async throws(KIFehler) -> KIAntwort {
        let anfrage = Self.anfrage(frage, dienst: dienst, schluessel: schluessel)
        let daten: Data
        let antwort: URLResponse
        do {
            (daten, antwort) = try await abruf(anfrage)
        } catch {
            throw Self.einordnen(error)
        }
        guard let status = (antwort as? HTTPURLResponse)?.statusCode else { throw .ausgangUnklar }
        switch status {
        case 200..<300: break
        case 401: throw .schluesselUngueltig
        case 402, 403: throw .kontoGesperrt
        case 429: throw .zuVieleAnfragen
        default: throw .dienstFehler(status: status)
        }
        return switch dienst {
        case .claude: try Self.leseClaude(daten)
        case .chatGPT: try Self.leseOpenAI(daten)
        }
    }

    // MARK: - Anfrage

    static func anfrage(_ frage: KIFrage, dienst: KIDienst, schluessel: String) -> URLRequest {
        let koerper: [String: Any]
        var anfrage: URLRequest
        switch dienst {
        case .claude:
            anfrage = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
            anfrage.setValue(schluessel, forHTTPHeaderField: "x-api-key")
            anfrage.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
            koerper = ["model": dienst.modell, "max_tokens": KIFrage.hoechstAusgabe, "system": frage.anweisung,
                       "thinking": ["type": "adaptive"], "output_config": ["effort": "low"],
                       "messages": [["role": "user", "content": frage.inhalt]]]
        case .chatGPT:
            anfrage = URLRequest(url: URL(string: "https://api.openai.com/v1/responses")!)
            anfrage.setValue("Bearer \(schluessel)", forHTTPHeaderField: "Authorization")
            // store: false – OpenAI legt die Antwort nicht zum späteren Abruf ab.
            koerper = ["model": dienst.modell, "max_output_tokens": KIFrage.hoechstAusgabe, "instructions": frage.anweisung,
                       "reasoning": ["effort": "low"], "store": false, "input": frage.inhalt]
        }
        anfrage.httpMethod = "POST"
        anfrage.timeoutInterval = 120
        anfrage.setValue("application/json", forHTTPHeaderField: "Content-Type")
        anfrage.httpBody = try? JSONSerialization.data(withJSONObject: koerper, options: [.sortedKeys])
        return anfrage
    }

    /// Nur wenn sicher nichts angekommen ist, gilt die Frage als kostenlos.
    static func einordnen(_ fehler: any Error) -> KIFehler {
        switch (fehler as? URLError)?.code {
        case .notConnectedToInternet, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
             .secureConnectionFailed, .internationalRoamingOff, .dataNotAllowed: .keineVerbindung
        default: .ausgangUnklar
        }
    }

    // MARK: - Antwort

    private struct Verbrauch: Decodable {
        var input_tokens: Int
        var output_tokens: Int
        // Anthropic zählt zwischengespeicherte Eingaben getrennt; hier werden keine erwartet.
        var cache_creation_input_tokens: Int?
        var cache_read_input_tokens: Int?

        var eingabe: Int { input_tokens + (cache_creation_input_tokens ?? 0) + (cache_read_input_tokens ?? 0) }
    }

    private struct Baustein: Decodable {
        var type: String
        var text: String?
    }

    static func leseClaude(_ daten: Data) throws(KIFehler) -> KIAntwort {
        struct Antwort: Decodable {
            var content: [Baustein]
            var stop_reason: String?
            var usage: Verbrauch
        }
        guard let a = try? JSONDecoder().decode(Antwort.self, from: daten) else { throw .ausgangUnklar }
        return try ergebnis(a.content.filter { $0.type == "text" }, verbrauch: a.usage,
                            abgelehnt: a.stop_reason == "refusal", abgeschnitten: a.stop_reason == "max_tokens")
    }

    static func leseOpenAI(_ daten: Data) throws(KIFehler) -> KIAntwort {
        struct Teil: Decodable {
            var type: String
            var content: [Baustein]?
        }
        struct Grund: Decodable { var reason: String? }
        struct Antwort: Decodable {
            var status: String?
            var incomplete_details: Grund?
            var output: [Teil]
            var usage: Verbrauch?
        }
        guard let a = try? JSONDecoder().decode(Antwort.self, from: daten), let verbrauch = a.usage else { throw .ausgangUnklar }
        let bausteine = a.output.filter { $0.type == "message" }.flatMap { $0.content ?? [] }
        return try ergebnis(bausteine.filter { $0.type == "output_text" }, verbrauch: verbrauch,
                            abgelehnt: bausteine.contains { $0.type == "refusal" } || a.incomplete_details?.reason == "content_filter",
                            abgeschnitten: a.status == "incomplete")
    }

    private static func ergebnis(_ texte: [Baustein], verbrauch: Verbrauch, abgelehnt: Bool,
                                 abgeschnitten: Bool) throws(KIFehler) -> KIAntwort {
        let (ein, aus) = (verbrauch.eingabe, verbrauch.output_tokens)
        if abgelehnt { throw .abgelehnt(eingabeToken: ein, ausgabeToken: aus) }
        let text = texte.compactMap(\.text).joined().trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { throw .ohneText(eingabeToken: ein, ausgabeToken: aus) }
        return KIAntwort(text: text, eingabeToken: ein, ausgabeToken: aus, abgeschnitten: abgeschnitten)
    }
}
