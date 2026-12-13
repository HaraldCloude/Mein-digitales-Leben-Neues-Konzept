// Mein Leben – Bereich „Heute“ (NAVIGATION.md 2.2).
// Im Prototyp nur die App-Symbole der verfügbaren Apps. Die Kacheln (Wetter, Termine,
// Aufgaben, Nachrichten) folgen in P10; die Wetter-Kachel braucht die Austauschablage (O16).

import SwiftUI

struct HeuteAnsicht: View {
    private let spalten = [GridItem(.adaptive(minimum: 96), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ContentUnavailableView {
                        Label("Tagesüberblick", systemImage: "rectangle.stack")
                    } description: {
                        Text("Die Kacheln Wetter, Termine, Tägliche Aufgaben und Nachrichten folgen in P10.")
                    }

                    Text("Apps")
                        .font(.headline)
                    LazyVGrid(columns: spalten, alignment: .leading, spacing: 20) {
                        ForEach(AppKatalog.verfuegbareFuerHeute) { AppSymbol(app: $0) }
                    }
                }
                .padding()
            }
            .navigationTitle("Heute")
        }
    }
}

#Preview {
    HeuteAnsicht()
}
