// Mein Wetter – Bereiche, die erst in P10 Funktionen bekommen.

import SwiftUI

struct PlatzhalterAnsicht: View {
    let bereich: Bereich

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(bereich.titel, systemImage: bereich.symbol)
            } description: {
                Text("Dieser Bereich folgt in P10.")
            }
            .navigationTitle(bereich.titel)
        }
    }
}

#Preview {
    PlatzhalterAnsicht(bereich: .orte)
}
