// Mein Leben – Bereich „Einstellungen“. Der Grundblock aus LifeSettings folgt in P10/P11.

import SwiftUI

struct EinstellungenAnsicht: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Einstellungen", systemImage: "gear")
            } description: {
                Text("Dieser Bereich folgt in P10.")
            }
            .navigationTitle("Einstellungen")
        }
    }
}

#Preview {
    EinstellungenAnsicht()
}
