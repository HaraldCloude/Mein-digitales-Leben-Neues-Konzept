// Mein Wetter – gespeicherter Ort (eigene Daten, DATA_MODEL.md 3.1).
// Der aktuelle Standort ist kein gespeicherter Ort und wird nie gespeichert.

import Foundation
import LifeConnect
import SwiftData

@Model
final class Ort {
    @Attribute(.unique) var kennung: UUID
    var name: String
    /// Zusatz aus der Ortssuche zur Unterscheidung, z. B. „Brandenburg, Deutschland“.
    var zusatz: String?
    var breitengrad: Double
    var laengengrad: Double
    /// Genau ein Ort ist Wohnort.
    var istWohnort: Bool
    /// Position in der Liste „Orte“ und beim Wischen.
    var reihenfolge: Int
    /// DWD-Warngebiet (Gemeinde), einmal ermittelt (D042). `nil`: noch nicht ermittelt oder außerhalb Deutschlands.
    var warngebiet: Int?
    /// `true`, sobald feststeht, dass es für diesen Ort kein Warngebiet gibt (Ausland).
    var ohneWarngebiet: Bool
    var angelegtAm: Date
    /// Rolle des Ortes (OrtRolle), ab Mein Wetter 2.0. Freiwillig, deshalb ohne Umstellung älterer Daten.
    var rolle: String?
    /// Gewählte Teilregion des Pollenflug-Index (nur nötig, wo ein Bundesland mehrere hat), ab Mein Wetter 2.0.
    var pollenregion: Int?

    init(name: String, zusatz: String?, koordinate: Koordinate, istWohnort: Bool, reihenfolge: Int, angelegtAm: Date) {
        self.kennung = UUID()
        self.name = name
        self.zusatz = zusatz
        self.breitengrad = koordinate.breitengrad
        self.laengengrad = koordinate.laengengrad
        self.istWohnort = istWohnort
        self.reihenfolge = reihenfolge
        self.warngebiet = nil
        self.ohneWarngebiet = false
        self.angelegtAm = angelegtAm
    }

    var koordinate: Koordinate { Koordinate(breitengrad: breitengrad, laengengrad: laengengrad) }
}
