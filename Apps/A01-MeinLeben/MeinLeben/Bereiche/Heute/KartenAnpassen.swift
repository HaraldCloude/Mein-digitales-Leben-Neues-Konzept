// Mein Leben – Karten auf „Heute“ ein- und ausblenden und ordnen, je Profil (Etappe ML1).

import SwiftUI

struct KartenAnpassenAnsicht: View {
    @Bindable var einstellungen: HeuteEinstellungen
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Profil", selection: $einstellungen.profil) {
                        ForEach(HeuteProfil.allCases) { Text($0.titel).tag($0) }
                    }
                    .accessibilityIdentifier("anpassen-profil")
                } footer: {
                    Text("Jedes Profil hat eigene Karten.")
                }
                Section {
                    ForEach(einstellungen.auswahl.reihenfolge) { karte in
                        Toggle(isOn: Binding(
                            get: { einstellungen.auswahl.istSichtbar(karte) },
                            set: { einstellungen.auswahl.setze(karte, sichtbar: $0) }
                        )) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(karte.titel)
                                    Text(karte.beschreibung).font(.caption).foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: karte.symbol)
                            }
                        }
                        .accessibilityIdentifier("karte-\(karte.rawValue)")
                    }
                    .onMove { einstellungen.auswahl.verschiebe(von: $0, nach: $1) }
                } header: {
                    Text("Karten")
                } footer: {
                    Text("Schalte Karten ein oder aus. Zum Ändern der Reihenfolge eine Karte am Griff rechts ziehen. Unwetterwarnungen stehen immer auf „Heute“, auch wenn Wetter und Nachrichten ausgeblendet sind.")
                }
                Section {
                    Button("Profil „\(einstellungen.profil.titel)“ zurücksetzen") { einstellungen.profilZuruecksetzen() }
                        .accessibilityIdentifier("karten-standard")
                }
            }
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle("Karten anpassen")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { schliessen() }
                        .accessibilityIdentifier("karten-fertig")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
    }
}

#Preview {
    KartenAnpassenAnsicht(einstellungen: HeuteEinstellungen(speicher: .standard))
}
