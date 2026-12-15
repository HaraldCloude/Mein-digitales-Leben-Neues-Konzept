// Mein Leben – Start der App.
// Empfängt Sprungziele (meinleben://…). Bei Oberflächen-Tests erfundene Termine statt Apple Kalender.

import LifeConnect
import LifeDesign
import LifeSettings
import SwiftUI

@main
struct MeinLebenApp: App {
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    @State private var navigation = Navigation()
    private let kalender: any Kalenderleser = istOberflaechenTest ? BeispielKalender() : AppleKalender()
    private let sperre: AppSperre = istOberflaechenTest
        ? .test(speicher: UserDefaults(suiteName: "Sperrtest-\(ProcessInfo.processInfo.processIdentifier)")!,
                gesperrt: ProcessInfo.processInfo.arguments.contains("-Gesperrt"))
        : AppSperre()
    private let ablage: any Austauschablage = istOberflaechenTest ? beispielAblage() : OrdnerAblage.appGruppe()

    /// Erfundene Aufgaben für Oberflächen-Tests; mit „-OhneAustausch“ ohne Zugang zur App-Gruppe.
    private static func beispielAblage() -> OrdnerAblage {
        guard !ProcessInfo.processInfo.arguments.contains("-OhneAustausch") else { return OrdnerAblage(ordner: nil) }
        let ablage = OrdnerAblage(ordner: FileManager.default.temporaryDirectory
            .appending(path: "Austausch-\(UUID().uuidString)", directoryHint: .isDirectory))
        let ziel = Sprungziel(app: .meinGarten, bereich: "arbeiten")
        try? ablage.schreiben(Meldungen(app: .meinGarten, geschriebenAm: Date(), aufgaben: [
            Tagesaufgabe(id: "1", titel: "Jäten (Kräuterbeet)", faelligAm: Date().addingTimeInterval(-2 * 86_400), sprungziel: ziel),
            Tagesaufgabe(id: "2", titel: "Hochbeet gießen", faelligAm: Date(), sprungziel: ziel),
            Tagesaufgabe(id: "3", titel: "Hecke schneiden", faelligAm: Date().addingTimeInterval(5 * 86_400), sprungziel: ziel),
        ]))
        return ablage
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, kalender: kalender, ablage: ablage, sperre: sperre)
                .lifeSperre(sperre, app: .meinLeben)
                .lifeTestfenster(Self.istOberflaechenTest)
                .onOpenURL { navigation.oeffne($0) }
        }
        .commands { Befehle(navigation: navigation) }
    }
}
