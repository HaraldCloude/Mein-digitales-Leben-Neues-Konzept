// LifeConnect – Freigaben (Berechtigungen) einheitlich beschrieben (PACKAGES.md 4.1).

import Foundation

/// Stand einer System-Freigabe, z. B. Standort oder Kalender.
public enum Freigabe: Sendable, Equatable {
    /// Noch nie gefragt.
    case nichtGefragt
    case erteilt
    /// Abgelehnt oder eingeschränkt (z. B. Bildschirmzeit). Nur in den Systemeinstellungen änderbar.
    case abgelehnt

    public var text: String {
        switch self {
        case .nichtGefragt: "noch nicht gefragt"
        case .erteilt: "erteilt"
        case .abgelehnt: "nicht erteilt"
        }
    }
}

/// Freigaben, die eine App nutzen kann.
public enum FreigabeArt: String, Sendable, CaseIterable, Identifiable {
    case standort, kalender, kamera

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .standort: "Standort"
        case .kalender: "Kalender"
        case .kamera: "Kamera"
        }
    }

    public var symbol: String {
        switch self {
        case .standort: "location.fill"
        case .kalender: "calendar"
        case .kamera: "camera.fill"
        }
    }

    /// Adresse der passenden Seite in den Systemeinstellungen des Mac.
    public var macEinstellungen: URL? {
        switch self {
        case .standort: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
        case .kalender: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")
        case .kamera: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")
        }
    }
}
