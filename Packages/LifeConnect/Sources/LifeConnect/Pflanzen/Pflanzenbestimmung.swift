// LifeConnect – Pflanzen per Foto bestimmen mit Pl@ntNet, Mein Garten, Etappe MG6 (D118).
// Gesendet werden nur die übergebenen Fotos und der eigene Zugangsschlüssel, nie automatisch. Anleitung des Dienstes:
// https://my.plantnet.org/doc/api/identify

import Foundation

/// Eine mögliche Art mit Wahrscheinlichkeit.
public struct Bestimmungsvorschlag: Sendable, Hashable, Identifiable {
    public var botanisch: String
    /// Deutsche Namen; kann leer sein.
    public var namen: [String]
    public var familie: String
    /// 0 bis 1, vom Dienst geschätzt.
    public var wahrscheinlichkeit: Double

    public var id: String { botanisch }

    public init(botanisch: String, namen: [String], familie: String, wahrscheinlichkeit: Double) {
        self.botanisch = botanisch
        self.namen = namen
        self.familie = familie
        self.wahrscheinlichkeit = wahrscheinlichkeit
    }
}

public struct Bestimmung: Sendable, Equatable {
    /// Der wahrscheinlichste zuerst.
    public var vorschlaege: [Bestimmungsvorschlag]
    /// So viele Bestimmungen sind heute noch frei.
    public var nochFrei: Int?

    public init(vorschlaege: [Bestimmungsvorschlag], nochFrei: Int?) {
        self.vorschlaege = vorschlaege
        self.nochFrei = nochFrei
    }
}

/// Enthält nie die Adresse der Anfrage, denn darin steht der Schlüssel.
public enum Bestimmungsfehler: Error, Sendable, Equatable {
    case keineVerbindung
    case schluesselAbgelehnt
    case tageslimitErreicht
    /// Auf den Fotos war keine Pflanze zu erkennen.
    case keinePflanze
    case dienstGestoert
}

public protocol Pflanzenbestimmung: Sendable {
    /// - Parameter fotos: 1 bis 5 JPEG-Bilder derselben Pflanze, ohne Zusatzangaben.
    func bestimmen(_ fotos: [Data], schluessel: String) async throws(Bestimmungsfehler) -> Bestimmung
}

public struct PlantNetBestimmung: Pflanzenbestimmung {
    public static let hoechstensFotos = 5
    public static let kontoSeite = URL(string: "https://my.plantnet.org/signup")!
    public static let schluesselSeite = URL(string: "https://my.plantnet.org/settings/api-key")!
    public static let webseite = URL(string: "https://plantnet.org")!

    private let abruf: Datenabruf

    /// Ohne Zwischenspeicher, damit weder Schlüssel noch Antwort auf dem Gerät liegen bleiben.
    public init() {
        let sitzung = URLSession(configuration: .ephemeral)
        self.init { try await sitzung.data(for: $0) }
    }

    init(abruf: @escaping Datenabruf) { self.abruf = abruf }

    public func bestimmen(_ fotos: [Data], schluessel: String) async throws(Bestimmungsfehler) -> Bestimmung {
        guard let anfrage = Self.anfrage(Array(fotos.prefix(Self.hoechstensFotos)), schluessel: schluessel) else { throw .dienstGestoert }
        let daten: Data
        do { daten = try await Netz.laden(anfrage, mit: abruf) } catch {
            switch error {
            case .keineVerbindung: throw .keineVerbindung
            case .dienstNichtErreichbar(status: 401), .dienstNichtErreichbar(status: 403): throw .schluesselAbgelehnt
            case .dienstNichtErreichbar(status: 404): throw .keinePflanze
            case .dienstNichtErreichbar(status: 429): throw .tageslimitErreicht
            default: throw .dienstGestoert
            }
        }
        guard let ergebnis = try? Self.lesen(daten) else { throw .dienstGestoert }
        guard !ergebnis.vorschlaege.isEmpty else { throw .keinePflanze }
        return ergebnis
    }

    static func anfrage(_ fotos: [Data], schluessel: String) -> URLRequest? {
        guard !fotos.isEmpty, !schluessel.isEmpty else { return nil }
        var teile = URLComponents()
        (teile.scheme, teile.host, teile.path) = ("https", "my-api.plantnet.org", "/v2/identify/all")
        // Der Dienst nimmt den Schlüssel nur in der Adresse an.
        teile.queryItems = [URLQueryItem(name: "lang", value: "de"), URLQueryItem(name: "nb-results", value: "5"),
                            URLQueryItem(name: "api-key", value: schluessel)]
        teile.percentEncodedQuery = teile.percentEncodedQuery?.replacing("+", with: "%2B")
        guard let adresse = teile.url else { return nil }
        let grenze = "MeinGarten-\(UUID().uuidString)"
        var inhalt = Data()
        for (i, foto) in fotos.enumerated() {
            inhalt.append(Data("--\(grenze)\r\nContent-Disposition: form-data; name=\"organs\"\r\n\r\nauto\r\n".utf8))
            inhalt.append(Data("--\(grenze)\r\nContent-Disposition: form-data; name=\"images\"; filename=\"foto\(i + 1).jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
            inhalt.append(foto)
            inhalt.append(Data("\r\n".utf8))
        }
        inhalt.append(Data("--\(grenze)--\r\n".utf8))
        var anfrage = URLRequest(url: adresse)
        anfrage.httpMethod = "POST"
        anfrage.timeoutInterval = 60
        anfrage.setValue("multipart/form-data; boundary=\(grenze)", forHTTPHeaderField: "Content-Type")
        anfrage.setValue("MeinGarten-App/1.0", forHTTPHeaderField: "User-Agent")
        anfrage.httpBody = inhalt
        return anfrage
    }

    static func lesen(_ daten: Data) throws -> Bestimmung {
        struct Antwort: Decodable {
            struct Treffer: Decodable { let score: Double; let species: Art }
            struct Art: Decodable {
                let scientificNameWithoutAuthor: String
                let commonNames: [String]?
                let family: String?

                enum CodingKeys: CodingKey { case scientificNameWithoutAuthor, commonNames, family }

                /// Namen und Familie sind Beiwerk: Fehlen sie oder sind sie anders aufgebaut, zählt trotzdem die Art.
                init(from leser: any Decoder) throws {
                    let w = try leser.container(keyedBy: CodingKeys.self)
                    scientificNameWithoutAuthor = try w.decode(String.self, forKey: .scientificNameWithoutAuthor)
                    commonNames = try? w.decode([String].self, forKey: .commonNames)
                    family = (try? w.decode(Familie.self, forKey: .family))?.scientificNameWithoutAuthor
                }
            }
            struct Familie: Decodable { let scientificNameWithoutAuthor: String? }
            let results: [Treffer]
            let remainingIdentificationRequests: Int?
        }
        let antwort = try JSONDecoder().decode(Antwort.self, from: daten)
        let vorschlaege = antwort.results.map {
            Bestimmungsvorschlag(botanisch: $0.species.scientificNameWithoutAuthor, namen: $0.species.commonNames ?? [],
                                 familie: $0.species.family ?? "", wahrscheinlichkeit: min(1, max(0, $0.score)))
        }
        return Bestimmung(vorschlaege: vorschlaege.sorted { $0.wahrscheinlichkeit > $1.wahrscheinlichkeit },
                          nochFrei: antwort.remainingIdentificationRequests)
    }
}
