// Mein Garten – Gärten, ihre Bereiche und eigene Beetvorlagen (Modulkonzept M02.01 und M02.03), Etappe MG4.
// Kataloge stehen als Text in der Datenbank, mehrere Werte mit Komma getrennt. Unbekannte Größen bleiben leer, nie 0.

import Foundation
import SwiftData

@Model
final class Garten {
    var kennung: UUID = UUID()
    var name: String = ""
    /// GartenArt, mehrere möglich.
    var arten: String = ""
    /// Größe in m², von Hand eingetragen.
    var groesse: Double?
    var adresse: String = ""
    /// BeetLage als Text; `nil` = keine Angabe.
    var licht: String?
    /// Himmelsrichtung als Text; `nil` = keine Angabe.
    var ausrichtung: String?
    var mikroklima: String = ""
    var zugang: String = ""
    /// Name des Ortes in Mein Wetter; `nil` = nicht zugeordnet.
    var wetterort: String?
    var notiz: String = ""
    var favorit: Bool = false
    /// Gesetzt, solange der Garten im Archiv liegt.
    var archiviertAm: Date?
    var angelegtAm: Date = Date.now
    /// Gartenplan (MG10) in Metern; `nil` = noch kein Plan.
    var planBreite: Double?
    var planTiefe: Double?
    /// Richtung des Nordpfeils in Grad, im Uhrzeigersinn ab oben.
    var planNord: Double = 0
    /// [Planebene] als JSON; `nil` = mitgelieferte Ebenen.
    var planEbenen: Data?
    @Relationship(deleteRule: .cascade, inverse: \Planobjekt.garten) var planobjekte: [Planobjekt]?
    @Relationship(deleteRule: .nullify, inverse: \Gartenbereich.garten) var bereiche: [Gartenbereich]?
    @Relationship(deleteRule: .nullify, inverse: \Beet.garten) var beete: [Beet]?
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.garten) var arbeiten: [Gartenarbeit]?
    @Relationship(deleteRule: .nullify, inverse: \Wassereintrag.garten) var regen: [Wassereintrag]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var gartenArten: [GartenArt] { GartenArt.aus(arten) }
    var lichtLage: BeetLage? { licht.flatMap(BeetLage.init(rawValue:)) }
    var himmelsrichtung: Himmelsrichtung? { ausrichtung.flatMap(Himmelsrichtung.init(rawValue:)) }
    var archiviert: Bool { archiviertAm != nil }
    /// Beete, die nicht im Archiv liegen.
    var aktiveBeete: [Beet] { (beete ?? []).filter { $0.archiviertAm == nil }.nachFavorit() }
    var obersteBereiche: [Gartenbereich] { (bereiche ?? []).filter { $0.eltern == nil }.nachName() }

    /// z. B. „Hausgarten, Ziergarten · 450 m²“; leer ohne Angaben.
    var beschreibung: String {
        [gartenArten.isEmpty ? nil : gartenArten.map(\.bezeichnung).joined(separator: ", "),
         groesse.map { "\(Zahleneingabe.text($0)) m²" }].compactMap(\.self).joined(separator: " · ")
    }
}

/// Teil eines Gartens, z. B. „Rasen hinten“. Bereiche dürfen ineinander liegen.
/// „Bereich“ allein heißt in der App schon der Reiter der Tab-Leiste.
@Model
final class Gartenbereich {
    var kennung: UUID = UUID()
    var name: String = ""
    /// BereichsArt als Text.
    var art: String = BereichsArt.sonstiges.rawValue
    var groesse: Double?
    var licht: String?
    var notiz: String = ""
    var angelegtAm: Date = Date.now
    var garten: Garten?
    var eltern: Gartenbereich?
    @Relationship(deleteRule: .nullify, inverse: \Gartenbereich.eltern) var unterbereiche: [Gartenbereich]?
    @Relationship(deleteRule: .nullify, inverse: \Beet.bereich) var beete: [Beet]?
    @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.bereich) var arbeiten: [Gartenarbeit]?

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }

    var bereichsArt: BereichsArt { BereichsArt(rawValue: art) ?? .sonstiges }
    var lichtLage: BeetLage? { licht.flatMap(BeetLage.init(rawValue:)) }
    var aktiveBeete: [Beet] { (beete ?? []).filter { $0.archiviertAm == nil }.nachFavorit() }

    var beschreibung: String {
        [bereichsArt.bezeichnung, groesse.map { "\(Zahleneingabe.text($0)) m²" }, lichtLage?.bezeichnung]
            .compactMap(\.self).joined(separator: " · ")
    }

    /// Dieser Bereich und alles, was darin liegt. Ein Bereich darf nie in einem davon liegen.
    var mitNachfahren: Set<UUID> {
        var gefunden: Set<UUID> = []
        var offen = [self]
        while let bereich = offen.popLast() {
            if gefunden.insert(bereich.kennung).inserted { offen += bereich.unterbereiche ?? [] }
        }
        return gefunden
    }
}

/// Eigene Vorlage für neue Beete.
@Model
final class Beetvorlage {
    var kennung: UUID = UUID()
    var name: String = ""
    var typen: String = ""
    var groesse: Double?
    var lage: String?
    var ziel: String = ""
    var zugang: String = ""
    var hoehe: Double?
    var notiz: String = ""
    var angelegtAm: Date = Date.now

    init(kennung: UUID = UUID(), angelegtAm: Date = .now) {
        self.kennung = kennung
        self.angelegtAm = angelegtAm
    }
}

// MARK: - Sortierung

extension [Garten] {
    /// Favoriten zuerst, dann nach Namen.
    func nachFavorit() -> [Garten] { sorted { vorher($0.favorit, $0.name, $1.favorit, $1.name) } }
}

extension [Beet] {
    func nachFavorit() -> [Beet] { sorted { vorher($0.favorit, $0.name, $1.favorit, $1.name) } }
}

extension [Gartenbereich] {
    func nachName() -> [Gartenbereich] { sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } }

    /// Alle Bereiche als Baum: erst der Bereich, dann eingerückt, was darin liegt.
    func alsBaum() -> [(bereich: Gartenbereich, tiefe: Int)] {
        func zweig(_ bereich: Gartenbereich, _ tiefe: Int) -> [(bereich: Gartenbereich, tiefe: Int)] {
            [(bereich, tiefe)] + (bereich.unterbereiche ?? []).nachName().flatMap { zweig($0, tiefe + 1) }
        }
        return nachName().flatMap { zweig($0, 0) }
    }
}

private func vorher(_ favoritA: Bool, _ nameA: String, _ favoritB: Bool, _ nameB: String) -> Bool {
    favoritA != favoritB ? favoritA : nameA.localizedStandardCompare(nameB) == .orderedAscending
}

// MARK: - Kataloge

/// Katalog, aus dem mehrere Werte zugleich gelten können.
protocol Mehrfachauswahl: CaseIterable, Identifiable, Hashable, RawRepresentable where RawValue == String {
    var bezeichnung: String { get }
}

extension Mehrfachauswahl {
    var id: String { rawValue }

    /// Unbekannte Werte fallen weg; die Reihenfolge ist die des Katalogs.
    static func aus(_ text: String) -> [Self] {
        let werte = Set(text.split(separator: ",").map(String.init))
        return allCases.filter { werte.contains($0.rawValue) }
    }

    static func text(_ auswahl: Set<Self>) -> String {
        allCases.filter(auswahl.contains).map(\.rawValue).joined(separator: ",")
    }
}

/// Gartenarten GG-T01 bis GG-T16. „Schrebergarten“ ist nur ein Suchwort für Kleingarten.
enum GartenArt: String, Mehrfachauswahl, Sendable {
    case hausgarten, kleingarten, gemeinschaftsgarten, balkon, terrasse, innenhof, dachgarten, gemuesegarten,
         ziergarten, obstgarten, naturgarten, schattengarten, gewaechshaus, pachtflaeche, individuell

    var bezeichnung: String {
        switch self {
        case .hausgarten: "Hausgarten"
        case .kleingarten: "Kleingarten"
        case .gemeinschaftsgarten: "Gemeinschaftsgarten"
        case .balkon: "Balkon"
        case .terrasse: "Terrasse"
        case .innenhof: "Innenhof"
        case .dachgarten: "Dachgarten"
        case .gemuesegarten: "Gemüsegarten"
        case .ziergarten: "Ziergarten"
        case .obstgarten: "Obstgarten"
        case .naturgarten: "Naturgarten"
        case .schattengarten: "Schattengarten"
        case .gewaechshaus: "Gewächshausstandort"
        case .pachtflaeche: "Pachtfläche"
        case .individuell: "Individuell"
        }
    }

    var suchwoerter: [String] { self == .kleingarten ? [bezeichnung, "Schrebergarten"] : [bezeichnung] }
}

/// Bereichsarten GG-K01 bis GG-K24.
enum BereichsArt: String, CaseIterable, Identifiable, Sendable {
    case gemuese, stauden, schatten, sonne, obst, kraeuter, rasen, wiese, hecke, gehoelz, gewaechshaus, fruehbeet,
         hochbeet, kompost, wasserstelle, teich, wege, sitzplatz, terrasse, geraete, lager, wildnis, eingang, sonstiges

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .gemuese: "Gemüsebereich"
        case .stauden: "Staudenbereich"
        case .schatten: "Schattenbereich"
        case .sonne: "Sonnenbereich"
        case .obst: "Obstbereich"
        case .kraeuter: "Kräuterbereich"
        case .rasen: "Rasen"
        case .wiese: "Wiese"
        case .hecke: "Hecke"
        case .gehoelz: "Gehölzbereich"
        case .gewaechshaus: "Gewächshaus"
        case .fruehbeet: "Frühbeet"
        case .hochbeet: "Hochbeetbereich"
        case .kompost: "Kompost"
        case .wasserstelle: "Wasserstelle"
        case .teich: "Teich"
        case .wege: "Wege"
        case .sitzplatz: "Sitzplatz"
        case .terrasse: "Terrasse"
        case .geraete: "Gerätebereich"
        case .lager: "Lager"
        case .wildnis: "Wildnisbereich"
        case .eingang: "Eingang"
        case .sonstiges: "Sonstiges"
        }
    }

    /// Licht überlagert andere Nutzungen; solche Bereiche zählen in keiner Flächensumme.
    var ueberlagert: Bool { self == .schatten || self == .sonne }
}

enum Himmelsrichtung: String, CaseIterable, Identifiable, Sendable {
    case nord, nordost, ost, suedost, sued, suedwest, west, nordwest

    var id: String { rawValue }

    var bezeichnung: String {
        switch self {
        case .nord: "Nord"
        case .nordost: "Nordost"
        case .ost: "Ost"
        case .suedost: "Südost"
        case .sued: "Süd"
        case .suedwest: "Südwest"
        case .west: "West"
        case .nordwest: "Nordwest"
        }
    }
}
