// Mein Garten – Zugang zu Pl@ntNet: eigener Schlüssel des Nutzers und Abruf, Etappe MG6 (D118).
// Der Schlüssel liegt nur im Apple-Schlüsselbund dieses Geräts, nie in Einstellungen, Sicherungen oder Meldungen.

import Foundation
import LifeAI
import LifeConnect
import Observation

@MainActor @Observable
final class Bestimmungszugang {
    private(set) var eingerichtet: Bool
    /// Nur in Oberflächen-Tests: gemalte Bilder statt der Fotoauswahl des Systems.
    let vorgabe: [Data]
    @ObservationIgnored private let dienst: any Pflanzenbestimmung
    @ObservationIgnored private let lesen: () -> String?
    @ObservationIgnored private let schreiben: (String?) -> Bool

    init(dienst: any Pflanzenbestimmung, vorgabe: [Data] = [], lesen: @escaping () -> String?, schreiben: @escaping (String?) -> Bool) {
        self.dienst = dienst
        self.vorgabe = vorgabe
        self.lesen = lesen
        self.schreiben = schreiben
        eingerichtet = lesen() != nil
    }

    static func echt() -> Bestimmungszugang {
        let fach = Schluesselfach(bereich: "io.github.haraldcloude.meingarten.pflanzenbestimmung", konto: "plantnet")
        return Bestimmungszugang(dienst: PlantNetBestimmung(), lesen: { fach.lesen() }, schreiben: { fach.setzen($0) })
    }

    /// `nil` entfernt den Schlüssel. Leerzeichen am Rand fallen weg, mitten im Schlüssel sind sie ein Zeichen für einen Kopierfehler.
    func setze(_ eingabe: String?) -> Bool {
        let schluessel = eingabe?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let schluessel, schluessel.isEmpty || schluessel.contains(where: \.isWhitespace) { return false }
        guard schreiben(schluessel) else { return false }
        eingerichtet = schluessel != nil
        return true
    }

    func bestimmen(_ fotos: [Data]) async throws(Bestimmungsfehler) -> Bestimmung {
        guard let schluessel = lesen() else {
            eingerichtet = false
            throw .schluesselAbgelehnt
        }
        return try await dienst.bestimmen(fotos, schluessel: schluessel)
    }
}

extension Bestimmungszugang {
    /// Ohne Internet und Schlüsselbund, mit erfundener Antwort.
    static func test() -> Bestimmungszugang {
        var gemerkt: String?
        return Bestimmungszugang(dienst: Testbestimmung(), vorgabe: [0.32, 0.22].compactMap(Beispielgarten.bild),
                                 lesen: { gemerkt }, schreiben: { gemerkt = $0; return true })
    }

    private struct Testbestimmung: Pflanzenbestimmung {
        func bestimmen(_ fotos: [Data], schluessel: String) async throws(Bestimmungsfehler) -> Bestimmung {
            if schluessel == "falsch" { throw .schluesselAbgelehnt }
            return Bestimmung(vorschlaege: [
                Bestimmungsvorschlag(botanisch: "Exemplum majus", namen: ["Musterkresse", "Große Musterkresse"], familie: "Brassicaceae", wahrscheinlichkeit: 0.81),
                Bestimmungsvorschlag(botanisch: "Digitalis purpurea", namen: ["Roter Fingerhut"], familie: "Plantaginaceae", wahrscheinlichkeit: 0.12),
                Bestimmungsvorschlag(botanisch: "Exemplum minus", namen: [], familie: "", wahrscheinlichkeit: 0.004),
            ], nochFrei: 498)
        }
    }
}

extension Bestimmungsfehler {
    var meldung: String {
        switch self {
        case .keineVerbindung: "Keine Verbindung zum Internet. Deine Fotos sind noch da, versuche es später noch einmal."
        case .schluesselAbgelehnt: "Pl@ntNet nimmt den Zugangsschlüssel nicht an. Entferne ihn und füge ihn neu ein."
        case .tageslimitErreicht: "Für heute sind alle kostenlosen Bestimmungen verbraucht. Nach Mitternacht (Weltzeit) geht es weiter."
        case .keinePflanze: "Auf den Fotos hat Pl@ntNet keine Pflanze erkannt. Versuche es näher dran, mit nur einer Pflanze im Bild."
        case .dienstGestoert: "Pl@ntNet antwortet gerade nicht richtig. Bitte versuche es später noch einmal."
        }
    }
}

extension Bestimmungsvorschlag {
    var anzeigename: String { namen.first ?? botanisch }

    /// Ganze Prozent; sehr kleine Werte nicht als „0 %“.
    var prozentText: String {
        let prozent = Int((wahrscheinlichkeit * 100).rounded())
        return prozent < 1 ? "unter 1 %" : "\(prozent) %"
    }

    private var herkunft: String { "Per Foto bestimmt mit Pl@ntNet (\(prozentText)): \(botanisch)" }

    /// - Parameter bekannt: Passender Steckbrief aus der Bibliothek.
    func pflanze(_ bekannt: Steckbrief?) -> PflanzeEntwurf {
        var e = PflanzeEntwurf()
        (e.name, e.steckbrief, e.notiz) = (bekannt?.name ?? anzeigename, bekannt?.id ?? "", herkunft)
        return e
    }

    func wunsch(_ bekannt: Steckbrief?) -> WunschEntwurf {
        var e = bekannt.map(WunschEntwurf.init) ?? WunschEntwurf()
        if bekannt == nil { e.name = anzeigename }
        e.notiz = herkunft
        return e
    }

    var steckbrief: Steckbrief {
        var s = Steckbrief(id: UUID().uuidString, name: anzeigename, botanisch: botanisch)
        s.familie = familie.isEmpty ? nil : familie
        s.weitereNamen = Array(namen.dropFirst())
        s.quelle = "Pl@ntNet, per Foto bestimmt"
        return s
    }
}
