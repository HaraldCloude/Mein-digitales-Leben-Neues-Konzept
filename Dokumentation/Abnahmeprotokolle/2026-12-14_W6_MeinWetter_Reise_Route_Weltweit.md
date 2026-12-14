# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W6: Reise- und Routenwetter, Orte weltweit

- Datum: 14.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereich 6, Antworten R1 und O19; Entscheidung D095
- Quellen: Apple Karten für die Routenberechnung von Harald freigegeben („apple karten freigegeben“); Open-Meteo seit W2 freigegeben
- Status: **abgenommen** (Entscheidung A von Harald, 15.12.2026)

## Umfang
- Reisewetter (unter „Orte“, Koffer-Symbol): Reiseziel weltweit, Zeitraum bis 60 Tage. Bis 16 Tage im Voraus Vorhersage, danach Durchschnitt derselben Tage der letzten drei Jahre, deutlich gekennzeichnet. Letztes Ziel bleibt auf dem Gerät.
- Routenwetter: Start, Ziel, Auto, Fahrrad oder zu Fuß, Abfahrt bis 8 Tage voraus. Karte der Strecke mit Wettersymbolen, Liste der Punkte mit Ankunftszeit, Temperatur, Regen und Wind; Hinweise auf Regen, Glätte und starke Böen.
- Orte ohne nahe DWD-Station: Wetter von Open-Meteo. Amtliche Warnungen gibt es weiterhin nur für Deutschland.
- Zwei neue Schalter unter „Zusätzliche Datenquellen“.

## Prüfungen (tatsächlich ausgeführt)
- LifeConnect: 47 Tests grün (5 neu). Mein Wetter Logik-Tests grün (5 neu).
- Oberflächentest `testReisewetter` (Reise und Route) auf iPhone 18 Pro Max und iPad Pro 11 grün.
- `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (erster Lauf, 15.12.2026).
- Echte Antworten von Open-Meteo (Vorhersage, Archiv, Ort in der Sahara) einmal von Hand abgerufen und das Format geprüft.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/W6_*.png` (Beispieldaten).

## Hinweise
- In der App wurde nur mit Beispieldaten getestet; die Beispielroute ist eine gerade Linie. Eine echte Route von Apple Karten wurde nicht automatisch getestet.
- Ankunftszeiten ohne Pausen und Verkehr.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
