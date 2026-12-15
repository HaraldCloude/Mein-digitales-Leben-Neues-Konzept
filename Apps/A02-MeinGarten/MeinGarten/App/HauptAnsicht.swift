// Mein Garten – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import LifeConnect
import LifeDesign
import LifeNotify
import SwiftData
import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation
    let dienste: AppDienste
    @Environment(\.scenePhase) private var phase
    @Query(filter: #Predicate<Gartenarbeit> { !$0.abgeschlossen }) private var arbeiten: [Gartenarbeit]
    @AppStorage private var mitteilungenAn: Bool
    @AppStorage private var erinnerungsZeit: Int
    @AppStorage private var zustellung: Data?

    init(navigation: Navigation, dienste: AppDienste) {
        self.navigation = navigation
        self.dienste = dienste
        _mitteilungenAn = AppStorage(wrappedValue: true, Einstellung.mitteilungen, store: dienste.speicher)
        _erinnerungsZeit = AppStorage(wrappedValue: Einstellung.erinnerungsZeitAnfangs, Einstellung.erinnerungsZeit,
                                      store: dienste.speicher)
        _zustellung = AppStorage(Einstellung.zustellung, store: dienste.speicher)
    }

    /// Ändert sich eine Arbeit oder eine Einstellung oder kommt die App nach vorn, wird neu geplant.
    private struct Planung: Equatable {
        var plan: [GeplanteMitteilung]
        /// Ruhezeit und Verbergen stecken in den geplanten Mitteilungen und brauchen deshalb einen neuen Plan.
        var zustellung: Data?
        var jetzt: Date
    }

    private var planung: Planung {
        Planung(plan: mitteilungenAn ? Erinnerungsplan.berechnen(
            arbeiten.filter { $0.erinnern && !$0.ruht }.map { .init(titel: $0.titel, faelligAm: $0.faelligAm) },
            uhrzeitMinuten: erinnerungsZeit, jetzt: navigation.jetzt) : [], zustellung: zustellung, jetzt: navigation.jetzt)
    }

    private struct Meldung: Equatable {
        var aufgaben: [Tagesaufgabe]
        var jetzt: Date
    }

    private var meldung: Meldung {
        Meldung(aufgaben: Aufgabenmeldung.aufgaben(arbeiten, jetzt: navigation.jetzt), jetzt: navigation.jetzt)
    }

    /// „Heute“ und das Gartenwetter neu bestimmen.
    private func erneuern() {
        navigation.jetzt = Date()
        navigation.wetter = GartenWetter.lesen(dienste.ablage)
    }

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    switch bereich {
                    case .arbeiten: ArbeitenAnsicht(jetzt: navigation.jetzt)
                    case .garten: GaertenAnsicht()
                    case .pflanzen: PflanzenAnsicht()
                    case .einstellungen: EinstellungenAnsicht(dienste: dienste)
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .lifeSeitenleiste()
        .lifeAkzent(LifeTheme.meinGarten.farbe)
        .environment(\.gartenWetter, navigation.wetter)
        .task(id: meldung) { Aufgabenmeldung.melden(meldung.aufgaben, ablage: dienste.ablage) }
        .task(id: planung) { await dienste.planen(planung.plan) }
        .onChange(of: phase, initial: true) {
            guard phase == .active else { return }
            erneuern()
            Task { await dienste.sicherungPruefen() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            erneuern()
        }
    }
}

extension View {
    /// Zeigt, wenn Speichern oder Löschen nicht geklappt hat.
    func fehlerHinweis(_ fehler: Binding<Bool>) -> some View {
        alert("Das hat nicht geklappt", isPresented: fehler) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Die Änderung wurde nicht gespeichert. Bitte versuche es noch einmal.")
        }
    }
}
