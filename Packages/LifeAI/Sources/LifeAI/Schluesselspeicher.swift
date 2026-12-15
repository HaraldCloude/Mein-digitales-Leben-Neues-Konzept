// LifeAI – Zugangsschlüssel im Apple-Schlüsselbund, nur auf diesem Gerät (D028, SECURITY.md).
// Die Schlüssel stehen nie in Einstellungen, Sicherungen, Protokollen oder Fehlermeldungen.

import Foundation
import Security

public protocol Schluesselspeicher: Sendable {
    func lesen(_ dienst: KIDienst) -> String?
    /// `nil` entfernt den Schlüssel. Meldet, ob es geklappt hat.
    @discardableResult func setzen(_ schluessel: String?, fuer dienst: KIDienst) -> Bool
}

public struct AppleSchluesselbund: Schluesselspeicher {
    private let bereich: String

    /// - Parameter app: Kennung der App; jede App hat eigene Schlüssel.
    public init(app: String) { bereich = "\(app).ki-zugang" }

    private func suche(_ dienst: KIDienst) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: bereich, kSecAttrAccount: dienst.rawValue,
         kSecAttrSynchronizable: false]
    }

    public func lesen(_ dienst: KIDienst) -> String? {
        var suche = suche(dienst)
        suche[kSecReturnData] = true
        suche[kSecMatchLimit] = kSecMatchLimitOne
        var ergebnis: CFTypeRef?
        guard SecItemCopyMatching(suche as CFDictionary, &ergebnis) == errSecSuccess, let daten = ergebnis as? Data else { return nil }
        return String(data: daten, encoding: .utf8)
    }

    public func setzen(_ schluessel: String?, fuer dienst: KIDienst) -> Bool {
        let suche = suche(dienst)
        guard let schluessel else {
            let status = SecItemDelete(suche as CFDictionary)
            return status == errSecSuccess || status == errSecItemNotFound
        }
        let werte: [CFString: Any] = [kSecValueData: Data(schluessel.utf8),
                                      kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(suche as CFDictionary, werte as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        return SecItemAdd(suche.merging(werte) { $1 } as CFDictionary, nil) == errSecSuccess
    }
}

/// Nur im Arbeitsspeicher (Tests und Vorschauen).
public final class TestSchluessel: Schluesselspeicher, @unchecked Sendable {
    private let sperre = NSLock()
    private var werte: [KIDienst: String]

    public init(_ werte: [KIDienst: String] = [:]) { self.werte = werte }

    public func lesen(_ dienst: KIDienst) -> String? { sperre.withLock { werte[dienst] } }
    public func setzen(_ schluessel: String?, fuer dienst: KIDienst) -> Bool {
        sperre.withLock { werte[dienst] = schluessel }
        return true
    }
}
