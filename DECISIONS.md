# Entscheidungen

| Nr. | Datum | Entscheidung | Begründung |
|---|---|---|---|
| D001 | 13.12.2026 | Monorepo mit `Apps/`, `Packages/`, `Dokumentation/`, `Tests/`, `Scripts/` | Vorgabe des Auftraggebers: gemeinsame Codebasis und gemeinsames Designsystem |
| D002 | 13.12.2026 | 16 Apps (A01–A16), A10 = Mein Wetter, A12 = Meine Nachrichten | Klärung durch den Auftraggeber |
| D003 | 13.12.2026 | App-Verzeichnisse nach Schema `Axx-Name` ohne Umlaute und Leerzeichen | Vermeidet Probleme mit Xcode, Git und Skripten |
| D004 | 13.12.2026 | P1–P16 sind Projektphasen und werden neu erstellt | Klärung durch den Auftraggeber |
| D005 | 13.12.2026 | Leere Verzeichnisse erhalten eine README.md | Git speichert keine leeren Ordner |
