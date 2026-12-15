// LifeConnect – gemeinsamer Abruf für Anbieter ohne eigenes Format (Pollen, Luftqualität).

import Foundation

enum Netz {
    /// Lädt eine Antwort und ordnet Fehler wie beim Wetter ein (keine Verbindung, Dienst nicht erreichbar).
    static func laden(_ anfrage: URLRequest, mit abruf: Datenabruf) async throws(WetterFehler) -> Data {
        let daten: Data
        let antwort: URLResponse
        do {
            (daten, antwort) = try await abruf(anfrage)
        } catch let fehler as URLError {
            throw BrightSkyAnbieter.einordnen(fehler)
        } catch {
            throw .dienstNichtErreichbar(status: nil)
        }
        if let http = antwort as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw .dienstNichtErreichbar(status: http.statusCode)
        }
        return daten
    }
}
