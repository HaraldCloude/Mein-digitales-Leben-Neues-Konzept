# Abnahmeprotokoll – Mein Garten, Etappe MG1: Beete und Pflanzen

- Datum: 15.12.2026
- Grundlage: Konzept Mein Garten (D101)
- Status: **abgenommen** (Entscheidung A von Harald, 15.12.2026)

## Umfang
- Neue App für iPhone, iPad und Mac mit den Bereichen Beete, Pflanzen und Einstellungen.
- Beete und Pflanzen anlegen, ändern, löschen; Pflanzen suchen. Ein gelöschtes Beet lässt seine Pflanzen bestehen.
- Verschlüsselte Sicherung, Wiederherstellen, „Alle Daten löschen“.
- Nebenbei behoben: zu dunkle Schriftfarbe in allen Apps (D102).

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 21 von 23 Schritten grün. Nicht grün waren:
  - Mein Garten auf dem iPad: Der Ziffernblock verschluckte den ersten Tipp auf „Sichern“. In der App behoben.
  - Mein Wetter, Logik-Tests auf dem Mac: Testprogramm vor dem Start von außen beendet (Signal „term“), Ursache unbekannt.
- Danach einzeln wiederholt und grün: Mein Garten (iPad, iPhone, Mac-Logik-Tests) und Mein Wetter (Mac-Logik-Tests). Das ganze Skript lief nach der Korrektur nicht noch einmal; geändert wurde danach nur Mein Garten.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/MG1_*.png`.

## Hinweise
- Nicht auf echten Geräten geprüft. Die App-Kennung ist noch nicht bei Apple angemeldet.
- Auf dem Mac liefen nur die Logik-Tests; die Oberfläche wurde dort nicht angesehen.
- Erinnerungen, auch an die Sicherung, kommen mit MG2.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
