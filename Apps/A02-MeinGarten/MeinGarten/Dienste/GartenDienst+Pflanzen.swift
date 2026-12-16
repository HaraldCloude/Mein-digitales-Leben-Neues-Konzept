// Mein Garten – Bestand, Fotos, Wunschliste und eigene Steckbriefe, Etappe MG5.

import Foundation
import SwiftData

extension GartenDienst {
    func wuensche() throws -> [Pflanzenwunsch] {
        try kontext.fetch(FetchDescriptor<Pflanzenwunsch>(sortBy: [SortDescriptor(\.dringlichkeit), SortDescriptor(\.name)]))
    }
    func eigeneSteckbriefe() throws -> [EigenerSteckbrief] {
        try kontext.fetch(FetchDescriptor<EigenerSteckbrief>(sortBy: [SortDescriptor(\.angelegtAm)]))
    }

    // MARK: Bestand

    /// Ohne zu speichern.
    func eintragen(_ art: Bewegungsart, menge: Int, bei pflanze: Pflanze, datum: Date = .now, notiz: String = "") {
        let bewegung = Bestandsbewegung()
        kontext.insert(bewegung)
        (bewegung.art, bewegung.menge, bewegung.datum, bewegung.notiz) = (art.rawValue, menge, datum, notiz)
        bewegung.pflanze = pflanze
    }

    enum Bestandsfehler: Error { case ungueltigeMenge }

    /// Geht die letzte Pflanze ab, gilt sie als abgeerntet oder entfernt; kommt wieder eine dazu, ist sie aktiv.
    func buchen(_ entwurf: BewegungEntwurf, bei pflanze: Pflanze) throws {
        guard let menge = entwurf.aenderung(bestand: pflanze.anzahl) else { throw Bestandsfehler.ungueltigeMenge }
        try speichernd {
            eintragen(entwurf.art, menge: menge, bei: pflanze, datum: entwurf.datum,
                      notiz: entwurf.notiz.trimmingCharacters(in: .whitespacesAndNewlines))
            pflanze.anzahl += menge
            if pflanze.anzahl == 0 {
                pflanze.status = (entwurf.art == .geerntet ? PflanzenStatus.abgeerntet : .entfernt).rawValue
            } else if entwurf.zugang {
                pflanze.status = PflanzenStatus.aktiv.rawValue
            }
        }
    }

    /// Nur der neueste Eintrag lässt sich zurücknehmen; so stimmt die Rechnung immer.
    func zuruecknehmen(_ bewegung: Bestandsbewegung) throws {
        guard let pflanze = bewegung.pflanze, pflanze.verlauf.first?.kennung == bewegung.kennung, pflanze.anzahl >= bewegung.menge else { return }
        try speichernd {
            if pflanze.anzahl == 0 { pflanze.status = PflanzenStatus.aktiv.rawValue }
            pflanze.anzahl -= bewegung.menge
            if pflanze.anzahl == 0 { pflanze.status = PflanzenStatus.entfernt.rawValue }
            bewegung.pflanze = nil
            kontext.delete(bewegung)
        }
    }

    // MARK: Fotos

    func fotosHinzufuegen(_ fotos: [Fotowerkzeug.Foto], zu pflanze: Pflanze) throws {
        try speichernd {
            for foto in fotos {
                let neu = Pflanzenfoto(aufgenommenAm: foto.aufgenommenAm ?? .now, bild: foto.daten)
                kontext.insert(neu)
                neu.pflanze = pflanze
            }
        }
    }

    func loeschen(_ foto: Pflanzenfoto) throws {
        try speichernd {
            (foto.pflanze, foto.ernte) = (nil, nil)
            kontext.delete(foto)
        }
    }

    // MARK: Wunschliste

    @discardableResult
    func sichern(_ entwurf: WunschEntwurf, in vorhanden: Pflanzenwunsch? = nil) throws -> Pflanzenwunsch {
        try speichernd {
            let wunsch = vorhanden ?? Pflanzenwunsch()
            if vorhanden == nil { kontext.insert(wunsch) }
            entwurf.uebertragen(auf: wunsch)
            return wunsch
        }
    }

    func loeschen(_ wunsch: Pflanzenwunsch) throws { try speichernd { kontext.delete(wunsch) } }

    // MARK: Steckbriefe

    /// Ein vorhandener Steckbrief mit derselben Kennung wird ersetzt; ein mitgelieferter bekommt eine eigene Fassung.
    func sichern(_ steckbriefe: [Steckbrief]) throws {
        try speichernd {
            let vorhandene = try eigeneSteckbriefe()
            for s in steckbriefe {
                let daten = try JSONEncoder().encode(s)
                if let alt = vorhandene.first(where: { $0.schluessel == s.id }) { alt.daten = daten } else { kontext.insert(EigenerSteckbrief(s)) }
            }
        }
    }

    /// Löscht den eigenen Steckbrief; bei einer angepassten Fassung gilt wieder der mitgelieferte.
    func steckbriefLoeschen(_ id: String) throws {
        try speichernd {
            for s in try eigeneSteckbriefe() where s.schluessel == id { kontext.delete(s) }
        }
    }
}
