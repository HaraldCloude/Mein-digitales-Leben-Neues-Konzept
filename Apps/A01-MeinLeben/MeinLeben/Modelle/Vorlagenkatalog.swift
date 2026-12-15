// Mein Leben – die 48 mitgelieferten Aufgabenvorlagen aus M01.03, Abschnitt 9. Sie geben nur Titel und Kategorie vor.

struct Katalogvorlage: Identifiable, Hashable, Sendable {
    var titel: String
    var kategorie: Aufgabenkategorie
    var id: String { titel }
}

enum Vorlagenkatalog {
    static let gruppen: [(kategorie: Aufgabenkategorie, vorlagen: [Katalogvorlage])] = [
        gruppe(.organisation, "Tagesplanung durchführen", "Wochenrückblick erstellen", "Persönliches Ziel überprüfen"),
        gruppe(.garten, "Pflanzen auf Frostschutz prüfen", "Aussaat vorbereiten", "Ernte kontrollieren"),
        gruppe(.gesundheit, "Vorsorgetermin vorbereiten", "Messwert erfassen", "Medikamentenplan überprüfen"),
        gruppe(.sport, "Training durchführen", "Trainingsplan überprüfen", "Sportausrüstung kontrollieren"),
        gruppe(.kueche, "Fermentation kontrollieren", "Wochenmenü planen", "Lebensmittelhaltbarkeit prüfen"),
        gruppe(.einkauf, "Einkaufsliste abarbeiten", "Lieferung kontrollieren", "Retoure vorbereiten"),
        gruppe(.finanzen, "Fällige Zahlung prüfen", "Vertragsfrist kontrollieren", "Monatsbudget auswerten"),
        gruppe(.reisen, "Reiseunterlagen prüfen", "Packliste abarbeiten", "Buchungsfrist kontrollieren"),
        gruppe(.freizeit, "Veranstaltung auswählen", "Ticketreservierung prüfen", "Ausflug vorbereiten"),
        gruppe(.wetter, "Unwetterwarnung prüfen", "Geeignetes Wetterfenster suchen", "Wetterstation kontrollieren"),
        gruppe(.wissen, "Englisch lernen", "Lernkarten wiederholen", "Recherche fortsetzen"),
        gruppe(.nachrichten, "Morgenbriefing lesen", "Gespeicherten Artikel lesen", "Nachrichtenquellen überprüfen"),
        gruppe(.haushalt, "Haushaltsgerät warten", "Reinigung durchführen", "Verbrauchsmaterial kontrollieren"),
        gruppe(.fotos, "Fotos importieren", "Bilder bearbeiten", "Fotoarchiv sichern"),
        gruppe(.technik, "Softwareupdates prüfen", "Datensicherung kontrollieren", "Gerätewartung durchführen"),
        gruppe(.projekte, "Arbeitspaket bearbeiten", "Meilenstein überprüfen", "Abnahme vorbereiten"),
    ]

    private static func gruppe(_ kategorie: Aufgabenkategorie, _ titel: String...) -> (Aufgabenkategorie, [Katalogvorlage]) {
        (kategorie, titel.map { Katalogvorlage(titel: $0, kategorie: kategorie) })
    }
}
