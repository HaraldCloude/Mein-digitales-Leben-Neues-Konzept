# Abnahmeprotokoll – Mein Garten, Etappe MG8: Gemüse anbauen

- Datum: 16.12.2026
- Grundlage: Umsetzungsplan (D107), Modulkonzept M02.05, Entscheidungen D121 und D122
- Status: **Abnahme offen**

## Umfang
- „Gemüse anbauen“ im Bereich „Garten“ mit Kalender, Plan und Anzucht
- Fruchtfolge über vier Jahre und Nachbarn je Beet; Hinweise beim Eintragen, die nichts verhindern
- Anzucht mit Keimquote, Pikieren, Verlusten, Saatgut aus dem Gartenbestand und Auspflanzen
- Steckbriefe mit Anbauzeiten, Anbaupause und Mischkultur samt Quellen; eigene Angaben gehen vor
- Einlesen von Steckbriefen aus mehreren Dateien (Markdown, Pflanzennotizen aus Obsidian, Text, PDF)
- Sicherung (Datenversion 6, ältere bleiben lesbar) und „Alle Daten löschen“ erweitert

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 22 von 23 Schritten grün; der letzte (Mein Wetter, iPad) wurde von außen unterbrochen und danach einzeln wiederholt: grün (16.12.2026)
- 115 Logik-Tests, darunter Daten und Sicherungen aus MG7 (nachgebauter alter Stand)
- Neue Abläufe auf iPhone und iPad im Simulator, dazu Apples Prüfung der Bedienungshilfen; iPhone mit sehr großer Schrift
- Sechs Pflanzennotizen des Auftraggebers auf dem Mac eingelesen und mit dem Original verglichen; sie liegen nicht im Repository
- Bilder angesehen: `Dokumentation/Konzepte/Prototyp/MG8_Kalender_Fruchtfolge_iPhone.png`, `MG8_Anzucht_iPhone.png` (Daten erfunden)

## Hinweise
- Anbauzeiten fehlen bei 14 von 35 Gemüsearten, z. B. Möhre und Gartenbohne; sie lassen sich selbst eintragen.
- Mischkultur beruht meist auf Überlieferung; die App sagt das.
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, Einlesen echter PDF-Dateien, die Dateiauswahl des Systems.
- Noch nicht enthalten: Gewächshaus, Düngung, Ernteprognose, Erinnerungen aus dem Anbauplan.

## Entscheidung
Offen: A abnehmen, B ändern, C mehr Infos, D unterbrechen, E zurück zum letzten freigegebenen Stand.
