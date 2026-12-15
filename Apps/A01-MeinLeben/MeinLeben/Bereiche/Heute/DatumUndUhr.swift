// Mein Leben – oben auf „Heute“: Wochentag, Datum, Kalenderwoche und Uhrzeit (Wunsch vom 15.12.2026, D103).
// Digital oder analog wählt man in den Einstellungen.

import LifeDesign
import LifeTime
import SwiftUI

enum Uhrart: String, CaseIterable, Identifiable {
    case digital, analog

    var id: String { rawValue }
    var bezeichnung: String { self == .digital ? "Digital" : "Analog" }

    static let schluessel = "MeinLeben.uhr"
    /// Oberflächen-Tests bekommen einen eigenen, leeren Speicher.
    @MainActor static let speicher: UserDefaults = ProcessInfo.processInfo.arguments.contains("-Oberflaechentest")
        ? UserDefaults(suiteName: "Oberflaechentest-\(ProcessInfo.processInfo.processIdentifier)")! : .standard
}

struct DatumUndUhr: View {
    @AppStorage(Uhrart.schluessel, store: Uhrart.speicher) private var uhr = Uhrart.digital

    var body: some View {
        // Jede Minute neu, damit wechselt um Mitternacht auch das Datum.
        TimelineView(.everyMinute) { DatumUndUhrInhalt(jetzt: $0.date, uhr: uhr) }
    }
}

struct DatumUndUhrInhalt: View {
    let jetzt: Date
    let uhr: Uhrart
    private let zeit = Zeitangaben()

    var body: some View {
        // Nebeneinander; bei sehr großer Schrift untereinander.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                datum
                Spacer(minLength: 0)
                uhrzeit
            }
            VStack(alignment: .leading, spacing: 12) {
                datum
                uhrzeit
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: LifeMass.kartenRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(zeit.wochentag(jetzt)), \(zeit.datumLang(jetzt)), Kalenderwoche \(zeit.kalenderwoche(jetzt)), \(zeit.uhrzeit(jetzt)) Uhr")
        .accessibilityIdentifier("datum-und-uhr-\(uhr.rawValue)")
    }

    private var datum: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(zeit.wochentag(jetzt)).font(.title2.weight(.semibold))
            Text(zeit.datumLang(jetzt))
            Text("Kalenderwoche \(zeit.kalenderwoche(jetzt))").font(.subheadline).foregroundStyle(.secondary)
        }
        .fixedSize()
    }

    @ViewBuilder
    private var uhrzeit: some View {
        switch uhr {
        case .digital:
            Text(zeit.uhrzeit(jetzt)).font(.largeTitle.weight(.light).monospacedDigit()).fixedSize()
        case .analog:
            AnalogUhr(stunde: zeit.kalender.component(.hour, from: jetzt), minute: zeit.kalender.component(.minute, from: jetzt))
                .frame(width: 88, height: 88)
        }
    }
}

/// Zifferblatt mit Stunden- und Minutenzeiger.
struct AnalogUhr: View {
    let stunde: Int
    let minute: Int

    /// Grad im Uhrzeigersinn ab 12 Uhr; der Stundenzeiger wandert mit den Minuten weiter.
    static func winkel(stunde: Int, minute: Int) -> (stunde: Double, minute: Double) {
        (Double(stunde % 12) * 30 + Double(minute) * 0.5, Double(minute) * 6)
    }

    var body: some View {
        let winkel = Self.winkel(stunde: stunde, minute: minute)
        Canvas { zeichnung, groesse in
            let r = min(groesse.width, groesse.height) / 2
            let mitte = CGPoint(x: groesse.width / 2, y: groesse.height / 2)
            func punkt(_ grad: Double, _ abstand: Double) -> CGPoint {
                let w = grad * .pi / 180
                return CGPoint(x: mitte.x + sin(w) * r * abstand, y: mitte.y - cos(w) * r * abstand)
            }
            func linie(_ grad: Double, von: Double, bis: Double, breite: Double, _ farbe: GraphicsContext.Shading) {
                var pfad = Path()
                pfad.move(to: punkt(grad, von))
                pfad.addLine(to: punkt(grad, bis))
                zeichnung.stroke(pfad, with: farbe, style: StrokeStyle(lineWidth: breite, lineCap: .round))
            }
            zeichnung.stroke(Path(ellipseIn: CGRect(x: mitte.x - r + 1, y: mitte.y - r + 1, width: 2 * r - 2, height: 2 * r - 2)),
                             with: .style(.secondary), lineWidth: 2)
            for strich in 0..<12 {
                linie(Double(strich) * 30, von: strich % 3 == 0 ? 0.74 : 0.82, bis: 0.88, breite: strich % 3 == 0 ? 3 : 1.5, .style(.secondary))
            }
            linie(winkel.stunde, von: 0, bis: 0.48, breite: 5, .style(.primary))
            linie(winkel.minute, von: 0, bis: 0.72, breite: 3, .style(.primary))
            zeichnung.fill(Path(ellipseIn: CGRect(x: mitte.x - 4, y: mitte.y - 4, width: 8, height: 8)), with: .style(.primary))
        }
    }
}

#Preview {
    VStack {
        DatumUndUhrInhalt(jetzt: .now, uhr: .digital)
        DatumUndUhrInhalt(jetzt: .now, uhr: .analog)
    }
    .padding()
}
