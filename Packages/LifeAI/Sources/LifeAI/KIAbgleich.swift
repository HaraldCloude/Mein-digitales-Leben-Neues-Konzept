// LifeAI – gleicht die Verbrauchszähler aller eigenen Geräte über die private iCloud ab (D098).
// Jedes Gerät schreibt nur seinen eigenen Eintrag und liest alle. So kann kein Gerät die Zahlen eines anderen überschreiben.

import Foundation

@MainActor
public protocol KIAbgleich: AnyObject {
    /// Einträge aller Geräte, auch des eigenen (Schlüssel: Gerätekennung).
    var eintraege: [String: Data] { get }
    func schreiben(_ daten: Data, geraet: String)
    /// Stößt den Abgleich an; `false`, wenn die App keinen Zugang zur iCloud-Ablage hat.
    @discardableResult func anstossen() -> Bool
    /// Meldet Änderungen, die von anderen Geräten kommen.
    func beobachten(_ beiAenderung: @escaping @MainActor () -> Void)
}

/// Schlüsselwert-Ablage der privaten iCloud. Ohne iCloud-Anmeldung bleiben die Werte auf dem Gerät.
@MainActor
public final class ICloudAbgleich: KIAbgleich {
    static let vorsilbe = "kiVerbrauch."
    private let ablage = NSUbiquitousKeyValueStore.default

    public init() {}

    public var eintraege: [String: Data] {
        var ergebnis: [String: Data] = [:]
        for (schluessel, wert) in ablage.dictionaryRepresentation where schluessel.hasPrefix(Self.vorsilbe) {
            ergebnis[String(schluessel.dropFirst(Self.vorsilbe.count))] = wert as? Data
        }
        return ergebnis
    }

    public func schreiben(_ daten: Data, geraet: String) { ablage.set(daten, forKey: Self.vorsilbe + geraet) }

    public func anstossen() -> Bool { ablage.synchronize() }

    /// Der Beobachter bleibt bis zum Ende der App angemeldet (ein Zähler je App).
    public func beobachten(_ beiAenderung: @escaping @MainActor () -> Void) {
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                                               object: ablage, queue: .main) { _ in
            MainActor.assumeIsolated { beiAenderung() }
        }
    }
}

/// Ablage im Arbeitsspeicher für Tests und Vorschauen; mehrere Zähler können sie teilen wie mehrere Geräte.
@MainActor
public final class TestAbgleich: KIAbgleich {
    public private(set) var eintraege: [String: Data] = [:]
    private let erreichbar: Bool
    private var beobachter: [@MainActor () -> Void] = []

    public init(erreichbar: Bool = true) { self.erreichbar = erreichbar }

    public func schreiben(_ daten: Data, geraet: String) {
        guard erreichbar, eintraege[geraet] != daten else { return }
        eintraege[geraet] = daten
        for melden in beobachter { melden() }
    }

    public func anstossen() -> Bool { erreichbar }
    public func beobachten(_ beiAenderung: @escaping @MainActor () -> Void) { beobachter.append(beiAenderung) }
}
