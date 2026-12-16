// Mein Garten – Urlaubsvertretung: Arbeiten auswählen, Text ansehen, selbst weitergeben (Modulkonzept M02.07), Etappe MG9.

import LifeDesign
import SwiftData
import SwiftUI

struct VertretungAnsicht: View {
    @Query(filter: #Predicate<Gartenarbeit> { !$0.abgeschlossen }) private var arbeiten: [Gartenarbeit]
    @State private var von = Date()
    @State private var bis = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var abgewaehlt: Set<UUID> = []
    @State private var mitAnleitung = true
    @State private var hinweis = ""

    var body: some View {
        let plan = Vertretungsplan(arbeiten, von: von, bis: bis)
        let auswahl = Set(plan.posten.map(\.id)).subtracting(abgewaehlt)
        let text = plan.text(von: von, bis: bis, auswahl: auswahl, mitAnleitung: mitAnleitung, hinweis: hinweis)
        Form {
            Section("Zeitraum") {
                DatePicker("Von", selection: $von, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                DatePicker("Bis", selection: $bis, in: von..., displayedComponents: .date)
            }
            .onChange(of: von) { if bis < von { bis = von } }
            if !plan.vorher.isEmpty {
                Section { LifeNotice(.info, "Vor der Abreise noch fällig: \(plan.vorher.joined(separator: ", "))") }
            }
            Section {
                if plan.posten.isEmpty { Text("In dieser Zeit ist keine Arbeit fällig.").foregroundStyle(.secondary) }
                ForEach(plan.posten) { p in
                    Toggle(isOn: Binding(get: { !abgewaehlt.contains(p.id) }, set: { if $0 { abgewaehlt.remove(p.id) } else { abgewaehlt.insert(p.id) } })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.titel)
                            Text([p.ort, p.tage.count == 1 ? "1 Termin" : "\(p.tage.count) Termine"].compactMap(\.self).joined(separator: " · "))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("vertretung-\(p.titel)")
                }
            } header: {
                Text("Arbeiten")
            } footer: {
                Text("Wiederholte Arbeiten rechnet die App so weiter, als würde jede am vorgesehenen Tag erledigt. Das Wetter kann sie verschieben.")
            }
            Section {
                Toggle("Schritte mitgeben", isOn: $mitAnleitung)
                TextField("Hinweis", text: $hinweis, prompt: Text("z. B. wo der Schlüssel liegt oder deine Telefonnummer"), axis: .vertical)
                    .labelsHidden().lineLimit(2...6).accessibilityIdentifier("feld-hinweis")
            } header: {
                Text("Hinweis an die Vertretung")
            } footer: {
                Text("Der Hinweis wird nicht gespeichert.")
            }
            if !auswahl.isEmpty {
                Section {
                    Text(text).textSelection(.enabled).accessibilityIdentifier("vertretung-text")
                    ShareLink(item: text) { Label("Weitergeben", systemImage: "square.and.arrow.up") }.accessibilityIdentifier("vertretung-teilen")
                } header: {
                    Text("Das gibst du weiter")
                } footer: {
                    Text("Nur dieser Text geht hinaus, und nur wenn du ihn verschickst. Eine Adresse steht nicht darin. Verschicktes lässt sich nicht zurückholen. Was erledigt wurde, hakst du nach dem Urlaub selbst ab.")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Urlaubsvertretung")
    }
}
