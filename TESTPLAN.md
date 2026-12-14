# Testkonzept – Phase P7

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Kennzeichnung wie in ARCHITECTURE.md: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt, **[Vorschlag]** = mit der Abnahme am 13.12.2026 bestätigt.

## 1. Grundregeln

| Nr. | Regel | Status |
|---|---|---|
| T1 | Ausschließlich Testdaten, nie echte persönliche Daten. Testorte sind erfundene Namen wie „Musterstadt“. | [bestätigt, Projektregel] |
| T2 | Ergebnisse werden nur gemeldet, wenn die Tests tatsächlich gelaufen sind. | [bestätigt, Projektregel] |
| T3 | Alle Logik (ViewModels, Dienste, Datenzugriff) und alle Pakete werden automatisch getestet. Dazu wenige Oberflächen-Tests für die wichtigsten Wege. | [bestätigt, 7a] |
| T4 | Jede neue Funktion bekommt mindestens einen Test. Wird ein Fehler gefunden, kommt zuerst ein Test dazu, der den Fehler zeigt, dann die Korrektur. | [bestätigt 7a; Fehler-Regel Vorschlag] |
| T5 | Automatische Tests gehen nie ins Internet und nie an echte Apple-Dienste. Statt Bright Sky, Standort oder Kalender werden Testdienste mit festen Testdaten eingesetzt (ARCHITECTURE.md 2.2). | [Vorschlag] |
| T6 | Tests laufen schnell und unabhängig voneinander; SwiftData-Tests nutzen einen Speicher nur im Arbeitsspeicher, der nach dem Test verschwindet. | [Vorschlag] |
| T7 | Eine Etappe gilt erst als fertig, wenn Build und alle Tests ohne Fehler durchlaufen. | [Vorschlag, folgt aus CLAUDE.md] |

## 2. Werkzeuge [bestätigt, Projektregel]

| Testart | Werkzeug | Ablage |
|---|---|---|
| Logik-Tests | Swift Testing | `Apps/<App>/<App>Tests/`, `Packages/<Paket>/Tests/` |
| Oberflächen-Tests | XCTest (UI-Tests) | `Apps/<App>/<App>UITests/` |
| App-übergreifend (z. B. Datenformate der Austauschablage) | Swift Testing | `Tests/` |

Ausgeführt werden die Tests in Xcode (⌘U) und von der Kommandozeile. [bestätigt, P8]

### 2.1 Befehle (festgelegt in P8)

Alles prüfen (im Projektordner im Terminal):

```bash
./Scripts/pruefen.sh
```

Das Skript baut und testet:
- jedes Paket: Tests auf dem Mac (`swift test`) und Build für den iPhone-Simulator,
- jede App: Logik-Tests auf dem Mac und alle Tests (Logik und Oberfläche) auf dem iPhone- und dem iPad-Simulator.

Zusätzlich die Oberflächen-Tests auf dem Mac (macOS fragt beim ersten Mal nach einer Erlaubnis, die nur der Mensch am Mac geben kann):

```bash
./Scripts/pruefen.sh --mac-oberflaeche
```

Den Simulator wählt das Skript selbst (erstes iPhone mit der neuesten iOS-Version). Ein bestimmtes Gerät: `PRUEF_SIMULATOR=<Geräte-ID> ./Scripts/pruefen.sh`. Protokolle liegen in `build/pruefung/`.

GitHub führt dasselbe Skript nur bei Pull Requests mit Code-Änderungen aus (`.github/workflows/pruefung.yml`, D049). Einschalten erst nach Absprache.

## 3. Testarten und wann sie laufen

| Testart | Was | Wann | Status |
|---|---|---|---|
| Logik-Tests | Regeln und Abläufe, z. B. „Stand älter als 30 Min → neu laden“, „Warnung nur einmal melden“, „ohne Internet letzter Stand“ | bei jeder Änderung | [bestätigt 7a] |
| Paket-Tests | Jedes Paket für sich (PACKAGES.md R6) | bei jeder Änderung am Paket | [Vorschlag] |
| Datenformat-Tests | Austauschablage: Version 1 lesen und schreiben, unbekannte neuere Felder stören nicht | bei Änderung am Format | [Vorschlag] |
| Migrations-Tests | Daten einer älteren Modellversion werden korrekt übernommen | ab der ersten Modelländerung | [Vorschlag] |
| Sicherungs-Tests | Sichern und Wiederherstellen mit Testdaten; falsches Passwort oder beschädigte Datei ändert nichts (SECURITY.md) | bei Änderung an LifeBackup | [Vorschlag] |
| Oberflächen-Tests | Wenige Hauptwege (Abschnitt 4) auf iPhone-Simulator und Mac | vor jeder Abnahme | [bestätigt 7a] |
| Plattform-Tests | iPad-Simulator im Prüfskript (alle Tests, Tastenkürzel, zwei Spalten); Mac mit `--mac-oberflaeche` (läuft am 14.12.2026 noch nicht zuverlässig, siehe TASKS.md) | ab P12 | [bestätigt 3a in P12] |
| Barrierefreiheit, Datenschutz, Sicherheit, Leistung | Automatische Barrierefreiheits-Prüfung aller Bereiche (iPhone, iPad; D083), Kontrast-Test der Erkennungsfarben (LifeDesign), Startzeit-Messung (iPhone), große Schrift und Dunkelmodus per Bildschirmfoto, Datenflüsse gegen PRIVACY.md; VoiceOver von Hand am Gerät | ab P13 | [bestätigt 1a in P13] |
| Prüfung am echten Dienst | Ein Abruf bei Bright Sky von Hand, um die Testdaten mit der echten Antwort abzugleichen | P9 und vor jeder Veröffentlichung | [Vorschlag] |

## 4. Hauptwege der ersten Apps (Oberflächen-Tests) [Vorschlag]

| App | Weg |
|---|---|
| Mein Wetter | Ort suchen und hinzufügen → Wetter des Ortes erscheint |
| Mein Wetter | Ohne Internet öffnen → letzter Stand mit „Stand: …“ und Hinweis |
| Mein Wetter | Warnung vorhanden → Bereich „Warnungen“ zeigt sie, schwerste zuerst |
| Mein Leben | „Heute“ öffnen → Kacheln Wetter, Termine, Aufgaben, Nachrichten erscheinen (mit Testdaten) |
| Mein Leben | Kachel antippen → Sprungziel der zuständigen App wird aufgerufen |
| beide | Einstellungen → Grundblock vollständig sichtbar |

Weitere Hauptwege werden mit den Funktionen in P10 ergänzt.

## 5. Testdaten [Vorschlag]

- Feste Beispielantworten des Wetterdienstes als Dateien im Testordner (erfundene Orte, z. B. „Musterstadt“), einmalig aus dem Aufbau einer echten Antwort abgeleitet, ohne persönliche Orte.
- Beispieltermine und -meldungen nur als erfundene Einträge.
- Testdaten liegen im Repository, weil sie nichts Persönliches enthalten. Echte Daten des Auftraggebers nie.
