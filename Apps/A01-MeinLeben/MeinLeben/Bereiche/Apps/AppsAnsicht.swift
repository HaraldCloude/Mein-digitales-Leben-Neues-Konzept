// Mein Leben – Bereich „Apps“: Raster mit allen 16 Apps (NAVIGATION.md 2.3).

import SwiftUI

import LifeDesign

/// iPhone: kleines Raster. iPad und Mac: größere Symbole (NAVIGATION.md 4).
struct AppsAnsicht: View {
    @State private var istBreit = false

    private var spalten: [GridItem] {
        [GridItem(.adaptive(minimum: istBreit ? 128 : 96), spacing: istBreit ? 24 : 16)]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: spalten, spacing: istBreit ? 32 : 20) {
                    ForEach(AppKatalog.alle) {
                        AppSymbol(app: $0, groesse: istBreit ? LifeMass.symbolGroesseGross : LifeMass.symbolGroesse)
                    }
                }
                .padding(istBreit ? 32 : 16)
                .frame(maxWidth: LifeMass.inhaltBreiteMax)
                .frame(maxWidth: .infinity)
            }
            .lifeBreite($istBreit)
            .navigationTitle("Apps")
        }
    }
}

#Preview {
    AppsAnsicht()
}
