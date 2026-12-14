// LifeBackup – Datei für „Sichern unter …“ und „Öffnen …“ (SwiftUI fileExporter/fileImporter), Phase P11.
// Dazu das Datum der letzten Sicherung (für Anzeige und Erinnerung).

import Foundation
import SwiftUI
import UniformTypeIdentifiers

public struct SicherungsDokument: FileDocument {
    public static let readableContentTypes: [UTType] = [.data]

    public var daten: Data

    public init(daten: Data) { self.daten = daten }

    public init(configuration: ReadConfiguration) throws {
        guard let daten = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.daten = daten
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: daten)
    }
}

/// Merkt sich das Datum der letzten Sicherung (in den Einstellungen der App auf dem Gerät).
public struct SicherungsStand: @unchecked Sendable {
    private let speicher: UserDefaults

    public init(speicher: UserDefaults = .standard) { self.speicher = speicher }

    public var letzteSicherung: Date? {
        get { speicher.object(forKey: "LifeBackup.letzteSicherung") as? Date }
        nonmutating set { speicher.set(newValue, forKey: "LifeBackup.letzteSicherung") }
    }
}
