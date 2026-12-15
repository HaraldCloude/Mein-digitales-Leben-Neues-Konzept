# Abnahmeprotokoll – Mein Wetter, Etappe W13: Polarlicht

- Datum: 15.12.2026
- Grundlage: Wunsch des Auftraggebers, Festlegungen D115
- Status: **abgenommen am 15.12.2026**

## Umfang
- Neue Kachel „Polarlicht“, nur bei Orten nördlich des 60. Breitengrads
- Aussicht gering, mittel oder gut für drei Nächte, mit bester Zeit, Kp-Wert und Bewölkung; bei geringer Aussicht mit Grund (zu hell, zu viele Wolken, zu wenig Aktivität)
- Ist es am Ort dunkel: Stärke für etwa die nächste Stunde
- Quelle NOAA, in den Einstellungen abschaltbar; der Ort wird nicht gesendet

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: **23 von 23 Schritten grün** (15.12.2026, Xcode 27.3).
- Neu geprüft: Lesen echter NOAA-Antworten, Sonnenhöhe, magnetische Breite, Wolkenlücke, Mitternachtssonne, Wechsel nach Mitternacht und am Morgen, fehlende Werte, veraltete Karte.
- Beide Dateien einmal echt über den Code der App abgerufen.
- Bilder von iPhone (auch mit sehr großer Schrift) und iPad angesehen (`Dokumentation/Konzepte/Prototyp/W13_Polarlicht_iPhone.png`, `W13_Polarlicht_iPad.png`). Die Werte darauf sind erfunden.

## Hinweise
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, Vergleich mit tatsächlich gesehenem Polarlicht.
- Die Aussicht ist eine grobe Schätzung. Die Grenzen für Dunkelheit und Bewölkung hat Claude festgelegt.
- Keine Mitteilung bei guter Aussicht.

## Entscheidung
**A, abgenommen** durch den Auftraggeber am 15.12.2026.
