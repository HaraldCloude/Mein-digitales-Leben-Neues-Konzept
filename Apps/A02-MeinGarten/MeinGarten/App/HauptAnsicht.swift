// Mein Garten – Rahmen mit den Bereichen.
// iPhone: Tab-Leiste unten. iPad und Mac: Seitenleiste links (D016).

import LifeDesign
import SwiftUI

struct HauptAnsicht: View {
    @Bindable var navigation: Navigation

    var body: some View {
        TabView(selection: $navigation.bereich) {
            ForEach(Bereich.allCases) { bereich in
                Tab(bereich.titel, systemImage: bereich.symbol, value: bereich) {
                    switch bereich {
                    case .beete: BeeteAnsicht()
                    case .pflanzen: PflanzenAnsicht()
                    case .einstellungen: EinstellungenAnsicht()
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .lifeSeitenleiste()
        .lifeAkzent(LifeTheme.meinGarten.farbe)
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
