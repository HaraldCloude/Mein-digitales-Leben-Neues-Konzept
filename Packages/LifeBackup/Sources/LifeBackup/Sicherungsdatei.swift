// LifeBackup – verschlüsselte Sicherungsdatei (DATA_MODEL.md 7, SECURITY.md), Phase P11.
//
// Aufbau: außen ein lesbarer Kopf (JSON) mit Format, App, Datum und Verfahren, innen die Daten der App
// (JSON), verschlüsselt mit AES-GCM. Der Schlüssel entsteht aus dem Passwort (PBKDF2-SHA256, zufälliges Salz).
// Das Passwort wird nirgends gespeichert. Der Kopf ist mit verschlüsselt geprüft: Änderungen fallen auf.
// Nur Apple-Bordmittel (CryptoKit, CommonCrypto).

import CommonCrypto
import CryptoKit
import Foundation

public enum SicherungsFehler: Error, Equatable, Sendable {
    /// Die Datei ist keine Sicherung von „Mein digitales Leben“.
    case keineSicherung
    /// Die Sicherung gehört zu einer anderen App.
    case andereApp(String)
    /// Die Sicherung stammt aus einer neueren Version der App.
    case zuNeu
    /// Passwort falsch oder Datei beschädigt.
    case falschesPasswortOderBeschaedigt
    case passwortZuKurz
    case verschluesselnFehlgeschlagen

    public var text: String {
        switch self {
        case .keineSicherung: "Diese Datei ist keine Sicherung."
        case .andereApp(let name): "Diese Sicherung gehört zu einer anderen App (\(name))."
        case .zuNeu: "Diese Sicherung stammt aus einer neueren Version der App. Bitte aktualisiere die App zuerst."
        case .falschesPasswortOderBeschaedigt: "Das Passwort ist falsch oder die Datei ist beschädigt."
        case .passwortZuKurz: "Das Passwort muss mindestens \(Sicherungsdatei.mindestlaenge) Zeichen haben."
        case .verschluesselnFehlgeschlagen: "Die Sicherung konnte nicht erstellt werden."
        }
    }
}

/// Eine entschlüsselte Sicherung.
public struct GeleseneSicherung: Sendable, Equatable {
    public let appNummer: String
    public let appName: String
    public let datenVersion: Int
    public let erstelltAm: Date
    /// Die Daten der App, wie sie die App übergeben hat (JSON).
    public let inhalt: Data
}

public enum Sicherungsdatei {
    public static let format = "MeinDigitalesLeben-Sicherung"
    public static let formatVersion = 1
    public static let mindestlaenge = 8
    /// Rechenschritte für den Schlüssel; hoch, damit Raten teuer ist.
    public static let standardRunden: UInt32 = 600_000

    struct Kopf: Codable, Equatable {
        var format: String
        var formatVersion: Int
        var appNummer: String
        var appName: String
        var datenVersion: Int
        var erstelltAm: Date
        var runden: UInt32
        var salz: Data
    }

    struct Datei: Codable {
        var kopf: Kopf
        /// AES-GCM: Nonce, verschlüsselter Inhalt und Prüfsumme.
        var inhalt: Data
    }

    public static func passwortReicht(_ passwort: String) -> Bool {
        passwort.count >= mindestlaenge
    }

    /// Verschlüsselt die Daten einer App.
    public static func erstellen(inhalt: Data, appNummer: String, appName: String, datenVersion: Int, passwort: String,
                                 jetzt: Date = Date(), runden: UInt32 = standardRunden) throws(SicherungsFehler) -> Data {
        guard passwortReicht(passwort) else { throw .passwortZuKurz }
        var salz = Data(count: 16)
        let ok = salz.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        guard ok == errSecSuccess else { throw .verschluesselnFehlgeschlagen }
        let kopf = Kopf(format: format, formatVersion: formatVersion, appNummer: appNummer, appName: appName,
                        datenVersion: datenVersion, erstelltAm: jetzt, runden: runden, salz: salz)
        do {
            let schluessel = try ableiten(passwort, salz: salz, runden: runden)
            let versiegelt = try AES.GCM.seal(inhalt, using: schluessel, authenticating: try kodierer.encode(kopf))
            guard let kombiniert = versiegelt.combined else { throw SicherungsFehler.verschluesselnFehlgeschlagen }
            return try kodierer.encode(Datei(kopf: kopf, inhalt: kombiniert))
        } catch {
            throw .verschluesselnFehlgeschlagen
        }
    }

    /// Prüft und entschlüsselt eine Sicherung für die angegebene App.
    public static func lesen(_ daten: Data, passwort: String, appNummer: String, hoechsteDatenVersion: Int)
        throws(SicherungsFehler) -> GeleseneSicherung {
        guard let datei = try? leser.decode(Datei.self, from: daten),
              datei.kopf.format == format
        else { throw .keineSicherung }
        let kopf = datei.kopf
        guard kopf.formatVersion <= formatVersion, kopf.datenVersion <= hoechsteDatenVersion else { throw .zuNeu }
        guard kopf.appNummer == appNummer else { throw .andereApp(kopf.appName) }
        do {
            let schluessel = try ableiten(passwort, salz: kopf.salz, runden: kopf.runden)
            let box = try AES.GCM.SealedBox(combined: datei.inhalt)
            let inhalt = try AES.GCM.open(box, using: schluessel, authenticating: try kodierer.encode(kopf))
            return GeleseneSicherung(appNummer: kopf.appNummer, appName: kopf.appName, datenVersion: kopf.datenVersion,
                                     erstelltAm: kopf.erstelltAm, inhalt: inhalt)
        } catch {
            throw .falschesPasswortOderBeschaedigt
        }
    }

    /// Vorschlag für den Dateinamen, z. B. „Mein Wetter Sicherung 2026-12-13“.
    public static func dateiname(appName: String, jetzt: Date = Date()) -> String {
        "\(appName) Sicherung \(jetzt.formatted(.iso8601.year().month().day()))"
    }

    // MARK: - Intern

    private static var kodierer: JSONEncoder {
        let k = JSONEncoder()
        k.dateEncodingStrategy = .iso8601
        k.outputFormatting = [.sortedKeys]
        return k
    }

    private static var leser: JSONDecoder {
        let l = JSONDecoder()
        l.dateDecodingStrategy = .iso8601
        return l
    }

    private enum AbleitenFehler: Error { case fehlgeschlagen }

    /// PBKDF2-SHA256 → 256-Bit-Schlüssel.
    private static func ableiten(_ passwort: String, salz: Data, runden: UInt32) throws -> SymmetricKey {
        let passwortDaten = Array(passwort.utf8)
        var schluessel = [UInt8](repeating: 0, count: 32)
        let status = salz.withUnsafeBytes { salzZeiger in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),
                                 passwortDaten.map { CChar(bitPattern: $0) }, passwortDaten.count,
                                 salzZeiger.bindMemory(to: UInt8.self).baseAddress, salz.count,
                                 CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), runden,
                                 &schluessel, schluessel.count)
        }
        guard status == kCCSuccess else { throw AbleitenFehler.fehlgeschlagen }
        return SymmetricKey(data: schluessel)
    }
}
