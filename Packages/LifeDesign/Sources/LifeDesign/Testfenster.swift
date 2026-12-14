// LifeDesign – festes Fenster für Oberflächen-Tests auf dem Mac (Phase P13, D085).
// Nur bei Start mit „-Oberflaechentest“: Das Fenster steht immer gleich groß mittig auf dem
// Hauptbildschirm und kommt nach vorn. So finden die Tests es auch bei mehreren Bildschirmen.

import SwiftUI

#if os(macOS)
import AppKit

private struct FensterGreifer: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let ansicht = NSView()
        DispatchQueue.main.async {
            guard let fenster = ansicht.window, let bildschirm = NSScreen.screens.first else { return }
            fenster.setFrameAutosaveName("")           // keine gespeicherte Lage aus früheren Läufen
            let flaeche = bildschirm.visibleFrame
            let groesse = NSSize(width: min(1000, flaeche.width - 40), height: min(720, flaeche.height - 40))
            fenster.setFrame(NSRect(x: flaeche.midX - groesse.width / 2, y: flaeche.midY - groesse.height / 2,
                                    width: groesse.width, height: groesse.height), display: true)
            NSApp.activate()
            fenster.makeKeyAndOrderFront(nil)
        }
        return ansicht
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
#endif

extension View {
    /// Auf dem Mac bei Oberflächen-Tests: festes Fenster auf dem Hauptbildschirm. Sonst ohne Wirkung.
    public func lifeTestfenster(_ aktiv: Bool) -> some View {
        #if os(macOS)
        background { if aktiv { FensterGreifer() } }
        #else
        self
        #endif
    }
}
