// Mein Leben – was der Kalender zeigt; dieselben Felder in den Einstellungen und unter „Kalender anpassen“ (Etappe ML3).

import LifeConnect
import LifeDesign
import LifeTime
import SwiftUI

struct KalenderEinstellungenFelder: View {
    let kalender: any Kalenderleser
    @Bindable var einstellungen: KalenderEinstellungen

    var body: some View {
        Section {
            Toggle("Fällige Aufgaben", isOn: $einstellungen.werte.aufgaben).accessibilityIdentifier("zeige-aufgaben")
            Toggle("Feiertage", isOn: $einstellungen.werte.feiertage).accessibilityIdentifier("zeige-feiertage")
            Toggle("Apple Kalender", isOn: $einstellungen.werte.apple).accessibilityIdentifier("zeige-apple")
            if einstellungen.werte.apple, kalender.freigabe == .erteilt {
                NavigationLink("Apple-Kalender auswählen") { AppleKalenderWahl(quellen: kalender.quellen(), einstellungen: einstellungen) }
                    .accessibilityIdentifier("apple-auswahl")
            }
            NavigationLink { FerienWahl(einstellungen: einstellungen) } label: {
                LabeledContent("Schulferien", value: einstellungen.werte.laender.isEmpty ? "aus"
                    : einstellungen.werte.laender.map(\.name).joined(separator: ", "))
            }
            .accessibilityIdentifier("schulferien")
        } header: {
            Text("Im Kalender zeigen")
        } footer: {
            Text("Feiertage in Deutschland und Thüringen berechnet die App selbst, ohne Internet.")
        }
    }
}

private struct AppleKalenderWahl: View {
    let quellen: [Kalenderquelle]
    @Bindable var einstellungen: KalenderEinstellungen

    var body: some View {
        Form {
            Section {
                ForEach(quellen) { quelle in
                    Toggle(quelle.name, isOn: Binding { !einstellungen.werte.ausgeblendet.contains(quelle.id) } set: {
                        if $0 { einstellungen.werte.ausgeblendet.remove(quelle.id) } else { einstellungen.werte.ausgeblendet.insert(quelle.id) }
                    })
                }
            } footer: {
                Text("Gilt nur für Mein Leben, auch für die Termine auf „Heute“. Im Apple Kalender ändert sich nichts.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Apple-Kalender")
    }
}

struct FerienWahl: View {
    let einstellungen: KalenderEinstellungen

    var body: some View {
        let gewaehlt = einstellungen.werte.laender
        Form {
            Section {
                ForEach(Bundesland.allCases) { land in
                    Toggle(land.name, isOn: Binding { gewaehlt.contains(land) } set: { _ in einstellungen.schalte(land) })
                        .disabled(!gewaehlt.contains(land) && gewaehlt.count >= KalenderEinstellungen.hoechstensLaender)
                        .accessibilityIdentifier("land-\(land.rawValue)")
                }
            } header: {
                Text("Bis zu drei Bundesländer")
            } footer: {
                Text("Erst wenn du ein Land wählst, fragt die App dessen Ferien bei der OpenHolidays API ab. Übertragen werden nur Land und Zeitraum. Wie bei jedem Abruf im Internet sieht der Anbieter deine IP-Adresse.")
            }
            Section("Quelle") {
                FerienQuelle(einstellungen: einstellungen)
                Link("OpenHolidays API", destination: OpenHolidaysAnbieter.seite)
                Link("Lizenz ODbL (englisch)", destination: OpenHolidaysAnbieter.lizenz)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Schulferien")
        .onChange(of: gewaehlt, initial: true) { Task { await einstellungen.ferienLaden() } }
    }
}

/// Quelle, Stand und, falls nötig, was sich nicht laden ließ.
struct FerienQuelle: View {
    let einstellungen: KalenderEinstellungen

    var body: some View {
        let zeit = Zeitangaben()
        let laender = einstellungen.werte.laender
        VStack(alignment: .leading, spacing: 4) {
            Text("\(OpenHolidaysAnbieter.quelle). Alle Angaben ohne Gewähr, es gelten die Termine der allgemeinbildenden Schulen.")
            ForEach(laender) { land in
                if einstellungen.nichtGeladen.contains(land) {
                    let alt = einstellungen.stand(land).map { "Gezeigt wird der Stand vom \(zeit.datumLang($0))." } ?? "Bitte prüfe die Internetverbindung."
                    Text("\(land.name): Die Ferien ließen sich gerade nicht laden. \(alt)")
                } else if let stand = einstellungen.stand(land) {
                    Text("\(land.name): \(zeit.stand(stand))")
                } else if einstellungen.laedt {
                    Text("\(land.name): wird geladen …")
                }
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ferien-quelle")
    }
}
