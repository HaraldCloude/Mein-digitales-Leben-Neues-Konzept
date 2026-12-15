// Mein Wetter – Kachel „Polarlicht“ (Etappe W13, D115), nur für Orte nördlich des 60. Breitengrads.

import LifeConnect
import LifeDesign
import SwiftUI

struct PolarlichtKachel: View {
    let viewModel: WetterViewModel
    let umwelt: UmweltDienst
    @State private var kp: Result<[KpWert], UmweltDienst.Fehler>?
    @State private var karte: Polarlichtkarte?

    private var ort: Koordinate { viewModel.abfrage.koordinate }

    var body: some View {
        Group {
            switch kp {
            case nil:
                ProgressView()
            case .failure(let fehler):
                UmweltHinweis(fehler: fehler)
            case .success(let werte):
                let jetzt = Date()
                if let karte { KurzfristZeile(staerke: Polarlichtrechnung.staerke(karte, ort: ort), bewoelkung: bewoelkung(jetzt)) }
                ForEach(Array(Polarlichtrechnung.naechte(ort: ort, kp: werte, stunden: viewModel.alleStunden, jetzt: jetzt).enumerated()),
                        id: \.element.ende) { nummer, nacht in
                    NachtZeile(nacht: nacht, istErste: nummer == 0)
                }
                Text("Grobe Schätzung aus Sonnenaktivität, Dunkelheit und Bewölkung. Uhrzeiten in der Zeit dieses Geräts. \(Polarlicht.quelle)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("kachel-polarlicht")
        .task(id: ort) { await laden() }
    }

    private func bewoelkung(_ zeit: Date) -> Int? {
        viewModel.alleStunden.last { $0.zeit <= zeit }?.details?.bewoelkung
    }

    private func laden() async {
        karte = nil
        do { kp = .success(try await umwelt.kpVorhersage()) }
        catch { kp = .failure(error as? UmweltDienst.Fehler ?? .laden(.antwortUnlesbar)) }
        // Die große Karte nur laden, wenn es am Ort dunkel ist.
        guard Polarlichtrechnung.istDunkel(Date(), ort: ort) else { return }
        karte = try? await umwelt.polarlichtkarte()
    }
}

private struct KurzfristZeile: View {
    let staerke: Int
    let bewoelkung: Int?

    var body: some View {
        let bedeckt = (bewoelkung ?? 0) >= Polarlichtrechnung.bedecktAb
        let aussicht = Polarlichtrechnung.mitWolken(Polarlichtrechnung.kurzfrist(staerke: staerke), bewoelkung: bewoelkung)
        PolarlichtZeile(titel: "Nächste Stunde", aussicht: aussicht,
                        text: "Stärke \(staerke) von 100" + (bedeckt ? ", aber der Himmel ist bedeckt" : bewoelkung.map { ", \($0) % Wolken" } ?? ""))
            .accessibilityIdentifier("polarlicht-jetzt")
    }
}

private struct NachtZeile: View {
    let nacht: Polarlichtrechnung.Nacht
    let istErste: Bool

    var body: some View {
        PolarlichtZeile(titel: istErste ? "Heute Nacht" : "Nacht auf \(nacht.ende.formatted(.dateTime.weekday(.wide)))",
                        aussicht: nacht.aussicht, text: text)
    }

    private var text: String {
        guard nacht.aussicht != nil else { return "Noch keine Vorhersage" }
        let werte = [nacht.kp.map { "Kp \($0.formatted(.number.precision(.fractionLength(0...1))))" }, nacht.bewoelkung.map { "\($0) % Wolken" }]
            .compactMap { $0 }
        let anfang: String? = switch nacht.grund {
        case .hell: "Es wird nicht dunkel genug"
        case .bedeckt: "Zu viele Wolken"
        case .ruhig: "Zu wenig Aktivität"
        case nil: nacht.besteZeit.map { "\(nacht.durchgehend ? "Dunkel von" : "Am besten") \(Anzeige.uhrzeit($0.start)) bis \(Anzeige.uhrzeit($0.end))" }
        }
        return ([anfang].compactMap { $0 } + werte).joined(separator: " · ")
    }
}

private struct PolarlichtZeile: View {
    let titel: String
    let aussicht: Polarlichtrechnung.Aussicht?
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ViewThatFits(in: .horizontal) {
                HStack { kopf(abstand: true) }
                VStack(alignment: .leading, spacing: 4) { kopf(abstand: false) }
            }
            Text(text).font(.caption).foregroundStyle(.secondary)
        }
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func kopf(abstand: Bool) -> some View {
        Text(titel).fixedSize(horizontal: false, vertical: true)
        if abstand { Spacer(minLength: 8) }
        if let aussicht {
            HStack(spacing: 8) {
                HStack(spacing: 2) {
                    ForEach(0..<3) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.green.opacity(i <= aussicht.rawValue ? 1 : 0.2))
                            .frame(width: 8, height: 12)
                    }
                }
                .accessibilityHidden(true)
                Text(aussicht.text)
                    .accessibilityLabel("Aussicht \(aussicht.text)")
            }
            .foregroundStyle(aussicht == .gering ? .secondary : .primary)
        }
    }
}
