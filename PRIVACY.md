# Datenschutzkonzept

## Grundsätze
- Privacy by Design und Local First: Persönliche App-Daten werden lokal gespeichert.
- Keine automatische Cloud-Synchronisation, kein CloudKit/iCloud ohne Freigabe.
  - Freigabe erteilt am 13.12.2026 (P5): Abgleich über die private iCloud der Person, anfangs ausgeschaltet, je App einschaltbar (D024).
- Keine Tracking- oder Analysedienste ohne Zustimmung.
- Keine Übermittlung persönlicher Daten an externe KI-Dienste ohne Freigabe.
- GitHub dient der Softwareentwicklung, nicht der Speicherung von Nutzerdaten.
- Export-, Import- und Sicherungsfunktionen sind vorgesehen; verschlüsselte Sicherungen werden geprüft (in P5 festgelegt: Sicherung mit Passwort verschlüsselt).

Ergänzt in Phase P5 (13.12.2026, abgenommen am 13.12.2026). Kennzeichnung wie in DATA_MODEL.md: **[bestätigt]** = vom Auftraggeber entschieden, **[Vorschlag]** = mit der Abnahme am 13.12.2026 bestätigt.

## 1. Welche Daten verlassen das Gerät?

| Empfänger | Was | Wann | Status |
|---|---|---|---|
| Wetterdienst Bright Sky (DWD-Daten, D030) | Koordinaten der gespeicherten Orte; beim aktuellen Standort ein auf etwa 1 km gerundeter Ort | Beim Laden des Wetters. Ab Mein Wetter 2.0 werden aus derselben Antwort mehr Werte gelesen (Wind, Luftdruck usw.); die Anfrage selbst ist unverändert. Bei Garten-Orten zusätzlich eine gleiche Anfrage für die letzten 3 Tage (D092). Für das Archiv gleiche Anfragen für vergangene Tage, beim ersten Mal bis zum 1. Januar des Vorjahres in Abschnitten von 31 Tagen, danach nur fehlende Tage (D093). | [bestätigt, Interview 4a] |
| Deutscher Wetterdienst, Pollenflug-Index (D091) | Nichts Persönliches: Es wird eine Datei für ganz Deutschland geladen, ohne Ort | Beim Anzeigen der Kachel „Pollenflug“, höchstens alle 3 Stunden; abschaltbar | [bestätigt, 14.12.2026] |
| NOAA Space Weather Prediction Center, Polarlicht in Mein Wetter (D115) | Nichts Persönliches: Es werden Dateien für die ganze Erde geladen, ohne Ort. Sichtbar ist wie immer die IP-Adresse | Nur beim Anzeigen der Kachel „Polarlicht“ (Orte nördlich des 60. Breitengrads), Kp höchstens stündlich, Karte höchstens alle 15 Minuten und nur bei Dunkelheit am Ort; abschaltbar | [bestätigt, 15.12.2026] |
| Open-Meteo, Reisewetter (D095) | Auf etwa 1 km gerundete Lage des Reiseziels und der Reisezeitraum | Beim Öffnen des Reisewetters; abschaltbar. Kostenfrei nur für nicht-kommerzielle Nutzung | [bestätigt, 14.12.2026] |
| Open-Meteo, Orte ohne nahe DWD-Station (D095) | Auf etwa 1 km gerundete Lage des Ortes | Nur wenn Bright Sky für den Ort keine Station hat; abschaltbar | [bestätigt, 14.12.2026] |
| Apple Karten, Routenwetter (D095) | Start, Ziel und Verkehrsmittel | Beim Antippen von „Wetter entlang der Route zeigen“; abschaltbar. Die Punkte entlang der Route gehen gerundet an Bright Sky bzw. Open-Meteo | [bestätigt, 14.12.2026] |
| Open-Meteo, Modellvergleich (D094) | Auf etwa 1 km gerundete Lage des angezeigten Ortes | Beim Anzeigen der Kachel „Modellvergleich“, höchstens alle 3 Stunden je Ort; abschaltbar. Kostenfrei nur für nicht-kommerzielle Nutzung | [bestätigt, 14.12.2026] |
| Bright Sky, Regenradar des DWD (D094) | Auf etwa 1 km gerundete Lage des angezeigten Ortes | Beim Anzeigen der Kachel „Regenradar und Warnkarte“, höchstens alle 5 Minuten je Ort; abschaltbar | [bestätigt, 14.12.2026] |
| DWD-Kartendienst (maps.dwd.de), Warnkarte (D094) | Nur der sichtbare Kartenausschnitt (Kachelgrenzen), keine Lage des Ortes | Beim Öffnen der Karte mit eingeschalteten Warngebieten; abschaltbar | [bestätigt, 14.12.2026] |
| Apple Karten, Grundkarte (D094) | Der sichtbare Kartenausschnitt | Beim Öffnen der Karte | [bestätigt, 14.12.2026] |
| Open-Meteo, Luftqualität und UV (D091) | Auf etwa 1 km gerundete Lage des angezeigten Ortes | Beim Anzeigen der Kachel „Luftqualität und UV“, höchstens stündlich je Ort; abschaltbar. Kostenfrei nur für nicht-kommerzielle Nutzung | [bestätigt, 14.12.2026] |
| OpenHolidays API, Schulferien in Mein Leben (D114) | Gewähltes Bundesland und Zeitraum | Nur wenn Schulferien eingeschaltet sind (anfangs aus), höchstens alle 30 Tage oder im neuen Jahr; abschaltbar | [bestätigt, 15.12.2026] |
| Wikipedia und Wikidata, Nachschlagen in Mein Garten (D117) | Nur der eingegebene Pflanzenname und der gewählte Artikel. Sichtbar ist wie immer die IP-Adresse | Nur nach Tippen auf „Nachschlagen“ und auf einen Treffer | [bestätigt, 16.12.2026] |
| Pl@ntNet, Bestimmung per Foto in Mein Garten (D118) | Die angezeigten 1 bis 5 Fotos, verkleinert und ohne Aufnahmeort, dazu der eigene Zugangsschlüssel. Sichtbar ist wie immer die IP-Adresse. Laut Anbieter werden die Fotos nicht gespeichert und nicht zum Training genutzt; Datum und Uhrzeit der Anfragen werden gespeichert | Nur nach Tippen auf „An Pl@ntNet senden“, nie automatisch | [bestätigt, 16.12.2026] |
| Apple-Ortssuche (D031) | Der eingegebene Ortsname | Beim Hinzufügen eines Ortes | [Vorschlag] |
| DWD-Warnungen über Bright Sky (D030) | Gespeicherte Orte: nur die Nummer des Warngebiets (einmal beim Anlegen des Ortes dessen Koordinaten); aktueller Standort: auf etwa 1 km gerundeter Ort | Beim Laden der Warnungen | [bestätigt P7, 5a, D042] |
| Private iCloud der Person: KI-Verbrauch in Mein Wetter (D098) | Nur Beträge, Anzahl der Fragen und eine zufällige Gerätekennung | Immer, sobald der Wetter-Assistent benutzt wird, damit alle Geräte dieselbe Summe zeigen | [bestätigt, 15.12.2026] |
| Private iCloud der Person | Eigene Daten der App (z. B. Orte) | Nur wenn der Abgleich in der App eingeschaltet ist (anfangs aus) | [bestätigt, 1a, 2a] |
| Anthropic oder OpenAI (LifeAI), Wetter-Assistent in Mein Wetter (D097) | Nur das, was die App vor dem Senden anzeigt: Frage, Ortsname, Wetterdaten, Warnungen, bei Garten-Orten die Gießempfehlung; keine Koordinaten. Dazu der eigene Zugangsschlüssel zur Anmeldung | Nur nach Bestätigung im Einzelfall, nie automatisch | [bestätigt, 8a; Dienste bestätigt 15.12.2026] |

Mein Garten (Stand MG12) sendet nur beim Nachschlagen und bei der Bestimmung per Foto etwas (siehe Tabelle). Fotos wählt die Person einzeln aus; die App bekommt keinen Zugriff auf die übrige Mediathek, speichert eine verkleinerte Kopie ohne Aufnahmeort und lädt gespeicherte Fotos nirgends hoch. Fotos zum Bestimmen bleiben nur im Arbeitsspeicher, bis das Fenster geschlossen wird. Seiten von Gärtnereien ruft die App nicht ab. Anbaukalender, Fruchtfolge und Mischkultur rechnet das Gerät aus mitgelieferten Daten; eingelesene Steckbrief-Dateien werden nur auf dem Gerät gelesen. Arbeitszeiten, Wasser, Messwerte, Kompost, Gartenplan, Pflanzpläne, Blühbeobachtungen und Staudenkombinationen bleiben auf dem Gerät; der Plan nutzt weder Karten noch den Standort. Den Text der Urlaubsvertretung zeigt die App vollständig an; hinaus geht er nur, wenn die Person ihn selbst verschickt. Er nennt Arbeiten, Namen von Garten, Bereich, Beet und Pflanze und den eigenen Hinweis, nie die Adresse von selbst; der Hinweis wird nicht gespeichert. Die App liest auf dem Gerät das Gartenwetter aus der Austauschablage und legt dort die Titel offener Arbeiten der nächsten 14 Tage (mit Garten, Bereich, Beet oder Pflanze) für Mein Leben ab. Adressen von Gärten sind freiwillig, bleiben in der App und werden nicht geortet. Berechtigungen auf iPhone und iPad: Mitteilungen, gefragt bei der ersten Arbeit mit Erinnerung, und Kamera, gefragt beim ersten Tippen auf „Foto aufnehmen“. Die Erinnerungen plant das Gerät selbst; sie zeigen die Titel der fälligen Arbeiten, je nach Geräteeinstellung auch auf dem Sperrbildschirm.

Sonst verlässt nichts das Gerät. Es gibt keine Werbung, kein Tracking, keine Analysedienste und keine Absturzberichte an Dritte. [bestätigt K4 / Projektregel]

## 2. Berechtigungen (Freigaben auf dem Gerät)

| Freigabe | App | Zweck | Ohne Freigabe | Status |
|---|---|---|---|---|
| Standort „Beim Verwenden der App“ | Mein Wetter | Wetter am aktuellen Standort | Ansicht beginnt mit dem Wohnort | [bestätigt, 4a] |
| Kalender „Vollzugriff“ (nur gelesen) | Mein Leben | Heutige Termine auf „Heute“ | Kachel zeigt Hinweis statt Termine | [Vorschlag] |
| Kamera (iPhone, iPad) | Mein Garten | Pflanze zum Bestimmen fotografieren | Vorhandene Fotos auswählen | [bestätigt, D118] |
| Mitteilungen | alle Apps | Erinnerungen (z. B. gießen, Sicherung älter als 30 Tage) | Keine Erinnerungen | [bestätigt S3, 6a] |

- Gefragt wird erst, wenn die Funktion zum ersten Mal gebraucht wird, mit einem kurzen deutschen Hinweistext. [Vorschlag]
- Kein Standort „Immer“, kein Standort im Hintergrund. [Vorschlag, folgt aus 4a]
- Der Standort wird nicht gespeichert, nicht gesichert und nicht abgeglichen. [bestätigt, 4a]

## 3. Was wird wo gespeichert und wie lange?

| Daten | Ort | Dauer |
|---|---|---|
| Eigene Daten (z. B. Orte, Einstellungen) | Gerät; bei eingeschaltetem Abgleich zusätzlich private iCloud | Bis die Person sie löscht |
| Zwischenspeicher (Vorhersage, Warnungen) | Nur Gerät | Bis zum nächsten erfolgreichen Laden bzw. Ablauf der Warnung |
| Austauschablage (Meldungen an Mein Leben; ab D096 auch Gießempfehlung, Trainingsfenster, Reisewetter; liest auch das Widget) | Nur Gerät, Ordner der App-Gruppe | Bis erledigt, abgelaufen oder höchstens 7 Tage; Gießempfehlung 1 Tag, Trainingsfenster bis zu ihrem Ende, Reisewetter bis 1 Tag nach Reiseende |
| Termine aus dem Apple Kalender | Werden nicht gespeichert, nur angezeigt | – |
| Zugangsschlüssel (KI-Dienste) | Apple-Schlüsselbund, nur dieses Gerät | Bis die Person sie entfernt, auch über „Alle Daten löschen“ |
| KI-Verbrauch (Beträge und Anzahl je Monat und Dienst, zufällige Gerätekennung, D098) | Gerät und private iCloud | 13 Monate; bleibt bei „Alle Daten löschen“ erhalten, damit das Limit gilt |
| Fragen und Antworten des Wetter-Assistenten | Werden nicht gespeichert | Bis die Ansicht geschlossen wird |
| Sicherungsdateien | Ort, den die Person wählt; mit Passwort verschlüsselt | Liegt in der Hand der Person |

Einzelheiten: DATA_MODEL.md.

## 4. Rechte der Person

- **Einsehen:** Alle Daten sind in der App sichtbar.
- **Mitnehmen:** Sicherung als Datei (DATA_MODEL.md Abschnitt 7). [bestätigt, 6a]
- **Löschen:** „Alle Daten dieser App löschen“ in den Einstellungen; bei eingeschaltetem Abgleich auf Wunsch auch in iCloud. [Vorschlag]
- **Freigaben entziehen:** jederzeit in den Systemeinstellungen des Geräts.

## 5. Künstliche Intelligenz (LifeAI)

- Nie automatisch. Vor jedem Senden zeigt die App, was genau gesendet wird; erst nach Bestätigung geht es hinaus. [bestätigt, 8a]
- Welche KI-Funktionen es gibt, wird je App festgelegt. Bisher nur der Wetter-Assistent in Mein Wetter (D097); keine andere App sendet Daten an KI-Dienste. [bestätigt, 8a]
- Beim Anbieter gelten dessen Regeln zur Aufbewahrung. OpenAI bewahrt laut eigener Dokumentation (gelesen am 15.12.2026) Protokolle zur Missbrauchserkennung bis zu 30 Tage auf; die App verlangt, dass die Antwort dort nicht zusätzlich abgelegt wird. Für Anthropic wurde die Dauer nicht geprüft.
- Zugangsschlüssel liegen im Apple-Schlüsselbund (SECURITY.md). [bestätigt, 8a]

## 6. Datenübernahme aus Obsidian

Bleibt verschoben, bis „Mein Wissen“ (A11) festgelegt ist (O2). [bestätigt, 9a]

## 7. Vor einer Veröffentlichung

Falls die Apps in den App Store kommen (O5): Datenschutzangaben im App Store erstellen (P14). Das Datenschutz-Manifest je App ist seit P13 vorhanden (D087, `PrivacyInfo.xcprivacy`). [Vorschlag]

Prüfung der Datenflüsse am 14.12.2026 (P13): Code stimmt mit Abschnitt 1–3 überein, siehe `Dokumentation/Qualitaet/P13_Pruefbericht.md`.
