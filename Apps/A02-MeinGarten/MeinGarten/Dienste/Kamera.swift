// Mein Garten – Kamera auf iPhone und iPad, Etappe MG6. Das Foto bleibt in der App und kommt nicht in die Fotos-App.

import AVFoundation
import LifeConnect
import SwiftUI

@MainActor
enum Kamera {
    /// Auf dem Mac wählt man Fotos aus; im Simulator gibt es keine Kamera.
    static var vorhanden: Bool {
        #if os(iOS)
        UIImagePickerController.isSourceTypeAvailable(.camera)
        #else
        false
        #endif
    }

    static var freigabe: Freigabe {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .erteilt
        case .notDetermined: .nichtGefragt
        default: .abgelehnt
        }
    }

    static func anfragen() async -> Freigabe {
        if freigabe == .nichtGefragt { _ = await AVCaptureDevice.requestAccess(for: .video) }
        return freigabe
    }
}

#if os(iOS)
struct KameraAnsicht: UIViewControllerRepresentable {
    let aufgenommen: (Data) -> Void
    @Environment(\.dismiss) private var schliessen

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let kamera = UIImagePickerController()
        kamera.sourceType = .camera
        kamera.delegate = context.coordinator
        return kamera
    }

    func updateUIViewController(_ kamera: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Empfaenger { Empfaenger(ansicht: self) }

    final class Empfaenger: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let ansicht: KameraAnsicht
        init(ansicht: KameraAnsicht) { self.ansicht = ansicht }

        func imagePickerController(_ kamera: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let daten = (info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.95) { ansicht.aufgenommen(daten) }
            ansicht.schliessen()
        }

        func imagePickerControllerDidCancel(_ kamera: UIImagePickerController) { ansicht.schliessen() }
    }
}
#endif
