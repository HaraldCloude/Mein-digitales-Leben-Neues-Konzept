// Mein Leben – Kachel „Tägliche Aufgaben“: eigene (Etappe ML2) und die der anderen Apps (NAVIGATION.md 2.2).
// Eigene lassen sich hier abhaken, die der Apps nur in der meldenden App (D018, D110).

import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

struct FaelligeAufgabe: Identifiable, Equatable {
    var app: AppKennung
    var aufgabe: Tagesaufgabe

    var id: String { "\(app.nummer)-\(aufgabe.id)" }

    /// Heute fällige und überfällige Aufgaben aller Apps, älteste zuerst; mit `bis` auch künftige vor diesem Zeitpunkt.
    static func auswahl(_ meldungen: [Meldungen], jetzt: Date, bis ende: Date? = nil, zeit: Zeitangaben = Zeitangaben()) -> [FaelligeAufgabe] {
        meldungen.flatMap { meldung in
            guard let app = AppKennung.mitNummer(meldung.appNummer) else { return [FaelligeAufgabe]() }
            return meldung.aufgaben
                .filter { aufgabe in
                    !aufgabe.erledigt && (zeit.faelligkeit(aufgabe.faelligAm, jetzt: jetzt) != .spaeter || aufgabe.faelligAm < ende ?? jetzt)
                }
                .map { FaelligeAufgabe(app: app, aufgabe: $0) }
        }
        .sorted { ($0.aufgabe.faelligAm, $0.aufgabe.titel) < ($1.aufgabe.faelligAm, $1.aufgabe.titel) }
    }

    func untertitel(jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> String {
        switch zeit.faelligkeit(aufgabe.faelligAm, jetzt: jetzt) {
        case .ueberfaellig: "\(app.name) · überfällig seit \(zeit.datumKurz(aufgabe.faelligAm))"
        case .heute: app.name
        case .spaeter: "\(app.name) · \(zeit.tag(aufgabe.faelligAm, jetzt: jetzt))"
        }
    }
}

/// Eigene Aufgaben mit Haken, darunter die der anderen Apps.
struct AufgabenKachel: View {
    let ablage: any Austauschablage
    let jetzt: Date
    @Environment(Navigation.self) private var navigation
    @Environment(\.modelContext) private var kontext
    @Query(filter: #Predicate<Aufgabe> { $0.erledigtAm == nil }) private var offene: [Aufgabe]
    @State private var ausApps: [FaelligeAufgabe] = []
    @State private var fehler = false
    private let hoechstens = 6

    var body: some View {
        let eigene = Aufgabenliste.abschnitte(offene, sicht: .heute, jetzt: jetzt).flatMap(\.aufgaben)
        LifeCard("Tägliche Aufgaben", symbol: "checklist", farbe: LifeTheme.meinLeben.farbe) {
            if eigene.isEmpty && ausApps.isEmpty { KachelHinweis("Heute ist nichts zu tun.") }
            VStack(alignment: .leading, spacing: 8) {
                // Sind es zu viele, behalten die Aufgaben der Apps mindestens zwei Plätze.
                let platz = hoechstens - min(2, ausApps.count)
                ForEach(eigene.prefix(platz)) { aufgabe in
                    HStack(spacing: 8) {
                        HakenKnopf(titel: aufgabe.titel) {
                            do { try AufgabenDienst(kontext: kontext).abhaken(aufgabe) } catch { fehler = true }
                        }
                        AufgabeAngaben(aufgabe: aufgabe, jetzt: jetzt).font(.callout)
                    }
                }
                let appPlatz = hoechstens - min(eigene.count, platz)
                ForEach(ausApps.prefix(appPlatz)) { AppAufgabeZeile(eintrag: $0, jetzt: jetzt).font(.callout) }
                let uebrig = max(0, eigene.count - platz) + max(0, ausApps.count - appPlatz)
                if uebrig > 0 { Text("und \(uebrig) weitere").font(.caption).foregroundStyle(.secondary) }
            }
            Button("Alle Aufgaben") {
                navigation.planteil = .aufgaben
                navigation.bereich = .planen
            }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("alle-aufgaben")
        }
        .fehlerHinweis($fehler)
        .ladenBeimOeffnen(laden)
        .onChange(of: jetzt) { laden() }
    }

    private func laden() { ausApps = FaelligeAufgabe.auswahl(ablage.lesenAlle(), jetzt: jetzt) }
}
