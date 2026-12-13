// Mein Leben – Bereich „Apps“: Raster mit allen 16 Apps (NAVIGATION.md 2.3).

import SwiftUI

struct AppsAnsicht: View {
    private let spalten = [GridItem(.adaptive(minimum: 96), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: spalten, spacing: 20) {
                    ForEach(AppKatalog.alle) { AppSymbol(app: $0) }
                }
                .padding()
            }
            .navigationTitle("Apps")
        }
    }
}

#Preview {
    AppsAnsicht()
}
