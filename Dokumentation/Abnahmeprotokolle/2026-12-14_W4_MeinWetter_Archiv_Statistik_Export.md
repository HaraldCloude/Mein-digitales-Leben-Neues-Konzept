# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W4: Archiv, Statistik, Export

- Datum: 14.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereiche 9 und 11; Entscheidung D093
- Status: **abgenommen** (Entscheidung A von Harald, 14.12.2026)

## Umfang
- Eigenes Archiv je gespeichertem Ort (Tageswerte: Höchst, Tiefst, Mittel, Regen, Sonne, stärkste Böe), rückwirkend bis 1. Januar des Vorjahres, Quelle Bright Sky (DWD-Stationen). Keine neue Datenquelle.
- Kachel „Archiv und Statistik“ (dieser Monat bisher gegen das Vorjahr) und Archiv-Ansicht für Monat und Jahr mit Diagrammen und Kenntagen.
- Export: Archiv als CSV, Orte als JSON (unverschlüsselt, Hinweis in den Einstellungen).
- Sicherung enthält zusätzlich Kachel-Auswahl, Sport-Grenzwerte, eigene Schwellen und das Archiv; ältere Sicherungen bleiben lesbar.

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (zweiter Lauf; im ersten Lauf zwei Oberflächentests an die längeren Einstellungen angepasst).
- Neuer Oberflächentest `testArchivUndExport` auf iPhone 18 Pro Max und iPad Pro 11 grün.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/W4_MeinWetter_*.png` (Beispieldaten).

## Hinweise
- Im Simulator wurden nur Beispieldaten genutzt; das echte Füllen über Bright Sky wurde nicht gegen den Dienst getestet.
- Erstes Füllen: etwa 23 Abrufe je Ort.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
