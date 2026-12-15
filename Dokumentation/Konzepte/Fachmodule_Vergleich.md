# Vergleich: Modulkonzepte und fertige Apps

- Stand: 15.12.2026, **abgenommen am 15.12.2026**
- Auftrag: Konzepte aller 16 Fachmodule und der gemeinsamen Dienste ansehen, in die Planung übernehmen, mit den fertigen Apps vergleichen und anpassen (15.12.2026)
- Grundlage: `Developer/Planung/02_Fachmodule` (16 Module mit je 12 Teilen) und `Developer/Planung/03_Gemeinsame_Dienste` (D01 bis D20), Stand 11. und 12.12.2026. Alle Konzepte nennen sich selbst Entwurf.
- Die Konzepte bleiben außerhalb des Repositorys. Sie enthalten persönliche Vorgaben, und das Repository ist zurzeit öffentlich sichtbar (siehe Abschnitt 6).
- Verglichen wurde mit dem Programmcode, Stand Mein Garten MG4 (noch nicht abgenommen).

## 1. Welche Vorgabe gilt

Die Konzepte sind älter als die meisten Entscheidungen in DECISIONS.md. Deshalb gilt:

1. Die Modulkonzepte bestimmen Inhalt und Umfang der Apps.
2. Was der Auftraggeber seit dem 13.12.2026 selbst entschieden hat, bleibt gültig, auch wenn ein Konzept etwas anderes sagt (Abschnitt 5).
3. Ausnahme: Mein Leben darf nach M01 eigene Einträge verwalten (Abschnitt 2, D110).

## 2. Mein Leben (A01) und M01

Wichtigster Unterschied: Nach D009, D012, D017 und D018 zeigt Mein Leben nur an und öffnet andere Apps. M01 macht daraus eine App mit eigenen Aufgaben, Terminen, Zielen, Gewohnheiten und einem Tagebuch.

| Teil | Heute vorhanden | Es fehlt |
|---|---|---|
| M01.01 Dashboard | Vier feste Kacheln, zwei Spalten ab 700 Punkten, Datum und Uhr | Karten auswählen und ordnen, Profile, weitere Karten. Die Kachel „Nachrichten“ zeigt nur einen festen Hinweis, obwohl Mein Wetter seine Warnungen schon übergibt |
| M01.02 Mein Tag | – | Zeitstrahl, Zeitblöcke, Routinen, 60 Minuten Reserve, Rückblick |
| M01.03 Aufgaben | Fällige Gartenarbeiten als Anzeige | Eigene Aufgaben, Serien, Vorlagen (gebaut mit ML2) |
| M01.04 Kalender | Heutige Termine aus dem Apple Kalender | Tag, Woche, Monat, Jahr, Agenda, eigene Termine, Feiertage, Schulferien (höchstens 3 Länder). Gebaut mit ML3, ohne Jahresansicht, Wegezeiten, Import und Export |
| M01.05 Zeit | Uhr digital oder analog, Kalenderwoche | Timer, Stoppuhr, Pomodoro, Weltzeit, Tisch- und Nachtuhr, Wecker, Zeiterfassung |
| M01.06 Gewohnheiten | – | alles |
| M01.07 Ziele | – | alles |
| M01.08 Countdowns | – | alles |
| M01.09 Erinnerungen | – (jede App erinnert selbst) | Übersicht, Ruhezeit, Profile, Verlauf |
| M01.10 Tagebuch | – | alles |
| M01.11 Assistent | Baustein LifeAI (genutzt in Mein Wetter) | Assistent in Mein Leben, Vorlagen, Gesprächsverlauf |
| M01.12 Meine Module | Bereich „Apps“ | Favoriten, Ein- und Ausblenden, Status und Verbindungen der Apps |

## 3. Mein Wetter (A10) und M10

Mein Wetter 2.0 (W1 bis W8) deckt den größten Teil von M10 ab.

| Teil | Heute vorhanden | Es fehlt |
|---|---|---|
| M10.01 Aktuell | Werte, Stand, Quelle, letzter Stand ohne Internet | Vergleich mehrerer Stationen |
| M10.02 Vorhersage | Nächste Stunde, stündlich, 7 Tage | 10 und 14 Tage mit sichtbarer Unsicherheit, Profile |
| M10.03 Modelle | 4 Modelle nebeneinander, Spannweite | Ensemble, Güte der Modelle prüfen, bis zu 6 Modelle |
| M10.04 Karten | Regenradar (40 km), amtliche Warngebiete | Satellit, Temperatur, Wind und weitere Ebenen |
| M10.05 Warnungen | DWD-Warnungen, Mitteilung, eigene Schwellen | Verlauf früherer Warnungen, Abgleich mit der Route |
| M10.06 Garten | Verdunstung, Gießempfehlung, Frost und Bodenfrost | Bodentemperatur, Fenster für Aussaat und Pflanzung, Gewächshaus |
| M10.07 Sport | Radfahren, Wandern mit änderbaren Grenzen | Weitere Sportarten, z. B. Laufen; Gegenwind |
| M10.08 Reise | Reisewetter bis 60 Tage, Routenwetter, Orte weltweit | Küste und See (Wassertemperatur, Wellen) |
| M10.09 Umwelt | Pollen, Feinstaub, Ozon, Stickstoffdioxid, UV | Schwefeldioxid, Kohlenmonoxid |
| M10.10 Sonne und Mond | Auf- und Untergang, bürgerliche Dämmerung, Mondphase | Goldene und Blaue Stunde, weitere Dämmerungen, Sonnenstand |
| M10.11 Wetterstationen | Nächste DWD-Station über Bright Sky | Eigene Station (Einlesen einer Datei) |
| M10.12 Archiv | Gemessene Werte, Monat und Jahr, Vorjahr, CSV-Export | Vergleich mit 1991 bis 2020, Güte der Vorhersage |

Die vier Bereiche der App (D019) bleiben.

## 4. Mein Garten (A02) und M02

M02 ist seit D107 Grundlage des Plans MG4 bis MG14, `MeinGarten_Umsetzungsplan.md` bleibt gültig. Aus den Konzepten der anderen Module kommt dazu:

| Etappe | Ergänzung | Quelle |
|---|---|---|
| MG7 | Jede Ernte bekommt eine feste Kennung, damit Meine Küche Teilmengen übernehmen kann, ohne doppelt zu buchen | M05.09 |
| MG7 | Fehlendes Saatgut und Material als Bedarf für Mein Einkauf vormerken; gebucht wird nur nach Bestätigung | M06.12 |
| MG9 | Gartenwerkzeug und Wartung bleiben im Garten, Mein Zuhause verweist nur darauf | M13.06 |
| MG12 | Gartentagebuch und Tagebuch in Mein Leben verweisen aufeinander, keine doppelten Texte | M01.10 |

## 5. Wo frühere Entscheidungen weiter gelten

| Thema | Konzept | Gilt weiter |
|---|---|---|
| iCloud | kein CloudKit, nur Export und Import | Abgleich wählbar und anfangs aus (D024); KI-Verbrauch über alle Geräte (D098) |
| KI-Warnungen | 5, 8 und 10 Euro | 50, 80 und 90 % von 10 Euro (D097) |
| KI-Limit | 10 Euro für alle Module zusammen | gleicher Betrag; gezählt wird heute je App, muss beim zweiten KI-Einsatz zusammengeführt werden |
| Sicherung | wöchentlich, fünf Generationen | von Hand, Erinnerung nach 30 Tagen (D027); Erinnerung wird auf 7 Tage umstellbar |
| Farben A01 bis A10 | eigene Farbwerte | Apple-Systemfarben (D021) |
| Reihenfolge der Apps | keine feste | D014 |
| Finanzen | Kontoauszüge als Datei einlesen | „nur selbst eingetragen“ (APP_KATALOG); wird vor dem Bau von A07 gefragt (O23) |
| Altes Repository, alte Pfade, Phasen N01 bis N15 | im Konzept genannt | überholt; es gelten ROADMAP.md und dieses Repository |

## 6. Nebenbefunde

- **Repository öffentlich:** GitHub meldet das Repository am 15.12.2026 ohne Anmeldung als „public“. SECURITY.md und CLAUDE.md gehen von „privat“ aus. Umstellen kann es nur der Auftraggeber.
- **Kachel „Nachrichten“:** Mein Leben las die Mitteilungen der Apps nicht (D013). Behoben mit ML1.
- **Konzepte prüfen sich selbst:** Für M01 sind 32 offene Befunde dokumentiert, z. B. wem Routinen und Rückblicke gehören. Sie werden in der jeweiligen Etappe geklärt.
