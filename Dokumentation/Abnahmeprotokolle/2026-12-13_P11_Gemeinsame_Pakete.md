# Abnahme: Phase P11 Gemeinsame Pakete umsetzen

- Datum: 13.12.2026
- Entscheidung: A – Phase abgenommen (eine Abnahme am Ende, D067)
- Ergebnis Pakete: LifeTime (deutsche Zeitangaben), LifeDesign (Farben, Symbole, Bausteine), LifeConnect-Kern (App-Kennung, Sprungziele, Austauschablage), LifeNotify (lokale Mitteilungen, nur einmal, Ein/Aus, Sicherungs-Erinnerung), LifeBackup (verschlüsselte Sicherungsdatei mit Passwort), LifeSettings (gemeinsamer Einstellungen-Block).
- Ergebnis Mein Wetter: Mitteilung bei neuer DWD-Warnung (beim Öffnen und mit Apples Hintergrundaktualisierung), Sicherungs-Erinnerung nach 30 Tagen, Orte sichern und wiederherstellen, Einstellungen aus dem Grundblock, Wetter-Kurzinfo und Warnungen für Mein Leben (wirksam erst mit Austauschablage).
- Ergebnis Mein Leben: Kacheln und App-Symbole aus LifeDesign, Wetter-Kachel liest die Austauschablage (ohne bezahltes Konto Hinweis), Einstellungen aus dem Grundblock.
- Prüfung: `./Scripts/pruefen.sh` auf dem MacBook am 13.12.2026 – 16 von 16 Schritten grün (Pakete 44 Tests; Mein Wetter 32 Logik- und 2 Oberflächen-Tests; Mein Leben 5 Logik- und 3 Oberflächen-Tests). Bildschirmfotos `Dokumentation/Konzepte/Prototyp/P11_*.png`.
- Wichtige Entscheidungen: D067–D075. Die als Vorschlag markierten Punkte gelten mit der Abnahme als bestätigt.
- Nicht im Simulator geprüft: Erlaubnis-Abfrage für Mitteilungen, Hintergrundaktualisierung, „Sichern unter“ mit echter Datei (Logik dazu automatisch getestet).
- Offen: O16 (Austauschablage, iCloud, „Alle Apps sichern“ brauchen das bezahlte Konto), Oberflächen-Tests auf dem Mac, Sichtprüfung iPad und Mac (P12), O14, O19, O20, O21.
- Nächster Schritt nach Abnahme: P12 Plattformintegration (beginnt erst nach ausdrücklicher Freigabe).
