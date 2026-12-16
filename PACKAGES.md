# Gemeinsame Pakete – Phase P6

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), APP_KATALOG.md (P2), NAVIGATION.md (P3), DESIGN.md (P4), DATA_MODEL.md, PRIVACY.md und SECURITY.md (P5), die LifeConnect-Vorgabe des Auftraggebers (`Dokumentation/Konzepte/LifeConnect-Vorgabe.md`) und das P6-Interview am 13.12.2026.

Schwerpunkt ist, was **Mein Leben (A01)** und **Mein Wetter (A10)** in der ersten Version brauchen. Alles andere steht als Überblick da und wird genau festgelegt, wenn die App gebaut wird, die es braucht.

Kennzeichnung: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt. **[Vorschlag]** = von Claude vorgeschlagen, mit der Abnahme am 13.12.2026 bestätigt.

Dieses Dokument enthält keinen Programmcode. „Schnittstelle“ heißt hier: *was ein Paket den Apps anbietet*, in Worten beschrieben. Die Umsetzung in Swift folgt ab P7 (Architektur) und P11 (Pakete umsetzen).

## 1. Überblick

| Paket | Zuständigkeit [bestätigt] | Erste Version (A01 + A10) |
|---|---|---|
| **LifeDesign** | Gemeinsames Erscheinungsbild | Ja, vollständig (DESIGN.md) |
| **LifeConnect** | Schnittstellen und Datenaustausch | Ja: Austauschablage, Apple Kalender (lesen), Wetterdienst, Ortssuche, Sprungziele, Verbindungsstatus |
| **LifeAI** | Zugriff auf KI von Anthropic und OpenAI | Nein, nur beschrieben [bestätigt, 7a]; gebaut mit Mein Wetter 2.0, W8 (D097) |
| **LifeBackup** | Datensicherung und Wiederherstellung | Ja |
| **LifeNotify** | Benachrichtigungen | Ja: Warnungs-Mitteilung, Sicherungs-Erinnerung |
| **LifeSettings** | Einstellungen | Ja: gemeinsamer Grundblock |
| **LifeTime** | Zeitverwaltung und Timer | Ja: nur Zeitfunktionen, Timer später [bestätigt, 9a] |

Grundregeln für alle Pakete:

| Nr. | Regel | Status |
|---|---|---|
| R1 | Jedes Paket ist ein eigenes Swift Package im Ordner `Packages/`. | [bestätigt, Vorgabe] |
| R2 | Ein Paket ist keine sichtbare App. Es liefert Bausteine, die jede App einbindet. | [bestätigt, LifeConnect-Vorgabe] |
| R3 | Jede App bleibt eigenständig nutzbar. Fehlt eine andere App, eine Freigabe oder das Internet, zeigt das Paket einen verständlichen Hinweis statt eines Fehlers. | [bestätigt, LifeConnect-Vorgabe; Hinweis-Form Vorschlag] |
| R4 | Pakete nutzen nur Apple-Bordmittel. Externe Bibliotheken nur nach Begründung und Freigabe. Der Wetterdienst ist ein Internetdienst, keine Bibliothek. | [bestätigt, Projektregel] |
| R5 | Pakete speichern selbst keine persönlichen Daten außerhalb der App. Es gelten DATA_MODEL.md, PRIVACY.md und SECURITY.md. | [bestätigt, Projektregel] |
| R6 | Jedes Paket wird mit automatischen Tests und nur mit Testdaten geprüft (Einzelheiten in P7, TESTPLAN.md). | [Vorschlag] |
| R7 | Weitere Pakete nur nach technischer Prüfung und Freigabe des Auftraggebers. | [bestätigt] |

## 2. Wer nutzt wen

Damit die Pakete einfach bleiben, nutzen sie sich nur in eine Richtung (keine Kreise). [Vorschlag]

```
Apps (Mein Leben, Mein Wetter, …)
   │
   ├── LifeSettings ──► LifeBackup, LifeNotify, LifeConnect (Status der Freigaben)
   ├── LifeConnect  ──► LifeTime
   ├── LifeBackup   ──► LifeTime
   ├── LifeNotify   ──► LifeTime
   ├── LifeAI       ──► (keins)
   │
   └── alle Pakete mit Oberfläche ──► LifeDesign
LifeTime und LifeDesign nutzen kein anderes Life-Paket.
```

## 3. LifeDesign – Erscheinungsbild

Vollständig in DESIGN.md (P4) festgelegt. Hier nur die Schnittstelle:

- **Bietet an:** Erkennungsfarbe und App-Symbol je App, Schriften und Abstände sowie die Bausteine Karte (`LifeCard`), App-Symbol (`LifeAppIcon`), Zeile (`LifeRow`), Hinweis (`LifeNotice`), „Stand: …“-Anzeige (`LifeStaleLabel`) und Leer-Ansicht (`LifeEmptyState`). [bestätigt, D020–D023]
- **Braucht:** nichts.
- **Erste Version:** alles, was Mein Leben und Mein Wetter zeigen.

## 4. LifeConnect – Schnittstellen und Datenaustausch

Grundlage ist die Vorgabe des Auftraggebers. Aufgebaut aus einem **Kern** und **Anbindungen**. [bestätigt, Vorgabe Abschnitt 2]

### 4.1 Kern

| Baustein | Aufgabe | Erste Version | Status |
|---|---|---|---|
| **Austauschablage** | Gemeinsame lokale Ablage der Apps auf einem Gerät (Apple „App Groups“). Jede App schreibt nur ihre eigenen Meldungen hinein, Mein Leben liest. Formate: Tagesaufgabe, Mitteilung, Wetter-Kurzinfo (DATA_MODEL.md 4.3). | Ja | [bestätigt G7 / P5] |
| **Datenformate** | Einheitliche Beschreibung der ausgetauschten Meldungen mit Versionsnummer, damit ältere und neuere Apps einander verstehen. | Ja | [Vorschlag] |
| **App-Kennung** | Feste Kennung je App (A01–A16) mit Name, damit Meldungen und Sprungziele eindeutig sind. Farbe und Symbol kommen aus LifeDesign. | Ja | [Vorschlag] |
| **Sprungziele (App-Navigation)** | Mein Leben öffnet die zuständige App an der richtigen Stelle, z. B. „Mein Wetter → Warnungen“. Technischer Weg in P7 (O12). | Ja | [bestätigt D018; Weg O12] |
| **Berechtigungen** | Einheitliche Abfrage der Freigaben (Kalender, Standort, später Health, Fotos …) erst beim ersten Gebrauch, mit deutschem Hinweistext; Anzeige, ob eine Freigabe erteilt ist; Weg zu den Systemeinstellungen. | Ja (Kalender, Standort) | [bestätigt Vorgabe; Ablauf Vorschlag aus P5] |
| **Verbindungsstatus und Fehlerbehandlung** | Erkennt „kein Internet“, „Dienst nicht erreichbar“, „Freigabe fehlt“, „andere App nicht installiert“, „Austauschablage nicht verfügbar“. Die App zeigt dann einen Hinweis (LifeDesign `LifeNotice`) und, wo vorhanden, den letzten Stand. | Ja | [bestätigt Vorgabe; Fälle Vorschlag] |

### 4.2 Anbindungen

| Anbindung | Aufgabe | Erste Version | Status |
|---|---|---|---|
| **Wetterdienst: Bright Sky** | Aktuelles Wetter, stündliche Vorhersage (heute und morgen) und 7-Tage-Vorhersage aus den offenen Daten des Deutschen Wetterdienstes. Ohne Schlüssel und ohne Konto. Gesendet werden nur Koordinaten (aktueller Standort auf etwa 1 km gerundet, D025). | Ja | [bestätigt, 1a] |
| **DWD-Warnungen über Bright Sky** | Unwetter- und Frostwarnungen für die gespeicherten Orte und den aktuellen Standort. | Ja | [bestätigt, 1a] |
| **Ortssuche: Apple** | Ort per Name suchen (Apples eingebaute Ortssuche wie in Apple Karten), liefert Name und Koordinaten. | Ja | [bestätigt, 2a] |
| **Apple Kalender** | Heutige Termine **lesen** für die Kachel „Termine“; nichts wird kopiert (G6). Tippen öffnet Apple Kalender. „Termine erstellen“ aus der Vorgabe folgt später mit der App, die es braucht. | Ja (nur lesen) | [bestätigt D012, 10a] |
| Apple Erinnerungen | Aufgaben übernehmen und erstellen | Später | [bestätigt Vorgabe; Details mit der App, 10a] |
| Apple Health | Freigegebene Gesundheitsdaten abrufen (Meine Gesundheit) | Später (A03) | [bestätigt Vorgabe, 10a] |
| Apple Karten | Standorte und Routen übergeben (z. B. Meine Reisen) | Später (A08) | [bestätigt Vorgabe, 10a] |
| Apple Fotos | Fotos auswählen und übernehmen | Später | [bestätigt Vorgabe, 10a] |
| Komoot | Touren (Meine Freizeit) | Später (A09) | [bestätigt Vorgabe, 10a] |
| Obsidian | Wissensdokumente importieren und exportieren | Später, verschoben (D029) | [bestätigt Vorgabe, 9a aus P5] |
| Weitere Dienste | Einheitliche Schnittstelle, damit ein Dienst später ausgetauscht werden kann | – | [bestätigt Vorgabe] |

Zum Wetterdienst:
- Bright Sky ist ein kostenloser, quelloffener Dienst, der die offenen Daten des DWD aufbereitet. Er wird von einer Privatperson betrieben, nicht vom DWD selbst. Deshalb wird die Anbindung so gebaut, dass der Dienst später ausgetauscht werden kann, ohne Mein Wetter umzubauen. [bestätigt 1a; Austauschbarkeit Vorschlag]
- In den Daten und in den Einstellungen („Über die App“) wird die Quelle genannt: „Daten: Deutscher Wetterdienst, über Bright Sky“. [Vorschlag, die DWD-Daten verlangen eine Quellenangabe]
- Bright Sky liefert die Warnungen gebündelt je Warngebiet. Ob dafür Koordinaten oder eine Warngebiets-Nummer gesendet werden, wird in P7 geprüft. [Vorschlag] – Festgelegt in P7: gespeicherte Orte über die Warngebiets-Nummer, aktueller Standort über gerundete Koordinaten (D042).
- Bright Sky deckt Deutschland ab. Für Orte im Ausland (z. B. Reisewetter, A08) wird der Dienst vor dem Bau von Meine Reisen erneut geprüft (O19). [Vorschlag]
- Temperatur immer in °C. [bestätigt, 6a]

### 4.3 Ohne bezahltes Apple-Entwicklerkonto (O16)

Die Pakete werden für den Weg **mit** Konto geplant. Die Entscheidung über das Konto fällt in P8. [bestätigt, 3a]

| Funktion | Mit Konto | Ohne Konto |
|---|---|---|
| Austauschablage (App Groups) | Mein Leben zeigt Wetter, Aufgaben und Mitteilungen der Apps | Kacheln „Wetter“, „Tägliche Aufgaben“ und „Mitteilungen der Apps“ zeigen einen Hinweis [bestätigt, 3a] |
| iCloud-Abgleich | Schalter in den Einstellungen | Schalter ausgeblendet, mit Hinweis [Vorschlag] |
| „Alle Apps sichern“ in Mein Leben | Sichert die Daten aller Apps | Jede App sichert sich selbst [Vorschlag] |
| Kalender, Wetterdienst, Ortssuche, Mitteilungen auf dem Gerät | Funktioniert | Funktioniert |

Hinweis: Ohne Konto laufen selbst installierte Apps nur 7 Tage und müssen danach neu aus Xcode installiert werden.

## 5. LifeBackup – Sicherung und Wiederherstellung

In DATA_MODEL.md Abschnitt 7 und SECURITY.md festgelegt. Schnittstelle:

- **Bietet an:** „Sicherung erstellen“ (Passwort festlegen, Speicherort wählen), „Sicherung wiederherstellen“ (Datei und Passwort wählen, Prüfung, Rückfrage, dann Ersetzen), Datum der letzten Sicherung, Prüfung „älter als 30 Tage“. [bestätigt D027]
- **Jede App liefert:** ihre eigenen Daten mit Versionsnummer des Datenmodells und nimmt sie beim Wiederherstellen zurück. Zwischenspeicher, Austauschablage und Zugangsschlüssel gehören nicht dazu. [Vorschlag aus P5]
- **Mein Leben:** „Alle Apps sichern“ fasst die Sicherungen der Apps in einer Sammeldatei zusammen (braucht die Austauschablage, siehe 4.3). [bestätigt 6a; Weg Vorschlag]
- **Verschlüsselung:** Apple-Bordmittel (CryptoKit), keine Fremdbibliothek. [Vorschlag aus P5]
- **Braucht:** LifeTime (Datum, 30 Tage). Die Erinnerung selbst verschickt LifeNotify.
- **Erste Version:** Mein Wetter (Orte und Einstellungen) und Mein Leben (Einstellungen, „Alle Apps sichern“).

## 6. LifeNotify – Mitteilungen

- **Bietet an:** Erlaubnis für Mitteilungen erfragen (beim ersten Gebrauch), Mitteilung planen, ändern und zurücknehmen, einheitlicher Aufbau (App-Name, Titel, Text), Tippen auf die Mitteilung öffnet das passende Sprungziel (LifeConnect). [Vorschlag]
- **Nur Mitteilungen auf dem Gerät** (lokal). Keine Push-Mitteilungen über einen Server; dafür bräuchte es einen eigenen Server, was dem Grundsatz Local First widerspricht. [Vorschlag]
- **Erste Version:**

| Mitteilung | App | Auslöser | Status |
|---|---|---|---|
| Neue DWD-Warnung | Mein Wetter | Sobald die App eine neue Warnung findet: beim Öffnen oder bei Apples Hintergrundaktualisierung. Kann sich verspäten, keine Garantie. Je Warnung nur eine Mitteilung. | [bestätigt 4a; „nur einmal“ Vorschlag] |
| Sicherung älter als 7 oder 30 Tage (wählbar seit GD1) | jede App | Prüfung beim Öffnen der App | [bestätigt D027; Zeitpunkt Vorschlag] |

- Später: Erinnerungen der anderen Apps, z. B. „Gießen“ (S3). [bestätigt S3]
- In den Einstellungen jeder App lassen sich die Mitteilungen dieser App ein- und ausschalten (siehe 7). [Vorschlag]
- Die Mitteilung an das Gerät ist etwas anderes als die „Mitteilung“ in der Austauschablage für die Kachel „Nachrichten“ in Mein Leben (LifeConnect). Eine Warnung erscheint an beiden Stellen. [Vorschlag]

## 7. LifeSettings – Einstellungen (O11)

Jede App hat als letzten Bereich „Einstellungen“ (NAVIGATION.md). LifeSettings liefert den **gemeinsamen Grundblock**, jede App ergänzt ihre eigenen Punkte darüber. [bestätigt, 5a]

### 7.1 Gemeinsamer Grundblock (alle Apps) [bestätigt, 5a]

| Abschnitt | Inhalt |
|---|---|
| iCloud-Abgleich | Schalter, anfangs aus (D024); Hinweis auf „Erweiterten Datenschutz“; ohne Konto ausgeblendet (4.3) |
| Sicherung | „Sicherung erstellen“, „Sicherung wiederherstellen“, Datum der letzten Sicherung (LifeBackup) |
| Mitteilungen | Mitteilungen dieser App ein/aus; Hinweis, falls im System ausgeschaltet (LifeNotify) |
| Freigaben | Welche Freigaben die App nutzt (z. B. Standort, Kalender) und ob sie erteilt sind; Weg zu den Systemeinstellungen (LifeConnect) |
| Daten löschen | „Alle Daten dieser App löschen“ mit Rückfrage; bei Abgleich Frage nach iCloud (DATA_MODEL.md 8) |
| Über die App | Version, Datenschutzhinweis, Datenquellen (z. B. DWD über Bright Sky) |

### 7.2 Eigene Punkte der ersten Apps

| App | Eigene Einstellungen | Status |
|---|---|---|
| Mein Wetter | Keine weiteren Punkte; Temperatur immer °C, keine Auswahl. Orte werden im Bereich „Orte“ verwaltet. | [bestätigt 6a; Rest Vorschlag] |
| Mein Leben | „Alle Apps sichern“ (statt nur dieser App). Keine weiteren Punkte. | [bestätigt 6a] |

- Später kommt bei Apps mit KI-Funktion der Abschnitt „KI“ dazu (siehe 8). [Vorschlag]
- Einstellungen werden in der App gespeichert und gehören zu den eigenen Daten (iCloud-Abgleich und Sicherung möglich). [Vorschlag aus P5]

## 8. LifeAI – Künstliche Intelligenz

In der ersten Version gibt es **keine KI-Funktion**. Das Paket wird hier beschrieben und erst gebaut, wenn eine App eine KI-Funktion bekommt. [bestätigt, 7a]

- **Anbieter:** Anthropic und OpenAI, in den Einstellungen wählbar. [bestätigt, 8a]
- **Bietet an (später):** Anfrage an den gewählten Anbieter senden und Antwort zurückgeben; vorher **Anzeige des genauen Inhalts und Bestätigung im Einzelfall**, nie automatisch. [bestätigt D028]
- **Zugangsschlüssel:** in den Einstellungen der App eingeben, im Apple-Schlüsselbund nur auf diesem Gerät gespeichert, nie in Sicherungen, Protokollen oder auf GitHub. [bestätigt D028; Vorschlag aus P5]
- **Ohne Schlüssel oder Internet:** Die KI-Funktion ist ausgegraut mit Hinweis; die App funktioniert sonst normal (R3). [Vorschlag]
- **Umgesetzt (15.12.2026, D097):** `KIDienst` (Claude, ChatGPT mit Modell und Preisen), `OnlineKI` (Abruf), `AppleSchluesselbund`, `KIVerbrauch` (Monatslimit, Warnstufen, Sperre über alle Geräte), `ICloudAbgleich` (D098), `KIAssistent` (Zusammenspiel). Schlüssel vorerst je App getrennt.
- **Ergänzt (16.12.2026, D118):** `Schluesselfach` für einen einzelnen Schlüssel, auch für Dienste ohne KI-Chat (Pl@ntNet in Mein Garten).
- **Offen (O20):** Welche weiteren KI-Funktionen es gibt und in welchen Apps; ob ein Schlüssel für alle Apps gemeinsam gelten soll (braucht dann ebenfalls das Entwicklerkonto). [Vorschlag]

## 9. LifeTime – Zeitverwaltung und Timer

[bestätigt, 9a]

| Teil | Aufgabe | Erste Version |
|---|---|---|
| **Zeitfunktionen** | Einheitliche Begriffe und Anzeigen für alle Apps: „heute“, „morgen“, „Stand: vor 10 Min.“, Datum und Uhrzeit auf Deutsch, Fälligkeit („heute fällig“, „überfällig“), Ablauf („gültig bis“), „älter als 30 Tage“ | Ja |
| **Wiederholungen** | Regeln wie „alle 3 Tage“, „jeden Montag“ (z. B. Gießen in Mein Garten) | Nein, mit Mein Garten |
| **Timer** | Timer und Stoppuhr (z. B. Meine Küche, Mein Sport) | Nein, mit Küche bzw. Sport |

- Alle Zeitangaben folgen der Zeitzone und den Einstellungen des Geräts. [Vorschlag]
- Bei Wiederholungen und Timern wird mit dem Auftraggeber geklärt, wie sie genau funktionieren, bevor die App gebaut wird. [Vorschlag]

## 10. Was Mein Leben und Mein Wetter brauchen

| App | LifeDesign | LifeConnect | LifeBackup | LifeNotify | LifeSettings | LifeTime | LifeAI |
|---|---|---|---|---|---|---|---|
| Mein Leben | ✓ | Austauschablage lesen, Kalender lesen, Sprungziele, Status | ✓ inkl. „Alle Apps sichern“ | Sicherungs-Erinnerung | ✓ | Zeitfunktionen | – |
| Mein Wetter | ✓ | Austauschablage schreiben (Wetter-Kurzinfo, Mitteilung), Wetterdienst, Warnungen, Ortssuche, Standort-Freigabe, Status | ✓ | Warnung, Sicherungs-Erinnerung | ✓ | Zeitfunktionen | – |

In P11 („Gemeinsame Pakete umsetzen“) wird genau dieser Umfang gebaut. Alles andere folgt mit der App, die es braucht. [folgt aus ROADMAP.md]

## 11. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O7 | **Gelöst in P6: Bright Sky (DWD-Daten) für Vorhersage und Warnungen (D030).** | P6 |
| O11 | **Gelöst in P6: gemeinsamer Grundblock der Einstellungen (D034).** | P6 |
| O12 | **Gelöst in P7: eigene App-Adressen (D041, ARCHITECTURE.md 4).** | P7 |
| O16 | Kostenpflichtiges Apple-Entwicklerkonto (Austauschablage, iCloud) | P8 |
| O18 | **Gelöst in P7: Bright Sky geprüft, Warnungen über Warngebiets-Nummer, kein automatischer Ersatzdienst (D042, D043, ARCHITECTURE.md 5).** | P7 |
| O19 | Wetterdienst für Orte außerhalb Deutschlands (Reisewetter) | vor A08 |
| O20 | KI-Funktionen je App; gemeinsamer oder getrennter KI-Schlüssel | mit der ersten KI-Funktion |
| O21 | Genaue Schnittstellen von Erinnerungen, Health, Karten, Fotos, Komoot, Obsidian, Wiederholungen und Timern | P15, je App vor dem Bau |

## Umsetzungsstand (Phase P11, 13.12.2026)

| Paket | Gebaut in P11 | Noch nicht | 
|---|---|---|
| LifeDesign | Farben/Symbole je App, LifeCard, LifeAppIcon, LifeRow, LifeNotice, LifeStaleLabel, LifeEmptyState; seit ML2 Eingabe-Fenster (`FormularRahmen`, `EingabeZeile`) | Home-Bildschirm-Symbole (O14) |
| LifeTime | Zeitangaben (Stand, Tag, Zeitraum, Fälligkeit, „älter als X Tage“) | Wiederholungen (z. B. „alle 3 Tage gießen“) – seit Mein Garten MG2 vorhanden; Monate und fester Takt seit ML2; Serien im Kalender (`vorkommen`) und Feiertage (`feiertage(jahr:)`) seit ML3 |
| LifeConnect | Kern: App-Kennung, Sprungziele, Austauschablage mit Formaten und Aufräumen; Anbindungen aus P9/P10; seit ML3 Schulferien (`OpenHolidaysAnbieter`) und Apple Kalender über einen Zeitraum | Austauschablage auf echten Geräten: braucht die App-Gruppe und damit das bezahlte Konto (O16) |
| LifeNotify | Erlaubnis beim ersten Gebrauch, sofortige lokale Mitteilung, „nur einmal“, Ein/Aus, Sicherungs-Erinnerung, Antippen → Sprungziel | Geplante Mitteilungen zu einer Uhrzeit – seit Mein Garten MG2 vorhanden (`planen`) |
| LifeBackup | Verschlüsselte Sicherungsdatei je App (D073), Sichern unter/Öffnen, Datum der letzten Sicherung | „Alle Apps sichern“ (Sammeldatei) – braucht die Austauschablage (D074) |
| LifeSettings | Gemeinsamer Grundblock (D075) | iCloud-Abgleich (nur Hinweis, O16) |
| LifeAI | – | Erst mit der ersten KI-Funktion (D028) |

## Gemeinsame Dienste D01 bis D20 (abgenommen am 15.12.2026)

Welcher Dienst aus den Modulkonzepten in welches Paket gehört und wann er gebaut wird, steht in `Dokumentation/Konzepte/Gesamtplan_Module.md`, Abschnitt 5. Es entsteht kein neues Paket ohne Freigabe (R7). Umgesetzt mit GD1: Ruhezeit und verdeckte Vorschau (LifeNotify) sowie Sperre der App und wählbare Sicherungs-Erinnerung (LifeSettings).
