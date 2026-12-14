// Mein Leben – antippbares App-Symbol; Aussehen aus LifeDesign („LifeAppIcon“).
// Weißes SF Symbol auf Fläche in Erkennungsfarbe, Name darunter. Nicht gebaute Apps blass.
// Antippen öffnet die App über ihre Adresse.

import LifeDesign
import SwiftUI

struct AppSymbol: View {
    let app: AppEintrag
    var groesse: CGFloat = LifeMass.symbolGroesse
    @Environment(\.openURL) private var oeffnen
    @State private var nichtInstalliert = false

    var body: some View {
        Button(action: antippen) {
            LifeAppIcon(name: app.name, thema: app.thema, verfuegbar: app.istGebaut, groesse: groesse)
        }
        .buttonStyle(LifeSymbolKnopfStil())
        .disabled(!app.istGebaut || app.istMeinLeben)
        .accessibilityLabel(app.istGebaut ? app.name : "\(app.name), noch nicht verfügbar")
        .accessibilityHint(app.istGebaut && !app.istMeinLeben ? "Öffnet \(app.name)" : "")
        .accessibilityIdentifier("app-\(app.nummer)")
        .alert("\(app.name) ist auf diesem Gerät nicht installiert.", isPresented: $nichtInstalliert) {
            Button("OK", role: .cancel) {}
        }
    }

    private func antippen() {
        guard let adresse = app.adresse, !app.istMeinLeben else { return }
        oeffnen(adresse) { geoeffnet in
            if !geoeffnet { nichtInstalliert = true }
        }
    }
}
