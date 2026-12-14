// Mein Wetter – Kurzbefehle und Siri (Mein Wetter 2.0, Etappe W7, Konzept Bereich 12).
// Fragen ohne die App zu öffnen: Wetter jetzt, Wetter morgen (Wohnort), Gießen (Garten-Orte).
// Nutzt dieselben Dienste und denselben Zwischenspeicher wie die App; nichts Neues geht hinaus.

import AppIntents
import LifeConnect
import SwiftData

/// Zugang der Kurzbefehle zu Speicher und Diensten; wird beim Start der App gesetzt.
@MainActor
enum KurzbefehlZugang {
    static var speicher: ModelContainer?
    static var dienste: AppDienste?

    struct Fehler: Error, CustomLocalizedStringResourceConvertible {
        let text: String
        var localizedStringResource: LocalizedStringResource { "\(text)" }
    }

    static func bereit() throws -> (ModelContext, AppDienste) {
        guard let speicher, let dienste else { throw Fehler(text: "Mein Wetter ist noch nicht bereit. Öffne die App einmal.") }
        return (speicher.mainContext, dienste)
    }

    static func wohnortWetter() async throws -> (ort: String, vorhersage: Wettervorhersage) {
        let (kontext, dienste) = try bereit()
        guard let ort = OrteDienst(kontext: kontext).orte().first(where: \.istWohnort) else {
            throw Fehler(text: "Du hast noch keinen Wohnort. Füge in Mein Wetter einen Ort hinzu.")
        }
        return (ort.name, try await vorhersage(ort, kontext: kontext, dienste: dienste))
    }

    static func vorhersage(_ ort: Ort, kontext: ModelContext, dienste: AppDienste) async throws -> Wettervorhersage {
        let dienst = WetterDienst(anbieter: dienste.wetter, warnAnbieter: dienste.warnungen, kontext: kontext)
        do {
            return try await dienst.wetter(Ortsabfrage(ort), erzwingen: false).vorhersage
        } catch {
            throw Fehler(text: "Das Wetter für \(ort.name) ist gerade nicht abrufbar: \(WetterViewModel.hinweisText(error))")
        }
    }
}

struct WetterJetztAbfrage: AppIntent {
    static let title: LocalizedStringResource = "Wetter jetzt"
    static let description = IntentDescription("Sagt das Wetter am Wohnort: jetzt und heute.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let (ort, vorhersage) = try await KurzbefehlZugang.wohnortWetter()
        let text = Kurzantworten.jetzt(ort: ort, vorhersage: vorhersage, jetzt: Date(), kalender: .current)
        return .result(dialog: "\(text)")
    }
}

struct WetterMorgenAbfrage: AppIntent {
    static let title: LocalizedStringResource = "Wetter morgen"
    static let description = IntentDescription("Sagt, wie das Wetter morgen am Wohnort wird.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let (ort, vorhersage) = try await KurzbefehlZugang.wohnortWetter()
        let text = Kurzantworten.morgen(ort: ort, vorhersage: vorhersage, jetzt: Date(), kalender: .current)
        return .result(dialog: "\(text)")
    }
}

struct GiessenAbfrage: AppIntent {
    static let title: LocalizedStringResource = "Muss ich heute gießen?"
    static let description = IntentDescription("Gießempfehlung für alle Orte mit der Rolle Garten.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let (kontext, dienste) = try KurzbefehlZugang.bereit()
        let kalender = Calendar.current
        let jetzt = Date()
        var gaerten: [(ort: String, empfehlung: Gartenrechnung.Giessempfehlung?)] = []
        for ort in OrteDienst(kontext: kontext).orte() where ort.ortRolle == .garten {
            let zukunft = (try? await KurzbefehlZugang.vorhersage(ort, kontext: kontext, dienste: dienste))?.stunden
            let vergangen = try? await dienste.garten.letzteTage(ort.koordinate, kalender: kalender)
            let empfehlung = zukunft.flatMap { z in vergangen.flatMap { v in
                Gartenrechnung.giessempfehlung(stunden: v + z, heute: jetzt, breite: ort.koordinate.breitengrad, kalender: kalender)
            } }
            gaerten.append((ort.name, empfehlung))
        }
        return .result(dialog: "\(Kurzantworten.giessen(gaerten))")
    }
}

/// Fertige Kurzbefehle mit Sätzen für Siri; erscheinen ohne Einrichten in der App „Kurzbefehle“.
struct MeinWetterKurzbefehle: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: WetterJetztAbfrage(),
                    phrases: ["Wie ist das Wetter in \(.applicationName)", "Wetter jetzt in \(.applicationName)"],
                    shortTitle: "Wetter jetzt", systemImageName: "cloud.sun")
        AppShortcut(intent: WetterMorgenAbfrage(),
                    phrases: ["Wie wird das Wetter morgen in \(.applicationName)", "Wetter morgen in \(.applicationName)"],
                    shortTitle: "Wetter morgen", systemImageName: "calendar")
        AppShortcut(intent: GiessenAbfrage(),
                    phrases: ["Muss ich heute gießen in \(.applicationName)", "Gießen mit \(.applicationName)"],
                    shortTitle: "Gießen", systemImageName: "drop")
    }
}
