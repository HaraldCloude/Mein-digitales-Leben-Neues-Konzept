// Mein Leben – Kachel „Tägliche Aufgaben“: fällige Aufgaben, die die Apps melden (NAVIGATION.md 2.2), seit Mein Garten MG3.
// Abgehakt wird in der meldenden App (D018).

import LifeConnect
import LifeDesign
import LifeTime
import SwiftUI

struct FaelligeAufgabe: Identifiable, Equatable {
    var app: AppKennung
    var aufgabe: Tagesaufgabe

    var id: String { "\(app.nummer)-\(aufgabe.id)" }

    /// Heute fällige und überfällige Aufgaben aller Apps, älteste zuerst. Künftige melden die Apps schon mit.
    static func auswahl(_ meldungen: [Meldungen], jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> [FaelligeAufgabe] {
        meldungen.flatMap { meldung in
            guard let app = AppKennung.mitNummer(meldung.appNummer) else { return [FaelligeAufgabe]() }
            return meldung.aufgaben
                .filter { !$0.erledigt && zeit.faelligkeit($0.faelligAm, jetzt: jetzt) != .spaeter }
                .map { FaelligeAufgabe(app: app, aufgabe: $0) }
        }
        .sorted { ($0.aufgabe.faelligAm, $0.aufgabe.titel) < ($1.aufgabe.faelligAm, $1.aufgabe.titel) }
    }

    func untertitel(jetzt: Date, zeit: Zeitangaben = Zeitangaben()) -> String {
        zeit.faelligkeit(aufgabe.faelligAm, jetzt: jetzt) == .ueberfaellig
            ? "\(app.name) · überfällig seit \(zeit.datumKurz(aufgabe.faelligAm))" : app.name
    }
}

struct AufgabenKachel: View {
    let ablage: any Austauschablage
    @Environment(\.openURL) private var oeffnen
    @Environment(\.scenePhase) private var phase
    @State private var aufgaben: [FaelligeAufgabe] = []
    /// `true`, sobald eine App Aufgaben melden kann, auch wenn heute keine fällig ist.
    @State private var meldetJemand = false
    @State private var stand = Date()
    @State private var fehlendeApp: String?
    private let hoechstens = 6

    var body: some View {
        LifeCard("Tägliche Aufgaben", symbol: "checklist", farbe: LifeTheme.meinLeben.farbe) {
            if aufgaben.isEmpty {
                KachelHinweis(!ablage.istVerfuegbar
                    ? "Aufgaben sind hier gerade nicht verfügbar, weil diese Version der App keinen Zugang zum Datenaustausch hat."
                    : meldetJemand ? "Heute ist nichts zu tun."
                    : "Noch keine Aufgaben. Trage in Mein Garten ein, was zu tun ist, dann erscheint es hier.")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(aufgaben.prefix(hoechstens)) { zeile($0) }
                    if aufgaben.count > hoechstens {
                        Text("und \(aufgaben.count - hoechstens) weitere").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .alert("\(fehlendeApp ?? "Die App") ist auf diesem Gerät nicht installiert.",
               isPresented: Binding { fehlendeApp != nil } set: { if !$0 { fehlendeApp = nil } }) {
            Button("OK", role: .cancel) {}
        }
        .onAppear(perform: laden)
        .onChange(of: phase) { if phase == .active { laden() } }
    }

    private func zeile(_ eintrag: FaelligeAufgabe) -> some View {
        Button {
            guard let adresse = eintrag.aufgabe.sprungziel?.adresse ?? eintrag.app.adresse else { return }
            oeffnen(adresse) { if !$0 { fehlendeApp = eintrag.app.name } }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(eintrag.aufgabe.titel).font(.callout).foregroundStyle(Color.primary)
                Text(eintrag.untertitel(jetzt: stand)).font(.caption).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Öffnet \(eintrag.app.name)")
        .accessibilityIdentifier("aufgabe-\(eintrag.aufgabe.titel)")
    }

    private func laden() {
        stand = Date()
        let meldungen = ablage.lesenAlle()
        aufgaben = FaelligeAufgabe.auswahl(meldungen, jetzt: stand)
        meldetJemand = meldungen.contains { $0.appNummer == AppKennung.meinGarten.nummer }
    }
}
