// Mein Leben – Start der App.
// Empfängt Sprungziele (meinleben://…). Bei Oberflächen-Tests erfundene Termine statt Apple Kalender.

import LifeConnect
import LifeDesign
import LifeSettings
import SwiftData
import SwiftUI

@main
struct MeinLebenApp: App {
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    /// Auch als Träger der Logik-Tests öffnet die App keine echten Daten.
    private static let istTest = istOberflaechenTest || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

    private let speicher: ModelContainer
    @State private var speicherFehlt: Bool
    @State private var navigation = Navigation()
    @State private var heute = HeuteEinstellungen(speicher: Uhrart.speicher)
    @State private var kalenderwahl = KalenderEinstellungen(speicher: Uhrart.speicher, anbieter: istOberflaechenTest ? BeispielFerien() : OpenHolidaysAnbieter())
    private let kalender: any Kalenderleser = istOberflaechenTest ? BeispielKalender() : AppleKalender()
    private let sperre: AppSperre = istOberflaechenTest
        ? .test(speicher: UserDefaults(suiteName: "Sperrtest-\(ProcessInfo.processInfo.processIdentifier)")!,
                gesperrt: ProcessInfo.processInfo.arguments.contains("-Gesperrt"))
        : AppSperre()
    private let ablage: any Austauschablage = istOberflaechenTest ? beispielAblage() : OrdnerAblage.appGruppe()

    /// Erfundene Aufgaben und Meldungen für Oberflächen-Tests; mit „-OhneAustausch“ ohne Zugang zur App-Gruppe.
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
        let jetzt = Date()
        var wetter = Meldungen(app: .meinWetter, geschriebenAm: jetzt, mitteilungen: [
            Mitteilung(id: "w1", titel: "Sturmböen – Musterstadt", text: "Amtliche Warnung vor Sturmböen", erstelltAm: jetzt,
                       gueltigBis: jetzt.addingTimeInterval(6 * 3600), sprungziel: Sprungziel(app: .meinWetter, bereich: "warnungen")),
            Mitteilung(id: "w2", titel: "Frost – Musterstadt", text: "Schon vorbei", erstelltAm: jetzt.addingTimeInterval(-86_400),
                       gueltigBis: jetzt.addingTimeInterval(-3600)),
        ])
        wetter.garten = [GartenKurzinfo(ort: "Mustergarten", giessenLiter: 8, begruendung: "Seit drei Tagen kaum Regen.", frost: nil, stand: jetzt)]
        wetter.trainingsfenster = [Trainingsfenster(sportart: "Radfahren", ort: "Musterstadt", beginn: jetzt.addingTimeInterval(3600),
                                                    ende: jetzt.addingTimeInterval(3 * 3600))]
        try? ablage.schreiben(wetter)
        return ablage
    }

    init() {
        let (speicher, dauerhaft) = Speicher.erstellen(nurImArbeitsspeicher: Self.istTest)
        self.speicher = speicher
        _speicherFehlt = State(initialValue: !dauerhaft)
        if Self.istOberflaechenTest { Beispielaufgaben.anlegen(in: speicher.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, kalender: kalender, ablage: ablage, sperre: sperre, heute: heute, kalenderwahl: kalenderwahl)
                .lifeSperre(sperre, app: .meinLeben)
                .lifeTestfenster(Self.istOberflaechenTest)
                .onOpenURL { navigation.oeffne($0) }
                .alert("Deine Daten lassen sich gerade nicht öffnen", isPresented: $speicherFehlt) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("Bitte gib jetzt nichts Neues ein, es würde nicht gespeichert. Beende die App und öffne sie erneut. Deine bisherigen Daten werden nicht verändert.")
                }
        }
        .modelContainer(speicher)
        .commands { Befehle(navigation: navigation) }
    }
}
