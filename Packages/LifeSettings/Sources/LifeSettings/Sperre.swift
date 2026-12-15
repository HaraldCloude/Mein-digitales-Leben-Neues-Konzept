// LifeSettings – App mit Face ID, Touch ID oder Gerätecode sperren (Dienst D16, Etappe GD1).
//
// Ist die Sperre an, fragt die App beim Start und nach jedem Verlassen. Die Prüfung macht allein das Gerät;
// die App erfährt nur „ja“ oder „nein“. iPhone und iPad: Ein eigenes Fenster liegt über allem, auch über offenen
// Eingabefenstern, deren Inhalt erhalten bleibt. Mac: Der Inhalt wird durch die Sperransicht ersetzt.

import LifeConnect
import LifeDesign
import LocalAuthentication
import SwiftUI

public enum EntsperrErgebnis: Sendable, Equatable {
    case offen, abgebrochen
    /// Auf dem Gerät ist kein Code festgelegt; dann gibt es nichts, womit man entsperren könnte.
    case ohneCode
}

public protocol Entsperrer: Sendable {
    /// „Face ID“, „Touch ID“ oder „Gerätecode“
    var verfahren: String { get }
    func entsperren(grund: String) async -> EntsperrErgebnis
}

/// Prüfung durch das Gerät: Face ID oder Touch ID, ersatzweise der Gerätecode (Mac: Anmeldepasswort).
public struct GeraeteEntsperrer: Entsperrer {
    public init() {}

    public var verfahren: String {
        let kontext = LAContext()
        _ = kontext.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
        return switch kontext.biometryType {
        case .faceID: "Face ID"
        case .touchID: "Touch ID"
        default: "Gerätecode"
        }
    }

    public func entsperren(grund: String) async -> EntsperrErgebnis {
        do {
            return try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: grund) ? .offen : .abgebrochen
        } catch let fehler as LAError where fehler.code == .passcodeNotSet {
            return .ohneCode
        } catch {
            return .abgebrochen
        }
    }
}

/// Für Tests: liefert die Ergebnisse der Reihe nach, danach immer „offen“.
public actor TestEntsperrer: Entsperrer {
    public nonisolated let verfahren = "Face ID"
    private var ergebnisse: [EntsperrErgebnis]

    public init(_ ergebnisse: [EntsperrErgebnis] = []) { self.ergebnisse = ergebnisse }

    public func entsperren(grund: String) async -> EntsperrErgebnis {
        ergebnisse.isEmpty ? .offen : ergebnisse.removeFirst()
    }
}

/// Einstellung „App sperren“ einer App. Standard: aus.
public struct AppSperre: @unchecked Sendable {
    private let speicher: UserDefaults
    public let entsperrer: any Entsperrer

    public init(speicher: UserDefaults = .standard, entsperrer: any Entsperrer = GeraeteEntsperrer()) {
        self.speicher = speicher
        self.entsperrer = entsperrer
    }

    public var eingeschaltet: Bool {
        get { speicher.bool(forKey: "LifeSettings.sperre") }
        nonmutating set { speicher.set(newValue, forKey: "LifeSettings.sperre") }
    }

    /// Für Oberflächen-Tests: eigener Speicher; mit `gesperrt` startet die App gesperrt und der erste Versuch schlägt fehl.
    public static func test(speicher: UserDefaults, gesperrt: Bool) -> AppSperre {
        let sperre = AppSperre(speicher: speicher, entsperrer: TestEntsperrer(gesperrt ? [.abgebrochen] : []))
        sperre.eingeschaltet = gesperrt
        return sperre
    }
}

/// Zustand der Sperre in einem Fenster.
@MainActor @Observable
final class SperrZustand {
    let sperre: AppSperre
    let appName: String
    private(set) var gesperrt: Bool
    /// Verdeckt den Inhalt in der App-Übersicht, ohne zu sperren.
    private(set) var verdeckt = false
    private(set) var prueft = false
    /// Nach dem Sperren fragt die App einmal von selbst, danach nur noch auf Knopfdruck.
    private var fragtVonSelbst = true

    init(sperre: AppSperre, appName: String) {
        self.sperre = sperre
        self.appName = appName
        gesperrt = sperre.eingeschaltet
    }

    var sichtbar: Bool { gesperrt || verdeckt }

    func sperren() {
        guard sperre.eingeschaltet, !gesperrt else { return }
        gesperrt = true
        fragtVonSelbst = true
    }

    func verdecken() { verdeckt = sperre.eingeschaltet }

    func imVordergrund() async {
        verdeckt = false
        guard gesperrt, fragtVonSelbst else { return }
        await entsperren()
    }

    func entsperren() async {
        guard gesperrt, !prueft else { return }
        prueft = true
        fragtVonSelbst = false
        // Ohne Gerätecode ist das Gerät selbst offen; die App bliebe sonst für immer zu.
        if await sperre.entsperrer.entsperren(grund: "\(appName) entsperren") != .abgebrochen { gesperrt = false }
        prueft = false
    }
}

struct SperrAnsicht: View {
    let app: AppKennung
    let zustand: SperrZustand

    var body: some View {
        let thema = LifeTheme.fuer(app.nummer)
        VStack(spacing: 20) {
            Image(systemName: thema.symbol)
                .font(.largeTitle)
                .foregroundStyle(.white)
                .frame(width: LifeMass.symbolGroesseGross, height: LifeMass.symbolGroesseGross)
                .background(thema.farbe.gradient, in: .rect(cornerRadius: LifeMass.symbolRadius, style: .continuous))
                .accessibilityHidden(true)
            if zustand.gesperrt {
                Text("\(app.name) ist gesperrt")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("gesperrt")
                Button("Entsperren", systemImage: "lock.open") { Task { await zustand.entsperren() } }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(zustand.prueft)
                    .accessibilityIdentifier("entsperren")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        .lifeAkzent(thema.farbe)
    }
}

extension View {
    /// Sperrt die App beim Start und nach jedem Verlassen, wenn der Nutzer das eingeschaltet hat.
    public func lifeSperre(_ sperre: AppSperre, app: AppKennung) -> some View {
        modifier(SperrModifier(app: app, sperre: sperre))
    }
}

private struct SperrModifier: ViewModifier {
    let app: AppKennung
    @State private var zustand: SperrZustand
    @Environment(\.scenePhase) private var phase
    #if os(iOS)
    @State private var vorhang = Vorhang()
    #endif

    init(app: AppKennung, sperre: AppSperre) {
        self.app = app
        _zustand = State(initialValue: SperrZustand(sperre: sperre, appName: app.name))
    }

    func body(content: Content) -> some View {
        inhalt(content)
            .onChange(of: phase, initial: true) {
                switch phase {
                case .active: Task { await zustand.imVordergrund() }
                case .inactive:
                    #if os(iOS)
                    zustand.verdecken()
                    #endif
                case .background: zustand.sperren()
                @unknown default: break
                }
                #if os(iOS)
                vorhang.anpassen(zustand.sichtbar)      // sofort, bevor iOS das Bild für die App-Übersicht macht
                #endif
            }
    }

    @ViewBuilder private func inhalt(_ content: Content) -> some View {
        #if os(iOS)
        content
            .accessibilityHidden(zustand.sichtbar)
            .overlay { if zustand.sichtbar { Rectangle().fill(.background).ignoresSafeArea() } }
            .background {
                SzenenGreifer { szene in
                    vorhang.einrichten(szene, inhalt: SperrAnsicht(app: app, zustand: zustand))
                    vorhang.anpassen(zustand.sichtbar)
                }
            }
            .onChange(of: zustand.sichtbar) { vorhang.anpassen(zustand.sichtbar) }
        #else
        if zustand.gesperrt { SperrAnsicht(app: app, zustand: zustand) } else { content }
        #endif
    }
}

#if os(iOS)
/// Eigenes Fenster über der App, damit auch offene Eingabefenster und Hinweise verdeckt sind.
@MainActor
private final class Vorhang {
    private var fenster: UIWindow?
    private weak var vorher: UIWindow?

    func einrichten(_ szene: UIWindowScene, inhalt: SperrAnsicht) {
        guard fenster?.windowScene !== szene else { return }
        let neu = UIWindow(windowScene: szene)
        neu.windowLevel = .alert + 1
        neu.rootViewController = UIHostingController(rootView: inhalt)
        neu.rootViewController?.view.accessibilityViewIsModal = true
        neu.isHidden = true
        fenster = neu
    }

    func anpassen(_ sichtbar: Bool) {
        guard let fenster, fenster.isHidden == sichtbar else { return }
        if sichtbar {
            vorher = fenster.windowScene?.keyWindow
            vorher?.endEditing(true)
            fenster.makeKeyAndVisible()
        } else {
            fenster.isHidden = true
            vorher?.makeKey()
        }
    }
}

private struct SzenenGreifer: UIViewRepresentable {
    let gefunden: @MainActor (UIWindowScene) -> Void

    final class Ansicht: UIView {
        var gefunden: (@MainActor (UIWindowScene) -> Void)?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let szene = window?.windowScene { gefunden?(szene) }
        }
    }

    func makeUIView(context: Context) -> Ansicht {
        let ansicht = Ansicht()
        ansicht.isUserInteractionEnabled = false
        ansicht.gefunden = gefunden
        return ansicht
    }

    func updateUIView(_ uiView: Ansicht, context: Context) { uiView.gefunden = gefunden }
}
#endif

/// Schalter in den Einstellungen. Ein- und Ausschalten verlangt die Prüfung durch das Gerät.
struct SperrAbschnitt: View {
    let sperre: AppSperre
    let appName: String
    @State private var an = false
    @State private var prueft = false
    @State private var ohneCode = false

    var body: some View {
        Section {
            Toggle("App mit \(sperre.entsperrer.verfahren) sperren", isOn: Binding(get: { an }, set: umschalten))
                .disabled(prueft)
                .accessibilityIdentifier("sperre-schalter")
            if ohneCode {
                LifeNotice(.warnung, "Kein Gerätecode festgelegt",
                           nebentext: "Lege zuerst in den Systemeinstellungen einen Code fest, dann lässt sich die App sperren.")
            }
        } header: {
            Text("Sperre")
        } footer: {
            Text("Die App fragt beim Öffnen und nach jedem Verlassen. Der Gerätecode geht immer als Ersatz. Mitteilungen, Widgets und Kurzbefehle sind nicht gesperrt.")
        }
        .onAppear { an = sperre.eingeschaltet }
    }

    private func umschalten(_ neu: Bool) {
        prueft = true
        Task {
            let ergebnis = await sperre.entsperrer.entsperren(grund: neu ? "Sperre für \(appName) einschalten" : "Sperre für \(appName) ausschalten")
            ohneCode = ergebnis == .ohneCode && neu
            if ergebnis == .offen || (ergebnis == .ohneCode && !neu) {
                sperre.eingeschaltet = neu
                an = neu
            }
            prueft = false
        }
    }
}
