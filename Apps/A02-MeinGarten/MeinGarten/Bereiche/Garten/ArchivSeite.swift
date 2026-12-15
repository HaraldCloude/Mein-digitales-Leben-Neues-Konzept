// Mein Garten – Archiv und eigene Beetvorlagen, Etappe MG4.

import LifeDesign
import SwiftData
import SwiftUI

struct ArchivSeite: View {
    @Query(filter: #Predicate<Garten> { $0.archiviertAm != nil }, sort: \Garten.name) private var gaerten: [Garten]
    @Query(filter: #Predicate<Beet> { $0.archiviertAm != nil }, sort: \Beet.name) private var beete: [Beet]

    var body: some View {
        Group {
            if gaerten.isEmpty && beete.isEmpty {
                LifeEmptyState("Das Archiv ist leer", symbol: "archivebox",
                               text: "Gärten und Beete, die du archivierst, erscheinen hier mit allen Daten.")
            } else {
                List {
                    if !gaerten.isEmpty {
                        Section("Gärten") {
                            ForEach(gaerten) { garten in
                                NavigationLink(value: Ziel.garten(garten.kennung)) { zeile(garten.name, nil, garten.archiviertAm) }
                                    .accessibilityIdentifier("garten-\(garten.name)")
                            }
                        }
                    }
                    if !beete.isEmpty {
                        Section("Beete") {
                            ForEach(beete) { beet in
                                NavigationLink(value: Ziel.beet(beet.kennung)) { zeile(beet.name, beet.garten?.name, beet.archiviertAm) }
                                    .accessibilityIdentifier("beet-\(beet.name)")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Archiv")
    }

    private func zeile(_ name: String, _ garten: String?, _ seit: Date?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
            Text([garten, seit.map { "seit \($0.formatted(date: .numeric, time: .omitted))" }].compactMap(\.self).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

struct VorlagenSeite: View {
    @Query(sort: \Beetvorlage.name) private var vorlagen: [Beetvorlage]
    @Environment(\.modelContext) private var kontext
    @State private var fehler = false

    var body: some View {
        Group {
            if vorlagen.isEmpty {
                LifeEmptyState("Noch keine eigene Vorlage", symbol: "doc.on.doc",
                               text: "Öffne ein Beet und wähle „Als Vorlage sichern“. Beim Anlegen eines neuen Beets kannst du sie dann auswählen.")
            } else {
                List {
                    ForEach(vorlagen) { vorlage in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(vorlage.name)
                                Text(auswahlText(Set(BeetTyp.aus(vorlage.typen)))).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                            Spacer()
                            Button("Löschen", systemImage: "trash", role: .destructive) {
                                do { try GartenDienst(kontext: kontext).loeschen(vorlage) } catch { fehler = true }
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Vorlage „\(vorlage.name)“ löschen")
                        }
                    }
                }
            }
        }
        .navigationTitle("Eigene Beetvorlagen")
        .fehlerHinweis($fehler)
    }
}
