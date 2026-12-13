// Mein Leben – App-Symbol (DESIGN.md 7, „LifeAppIcon“; wandert in P11 nach LifeDesign).
// Weißes SF Symbol auf Fläche in Erkennungsfarbe, Name darunter. Nicht gebaute Apps blass.
// Antippen öffnet die App über ihre Adresse.

import SwiftUI

struct AppSymbol: View {
    let app: AppEintrag
    @Environment(\.openURL) private var oeffnen
    @State private var nichtInstalliert = false

    var body: some View {
        Button(action: antippen) {
            VStack(spacing: 6) {
                Image(systemName: app.symbol)
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(app.farbe.gradient, in: .rect(cornerRadius: 14))
                Text(app.name)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                if !app.istGebaut {
                    Text("noch nicht verfügbar")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .opacity(app.istGebaut ? 1 : 0.4)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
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
