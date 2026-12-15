# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W5: Regenradar, Warnkarte, Modellvergleich

- Datum: 14.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereiche 3 und 4; Entscheidung D094
- Quellen: Bright Sky Radar und DWD-Kartendienst von Harald freigegeben („alle freigegeben“); Open-Meteo seit W2 freigegeben
- Status: **abgenommen** (Entscheidung A von Harald, 14.12.2026)

## Umfang
- Kachel „Regenradar und Warnkarte“: „Kein Regen in den nächsten zwei Stunden“, „Es regnet gerade“ oder „Regen ab etwa …“ für den Ort.
- Karte (Apple Karten) mit Regenradar im Umkreis von 40 km, eine Stunde zurück und zwei Stunden voraus, abspielbar, mit Farbskala; amtliche Warngebiete des DWD als zuschaltbare Ebene.
- Kachel „Modellvergleich“: ICON, ECMWF, GFS, Météo-France für 7 Tage, Temperatur oder Regen, Einschätzung der Sicherheit für heute, morgen und die Tage danach.
- Drei neue Schalter unter „Zusätzliche Datenquellen“. Quellenvermerke nach DWD-Vorgabe (CC BY 4.0).

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (zweiter Lauf).
- Oberflächentests `testRegenradar` und erweitertes `testKachelnAnzeigenUndAnpassen` auf iPhone 18 Pro Max und iPad Pro 11 grün.
- Echte Antworten von Bright Sky Radar, Open-Meteo-Modellen und einer DWD-Warnkartenkachel einmal von Hand abgerufen und das Format geprüft.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/W5_MeinWetter_*.png` (Beispieldaten).

## Hinweise
- In der App wurde nur mit Beispieldaten getestet; die Warnkarte erscheint dort nicht (nur mit echten Daten).

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
