// Mein Wetter – Start der App.
// Steckt die Dienste zusammen, empfängt Sprungziele (meinwetter://…) und prüft auf neue Warnungen:
// beim Öffnen und bei Apples Hintergrundaktualisierung (iPhone/iPad).

import SwiftData
import SwiftUI
#if os(iOS)
import BackgroundTasks
#endif

@main
struct MeinWetterApp: App {
    /// Bei Oberflächen-Tests: Beispieldaten statt Internet, Speicher nur im Arbeitsspeicher.
    private static let istOberflaechenTest = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")

    private let speicher: ModelContainer
    private let dienste: AppDienste
    @State private var navigation: Navigation
    @Environment(\.scenePhase) private var phase

    init() {
        let navigation = Navigation()
        _navigation = State(initialValue: navigation)
        speicher = Speicher.erstellen(nurImArbeitsspeicher: Self.istOberflaechenTest)
        // Nur bei Oberflächen-Tests: „-Beispielorte“ legt zwei erfundene Orte an (iPad- und Mac-Ansicht prüfen).
        if Self.istOberflaechenTest && ProcessInfo.processInfo.arguments.contains("-Beispielorte") {
            Self.beispielorteAnlegen(in: speicher)
        }
        dienste = Self.istOberflaechenTest ? .beispiel() : .echt { navigation.oeffne($0) }
    }

    var body: some Scene {
        WindowGroup {
            HauptAnsicht(navigation: navigation, dienste: dienste)
                .onOpenURL { navigation.oeffne($0) }
        }
        .modelContainer(speicher)
        .commands { Befehle(navigation: navigation) }
        #if os(macOS)
        // Mac: neues Fenster mittig auf dem Hauptbildschirm, groß genug für zwei Spalten (Phase P12).
        .defaultWindowPlacement { _, kontext in
            let flaeche = kontext.defaultDisplay.visibleRect
            let groesse = CGSize(width: min(1100, flaeche.width - 80), height: min(760, flaeche.height - 80))
            return WindowPlacement(CGPoint(x: flaeche.midX - groesse.width / 2, y: flaeche.midY - groesse.height / 2),
                                   size: groesse)
        }
        #endif
        .onChange(of: phase) {
            switch phase {
            case .active:
                Task {
                    await WarnungsMelder.pruefen(kontext: speicher.mainContext, dienste: dienste)
                    await WarnungsMelder.sicherungPruefen(dienste: dienste)
                }
            case .background: Self.hintergrundPlanen()
            default: break
            }
        }
        #if os(iOS)
        .backgroundTask(.appRefresh(WarnungsMelder.hintergrundKennung)) { [speicher, dienste] in
            await Self.imHintergrund(speicher: speicher, dienste: dienste)
        }
        #endif
    }

    @MainActor
    private static func beispielorteAnlegen(in speicher: ModelContainer) {
        let orte = OrteDienst(kontext: speicher.mainContext)
        Task {
            for name in ["Musterstadt", "Musterdorf"] {
                if let treffer = try? await BeispielOrtssuche().suche(name).first { orte.hinzufuegen(treffer) }
            }
        }
    }

    @MainActor
    private static func imHintergrund(speicher: ModelContainer, dienste: AppDienste) async {
        hintergrundPlanen()
        await WarnungsMelder.pruefen(kontext: speicher.mainContext, dienste: dienste)
    }

    /// Bittet Apple, frühestens in einer Stunde wieder im Hintergrund nachzusehen.
    private static func hintergrundPlanen() {
        #if os(iOS)
        let anfrage = BGAppRefreshTaskRequest(identifier: WarnungsMelder.hintergrundKennung)
        anfrage.earliestBeginDate = Date(timeIntervalSinceNow: 3600)
        try? BGTaskScheduler.shared.submit(anfrage)
        #endif
    }
}
