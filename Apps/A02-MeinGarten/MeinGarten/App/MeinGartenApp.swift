// Mein Garten – Start der App (P15, Etappe MG1).
// Empfängt Sprungziele (meingarten://…). Bei Oberflächen-Tests nur Arbeitsspeicher und erfundene Daten.

import LifeDesign
import LifeSettings
import SwiftData
import SwiftUI

@main
struct MeinGartenApp: App {
    private static let argumente = ProcessInfo.processInfo.arguments
    private static let istOberflaechenTest = argumente.contains("-Oberflaechentest")
    /// Auch als Träger der Logik-Tests öffnet die App keine echten Daten.
    private static let istTest = istOberflaechenTest || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

    private let speicher: ModelContainer
    private let dienste: AppDienste
    @State private var speicherFehlt: Bool
    @State private var navigation: Navigation

    init() {
        let (speicher, dauerhaft) = Speicher.erstellen(nurImArbeitsspeicher: Self.istTest)
        self.speicher = speicher
        let navigation = Navigation()
        _navigation = State(initialValue: navigation)
        dienste = Self.istTest ? .test(beispiel: Self.argumente.contains("-Beispielgarten"),
                                        gesperrt: Self.argumente.contains("-Gesperrt")) : .echt { navigation.oeffne($0) }
        _speicherFehlt = State(initialValue: !dauerhaft)
        if Self.istOberflaechenTest && Self.argumente.contains("-Beispielgarten") {
            Beispielgarten.anlegen(in: speicher.mainContext)
            if Self.argumente.contains("-Beispielstauden") { Beispielgarten.stauden(in: speicher.mainContext) }
            if Self.argumente.contains("-Beispieltagebuch") { Beispielgarten.gesundheitUndTagebuch(in: speicher.mainContext) }
        }
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, dienste: dienste)
                .lifeSperre(dienste.sperre, app: .meinGarten)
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
