// Mein Garten – Gießempfehlung und Frost aus Mein Wetter, Etappe MG3. Nur ein Hinweis, entschieden wird selbst (D101, 4a).

import LifeConnect
import LifeDesign
import LifeTime
import SwiftData
import SwiftUI

extension EnvironmentValues {
    @Entry var gartenWetter = GartenWetter.keinZugang
}

/// Abschnitt „Gartenwetter“ in einer Liste.
struct WetterHinweis: View {
    /// Bei einer einzelnen Gießarbeit zählt nur die Empfehlung.
    var mitFrost = true
    /// Nur der Wetterort dieses Gartens; `nil` = alle.
    var garten: Garten?
    @Environment(\.gartenWetter) private var wetter
    @Environment(\.openURL) private var oeffnen
    @Query(filter: #Predicate<Pflanze> { $0.frostempfindlich && $0.status == "aktiv" }, sort: \Pflanze.name)
    private var empfindliche: [Pflanze]
    @Query private var gaerten: [Garten]
    @State private var nichtInstalliert = false

    var body: some View {
        Section("Gartenwetter") {
            switch wetter {
            case .aktuell:
                let infos = wetter.infos(fuer: garten)
                let gefaehrdet = empfindliche.filter { $0.frostGefahr(wetter) }
                if infos.isEmpty, let ort = garten?.wetterort {
                    Text("Für \(ort) gibt es heute noch kein Gartenwetter.").font(.callout).foregroundStyle(.secondary)
                }
                ForEach(infos, id: \.ort) { angabe($0) }
                if mitFrost, !gefaehrdet.isEmpty {
                    LifeNotice(.warnung, "Frostempfindlich: " + Erinnerungsplan.text(gefaehrdet.map(\.name)))
                        .accessibilityIdentifier("frost-pflanzen")
                }
            case .nichtAktuell:
                Text("Heute gibt es noch kein Gartenwetter. Öffne in Mein Wetter deinen Ort mit der Rolle „Garten“, dann erscheint es hier.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("wetter-fehlt")
                Button("Mein Wetter öffnen") {
                    guard let adresse = AppKennung.meinWetter.adresse else { return }
                    oeffnen(adresse) { if !$0 { nichtInstalliert = true } }
                }
                .accessibilityIdentifier("mein-wetter-oeffnen")
            case .keinZugang:
                Text("Das Gartenwetter ist hier gerade nicht verfügbar, weil diese Version der App keinen Zugang zum Datenaustausch hat.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .alert("Mein Wetter ist auf diesem Gerät nicht installiert.", isPresented: $nichtInstalliert) {
            Button("OK", role: .cancel) {}
        }
    }

    /// „Musterstadt (Hausgarten)“, wenn der Ort einem Garten zugeordnet ist.
    private func ortMitGarten(_ ort: String) -> String {
        let namen = gaerten.filter { $0.wetterort == ort && !$0.archiviert }.nachFavorit().map(\.name)
        return namen.isEmpty ? ort : "\(ort) (\(namen.joined(separator: ", ")))"
    }

    private func angabe(_ info: GartenKurzinfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if mitFrost, let frost = info.frost {
                Label(frost, systemImage: "thermometer.snowflake").font(.headline)
            }
            Label(info.giessenLiter > 0 ? "Heute gießen: etwa \(info.giessenLiter) l/m²" : "Heute nicht gießen",
                  systemImage: info.giessenLiter > 0 ? "drop.fill" : "drop")
                .font(.headline)
            Text(info.begruendung).font(.subheadline).foregroundStyle(.secondary)
            LifeStaleLabel("\(ortMitGarten(info.ort)), aus Mein Wetter. \(Zeitangaben().stand(info.stand))")
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("gartenwetter")
    }
}
