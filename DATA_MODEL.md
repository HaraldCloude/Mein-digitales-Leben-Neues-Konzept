# Datenmodell – Phase P5

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), APP_KATALOG.md (P2), NAVIGATION.md (P3), die LifeConnect-Vorgabe und das P5-Interview mit dem Auftraggeber am 13.12.2026. Schwerpunkt ist die erste Referenz **Mein Leben (A01)** und **Mein Wetter (A10)**. Die übrigen Apps stehen nur als Überblick da; ihre Datenmodelle werden vor dem Bau der jeweiligen App genau festgelegt (P15).

Kennzeichnung: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt. **[Vorschlag]** = von Claude vorgeschlagen, mit der Abnahme am 13.12.2026 bestätigt.

Dieses Dokument enthält keinen Programmcode. Es beschreibt, *welche* Daten gespeichert werden, *wo* und *wie lange*. Die Umsetzung in Swift folgt ab P7.

Datenschutz und Sicherheit stehen ausführlich in PRIVACY.md und SECURITY.md.

## 1. Grundsätze der Datenhaltung

| Nr. | Grundsatz | Status |
|---|---|---|
| G1 | Jede App speichert ihre Daten **lokal auf dem Gerät** mit SwiftData (Apples Datenbank für Swift-Apps). | [bestätigt, Projektregel Local First] |
| G2 | Jede Person hat nur eigene Daten. Es gibt kein Teilen in der Familie und keine Benutzerkonten in den Apps. | [bestätigt, D010] |
| G3 | Abgleich zwischen den eigenen Geräten über die **private iCloud der Person**. Er ist **anfangs ausgeschaltet** und wird in den Einstellungen jeder App selbst eingeschaltet. | [bestätigt, Interview 1a, 2a] |
| G4 | Wo es ohne Internet geht, funktioniert die App ohne Internet. Geladene Daten aus dem Internet werden zwischengespeichert und mit „Stand: Uhrzeit“ angezeigt. | [bestätigt, S4, Interview 5a] |
| G5 | Daten, die die App jederzeit neu laden kann (z. B. Wettervorhersage), heißen **Zwischenspeicher**. Sie werden nicht über iCloud abgeglichen und nicht gesichert. | [Vorschlag] |
| G6 | Daten aus Apple-Diensten (z. B. Apple Kalender) werden **nur angezeigt und nicht kopiert**. | [Vorschlag, folgt aus D012 „nur Anzeige“] |
| G7 | Apps tauschen Daten über eine gemeinsame lokale **Austauschablage** aus (LifeConnect, Apple „App Groups“). Jede App schreibt dort nur ihre eigenen Meldungen hinein. | [Vorschlag, auf Grundlage der LifeConnect-Vorgabe] |
| G8 | Alle Modelle werden von Anfang an so angelegt, dass der iCloud-Abgleich später ohne Umbau eingeschaltet werden kann (Apple verlangt dafür z. B. Standardwerte für jedes Feld). | [Vorschlag] |
| G9 | Jedes Datenmodell hat eine **Versionsnummer**. Ändert sich das Modell in einem Update, werden vorhandene Daten automatisch übernommen (Migration). | [Vorschlag] |

## 2. Speicherorte im Überblick

```
Gerät (iPhone, iPad oder Mac)
├── Mein Wetter
│   ├── Eigene Daten (SwiftData)        → Orte                → iCloud-Abgleich, wenn eingeschaltet
│   └── Zwischenspeicher (SwiftData)    → Vorhersagen, Warnungen → nur auf diesem Gerät
├── Mein Leben
│   └── Eigene Daten (SwiftData)        → Einstellungen       → iCloud-Abgleich, wenn eingeschaltet
├── Austauschablage (App Group)         → Meldungen aller Apps für Mein Leben → nur auf diesem Gerät
└── Apple-Schlüsselbund                 → Zugangsschlüssel (z. B. KI-Dienste) → nur auf diesem Gerät
```

Die Austauschablage wird nicht über iCloud abgeglichen. Jede App schreibt ihre Meldungen auf jedem Gerät selbst neu hinein, sobald ihre eigenen Daten (ggf. per iCloud) aktuell sind. So gibt es keine doppelten Meldungen. [Vorschlag]

## 3. Mein Wetter (A10)

### 3.1 Ort (eigene Daten, iCloud-Abgleich möglich)

| Feld | Bedeutung | Beispiel |
|---|---|---|
| Kennung | Eindeutige Nummer (wird automatisch vergeben) | – |
| Name | Ortsname, wie er angezeigt wird | „Musterstadt“ |
| Breitengrad, Längengrad | Lage des Ortes | 50,1 / 8,7 |
| Ist Wohnort | Ja/Nein. Genau ein Ort ist Wohnort. | Ja |
| Reihenfolge | Position in der Liste „Orte“ und beim Wischen | 1 |
| Warngebiet | Nummer des DWD-Warngebiets (Gemeinde), einmal beim Anlegen ermittelt; ergänzt in P7 (D042) | – |
| Angelegt am | Datum | 13.12.2026 |
| Rolle | Freiwillig: Zuhause, Garten, Ferienhaus, Arbeit oder Sonstiges; zeigt ein Symbol, ab Etappe W3 auch passende Kacheln (Mein Wetter 2.0, D090) | Garten |
| Pollenregion | Freiwillig: gewählte Teilregion des DWD-Pollenflug-Index, nur wo ein Bundesland mehrere hat (Mein Wetter 2.0, D091); auch in der Sicherung | 92 (Rhein-Main) |

- Orte werden über die Ortssuche hinzugefügt, entfernt, sortiert, und einer wird als Wohnort markiert (NAVIGATION.md 3.3).
- Der **aktuelle Standort ist kein gespeicherter Ort**. Er wird nur zum Laden des Wetters verwendet und nicht gespeichert. [bestätigt, Interview 4a]

### 3.2 Wetterstand (Zwischenspeicher, nur auf diesem Gerät)

Die zuletzt geladene Vorhersage je gespeichertem Ort. [bestätigt, Interview 5a]

| Feld | Bedeutung |
|---|---|
| Ort | Verweis auf den Ort |
| Abgerufen am | Zeitpunkt des Ladens, angezeigt als „Stand: Uhrzeit“ |
| Quelle | Name des Wetterdienstes (Datenquelle noch offen, O7) |
| Aktuell | Temperatur, Wettersymbol, Höchst- und Tiefstwert des Tages |
| Stündlich | Je Stunde für heute und morgen: Uhrzeit, Temperatur, Wettersymbol, Regenwahrscheinlichkeit; ab Mein Wetter 2.0 zusätzlich Niederschlag, Wind, Böen, Windrichtung, Luftfeuchte, Taupunkt, Luftdruck, Sicht, Bewölkung, Sonnenschein (alle freiwillig, D090) |
| Täglich | Je Tag für 7 Tage: Datum, Wettersymbol, Höchst- und Tiefstwert, Regenwahrscheinlichkeit [Vorschlag für die Werte] |

- Beim nächsten erfolgreichen Laden wird der alte Stand ersetzt. Es wird kein Wetterverlauf aufbewahrt. [Vorschlag]
- **Aktueller Standort ohne Internet:** Weil der Standort nicht gespeichert wird, gibt es dafür keinen Zwischenspeicher. Ohne Internet beginnt die Ansicht mit dem Wohnort und zeigt dessen letzten Stand. [Vorschlag, folgt aus 4a und 5a]
- Welche Werte genau angezeigt werden können, hängt vom Wetterdienst ab (O7, P6). Das Modell ist deshalb vom Dienst unabhängig aufgebaut.

### 3.3 Warnung (Zwischenspeicher, nur auf diesem Gerät)

| Feld | Bedeutung |
|---|---|
| Ort | Verweis auf den Ort |
| DWD-Kennung | Nummer der Warnung beim Deutschen Wetterdienst |
| Art | z. B. Unwetter, Frost |
| Stufe | Schwere der Warnung (für die Sortierung „schwerste zuerst“) |
| Überschrift, Text | Vollständiger Warntext |
| Gültig von, Gültig bis | Zeitraum |
| Abgerufen am | „Stand: Uhrzeit“ |

- Abgelaufene Warnungen werden beim nächsten Laden entfernt. [Vorschlag]

### 3.4 Einstellungen von Mein Wetter

- Schalter „iCloud-Abgleich“ (anfangs aus). [bestätigt, 2a]
- Datum der letzten Sicherung (für die Erinnerung nach 30 Tagen). [bestätigt, 6a]
- Die Standortfreigabe selbst verwaltet das Betriebssystem; die App zeigt nur an, ob sie erteilt ist, und führt zu den Systemeinstellungen. [Vorschlag]
- Weitere Inhalte der Einstellungen folgen in P6 (O11).
- Reihenfolge und Auswahl der Wetter-Kacheln (Mein Wetter 2.0, nur auf diesem Gerät, D090).
- Schalter je zusätzlicher Quelle (Pollenflug, Luftqualität, D091; Modellvergleich, Regenradar, Warnkarte, D094; Polarlicht, D115); Sport-Grenzwerte und eigene Schwellen (D092).

### 3.5 Archivtag (eigene Daten, eigener Speicher „Archiv“, nur auf diesem Gerät, Mein Wetter 2.0, D093)

| Feld | Bedeutung | Beispiel |
|---|---|---|
| Ort | Kennung des gespeicherten Ortes; wird ein Ort gelöscht, verschwindet sein Archiv | – |
| Tag | Tagesbeginn | 13.12.2026 |
| Höchst, Tiefst, Mittel | Temperatur in °C aus den Stundenwerten | 6,2 / 0,8 / 3,4 |
| Regen, Sonne, Böe | Summe in mm, Summe in Stunden, stärkste Böe in km/h | 2,4 / 1,5 / 38 |
| Stunden | Anzahl der Stunden mit Messwerten (24 = vollständig) | 24 |

Gefüllt rückwirkend bis zum 1. Januar des Vorjahres aus den Messwerten der DWD-Stationen (Bright Sky).

## 4. Mein Leben (A01)

Mein Leben zeigt an, öffnet und verwaltet seit ML2 eigene Aufgaben (D110, D113) und seit ML3 eigene Termine (D114). Einträge anderer Apps werden nie kopiert.

### 4.1 Eigene Daten

Seit ML2 (D113), nur auf diesem Gerät, im eigenen Ordner der App (D106):

- **Aufgabe:** Kennung, Titel, Notiz, Kategorie, Priorität (1 bis 5), Status, geschätzte Dauer, fällig am (Tag, gespeichert als 12 Uhr; freiwillig), Wiederholung (Text, z. B. `monate:1`), zählt ab dem Abhaken, Serienbeginn, Schritte, angelegt am, erledigt am. Pflicht ist nur der Titel.
- **Abschluss (Verlauf):** Kennung, Titel als Kopie, erledigt am, übersprungen, Stand vor dem Abhaken (für „Rückgängig“), Aufgabe (freiwillig). Bleibt, wenn die Aufgabe gelöscht wird.
- **Aufgabenvorlage:** eigene Vorlage mit den Angaben einer Aufgabe, ohne Termin. Die 48 mitgelieferten stehen im Programm.
- **Kalendertermin** (seit ML3, D114): Kennung, Titel, Ort, Notiz, Kategorie, ganztägig, Beginn, Ende (ganztägig: Tage, gespeichert als 12 Uhr), Wiederholung (Text), letzter Tag der Serie (freiwillig), Ausnahmen (Tage ohne Termin), angelegt am. Pflicht ist nur der Titel. Eine Serie ist ein Eintrag; die einzelnen Termine werden beim Anzeigen berechnet. „Nur diesen“ ändern legt eine Ausnahme und einen eigenen Termin an, „ab hier“ beendet die Serie und beginnt eine neue.
- Die Sicherung enthält alles (Datenversion 2; Version 1 aus ML2 bleibt lesbar).
- Als Einstellung, nicht in der Sicherung: was der Kalender zeigt, gewählte Bundesländer und die zuletzt geladenen Schulferien mit Stand.

Weitere:

- Schalter „iCloud-Abgleich“ (anfangs aus). [bestätigt, 2a]
- Datum der letzten Gesamtsicherung „Alle Apps sichern“. [bestätigt, 6a]
- Weitere Einstellungen folgen in P6 (O11).

### 4.2 Termine (Apple Kalender, nur lesen)

- Die Termine des gezeigten Zeitraums (auf „Heute“: heute und morgen, seit ML3 auch im Kalender) werden bei jedem Öffnen direkt aus dem Apple Kalender gelesen und **nicht gespeichert**. [Vorschlag, G6]
- Der Apple Kalender liegt ohnehin auf dem Gerät, die Kachel funktioniert also auch ohne Internet.
- Dafür fragt das Gerät einmal nach der Freigabe „Kalender: Vollzugriff“. Apple bietet zum Lesen keine schwächere Stufe an. [Vorschlag]

### 4.3 Austauschablage (Meldungen der Apps an Mein Leben)

Die Apps schreiben, Mein Leben liest nur. [Vorschlag, G7]

**Tagesaufgabe** – für die Kachel „Tägliche Aufgaben“ (D012)

| Feld | Bedeutung | Beispiel |
|---|---|---|
| Kennung | Eindeutige Nummer | – |
| Von App | Welche App meldet die Aufgabe | Mein Garten |
| Titel | Kurztext | „Gießen“ |
| Fällig am | Datum | 13.12.2026 |
| Erledigt | Ja/Nein. Wird nur von der meldenden App gesetzt (D018). | Nein |
| Sprungziel | Wohin Mein Leben beim Antippen springt (technischer Weg O12, P7) | Mein Garten → Gartenarbeit |

**Mitteilung** – für die Kachel „Nachrichten“ (D013, eigene Apps)

| Feld | Bedeutung | Beispiel |
|---|---|---|
| Kennung | Eindeutige Nummer | – |
| Von App | Welche App meldet | Mein Wetter |
| Titel, Text | Inhalt | „Frostwarnung heute Nacht“ |
| Erstellt am | Zeitpunkt | 13.12.2026, 16:00 |
| Gültig bis | Danach wird sie nicht mehr gezeigt | 14.12.2026, 10:00 |
| Sprungziel | Wie bei der Tagesaufgabe | Mein Wetter → Warnungen |

**Wetter-Kurzinfo** – für die Kachel „Wetter“ (NAVIGATION.md 2.2), geschrieben von Mein Wetter

| Feld | Bedeutung |
|---|---|
| Ort | Name des Wohnorts oder des aktuellen Standorts (nur der Name, keine Koordinaten) |
| Temperatur, Wettersymbol, Höchst- und Tiefstwert | wie in Mein Wetter |
| Aktive Warnung | Überschrift der schwersten Warnung, falls vorhanden |
| Stand | Zeitpunkt der Daten |

- Medien-Nachrichten (A12) kommen später dazu; ihr Format wird mit A12 festgelegt (O10).
- Alte Meldungen (erledigt, abgelaufen oder älter als 7 Tage) werden von der meldenden App entfernt. [Vorschlag]
- **Voraussetzung:** Die Austauschablage braucht ein kostenpflichtiges Apple-Entwicklerkonto (siehe O16).

## 5. Weitere Apps (Überblick)

Nur die Datenarten, die sich aus APP_KATALOG.md ergeben. Felder, Beziehungen und Einzelheiten werden vor dem Bau jeder App mit dem Auftraggeber festgelegt.

| App | Eigene Daten | Liefert an andere Apps (Austauschablage) |
|---|---|---|
| A02 Mein Garten (MG12 gebaut: siehe 5.1) | Pflanzen, Beete, Gartenarbeiten mit Erinnerung, Ernten | Tagesaufgaben (z. B. gießen) → Mein Leben; Ernte → Meine Küche |
| A05 Meine Küche | Rezepte, Vorrat, Essensplan | Fehlende Zutaten → Mein Einkauf |
| A06 Mein Einkauf | Einkaufslisten mit Einträgen | Einkaufsausgaben → Meine Finanzen |
| A07 Meine Finanzen | Einnahmen und Ausgaben (nur selbst eingetragen); Monatsübersicht wird berechnet, nicht gespeichert | – |
| A04 Mein Sport | Trainings | Trainingsdaten → Meine Gesundheit |
| A03 Meine Gesundheit | Medikamente, Arzttermine; Apple-Health-Werte nur anzeigen (G6) | – |
| A08 Meine Reisen | Reisen mit Ziel, Datum, Orten; Packlisten | Reisetermine → Mein Leben |
| A09 Meine Freizeit | Veranstaltungen, Ausflüge, Verweise auf Komoot-Touren | Veranstaltungen → Mein Leben |
| A11–A16 | werden später festgelegt (D015) | – |

Hinweis zu Meine Gesundheit: Apple erlaubt nicht, Gesundheitsdaten aus Apple Health in iCloud abzulegen. Das ist ein weiterer Grund, sie nur anzuzeigen und nicht zu kopieren. Genau geprüft wird das vor dem Bau von A03.

### 5.1 Mein Garten (A02), Stand MG12
- **Garten:** Kennung, Name, Arten (mehrere möglich), Größe in m², Adresse, Licht, Ausrichtung, Wind und Mikroklima, Zugang, Wetterort (Name des Ortes in Mein Wetter), Notiz, Favorit, archiviert am, angelegt am. Pflicht ist nur der Name.
- **Gartenbereich:** Kennung, Name, Art, Größe, Licht, Notiz, angelegt am, Garten, übergeordneter Bereich (freiwillig, nie im Kreis).
- **Beet:** Kennung, Name, Typen (mehrere möglich), Größe, Höhe in cm, Lage, Nutzung, Zugang, Notiz, Favorit, archiviert am, angelegt am, Garten, Bereich (freiwillig, im selben Garten). Die alte Art aus MG1 bis MG3 bleibt gespeichert und wurde in Typen übernommen.
- **Beetvorlage:** eigene Vorlage mit den Angaben eines Beets, ohne Ort und Pflanzen.
- Beete aus MG1 bis MG3 und aus alten Sicherungen kommen beim ersten Start in den Garten „Mein Garten“ (D108).
- Flächen sind von Hand eingetragen. Fehlende Größen zählen nicht als 0; Sonnen- und Schattenbereiche überlagern andere und zählen nicht mit.
- **Pflanze:** Kennung, Name, Sorte, Anzahl, gepflanzt am (freiwillig), Status (aktiv, abgeerntet, entfernt), frostempfindlich, Notiz, angelegt am, Beet (freiwillig), Steckbrief (Kennung; leer = nach dem Namen gesucht). 0 Stück gibt es nur bei nicht mehr aktiven Pflanzen.
- **Bestandsbewegung (MG5):** Kennung, Art (z. B. gekauft, vermehrt, abgestorben, abgegeben, Anzahl berichtigt), Menge mit Vorzeichen, Datum, Notiz, angelegt am, Pflanze. Der Anfangsbestand wird ausgerechnet; nur der neueste Eintrag lässt sich zurücknehmen.
- **Pflanzenfoto (MG5, seit MG7 auch zu einer Ernte):** Kennung, aufgenommen am, Bild (JPEG, längste Seite 1600 Punkte, ohne Ort und andere Zusatzangaben), Pflanze.
- **Pflanzenwunsch (MG5):** Kennung, Name, Sorte, Anzahl, Dringlichkeit, Steckbrief, Wunschbeet, Notiz, angelegt am. Zählt nie zum Bestand.
- **Eigener Steckbrief (MG5):** Schlüssel, Inhalt als JSON, angelegt am. Hat er die Kennung eines mitgelieferten Steckbriefs, ersetzt er ihn in der Anzeige. Mitgelieferte Steckbriefe sind Teil der App, nicht der Daten (`Dokumentation/Pflanzenbibliothek.md`).
- Wird eine Pflanze gelöscht, gehen Bestandsverlauf und Fotos mit. Ihre Ernten bleiben mit dem letzten Namen erhalten.
- **Ernte (MG7):** Kennung, Name, Sorte und Beetname als Kopie, Datum, brauchbare Menge, Einheit, Qualität (freiwillig), Verlust mit Grund (zählt nicht zur Menge), Notiz, angelegt am, Pflanze und Beet (beide freiwillig).
- **Verwendung (MG7):** Kennung, Art (verbraucht, haltbar gemacht, verschenkt, für Saatgut, verdorben, sonstiges), Menge in der Einheit der Ernte, Datum, Notiz, angelegt am, Ernte. Rest = Menge minus Verwendungen; er wird ausgerechnet und nie negativ.
- **Lagerartikel (MG7):** Kennung, Name, Gruppe, Charge oder Jahrgang, Menge, Einheit, Mindestbestand (freiwillig), Lagerort (Text), haltbar bis (freiwillig), Notiz, angelegt am. Verschiedene Chargen sind eigene Artikel.
- **Lagerbewegung (MG7):** Kennung, Art (Zugang, Verbrauch, entsorgt oder abgegeben, Inventur), Menge mit Vorzeichen, Datum, Notiz, angelegt am, Artikel. Nur die neueste lässt sich zurücknehmen; mehr als vorhanden kann nicht abgehen.
- **Keimtest (MG7):** Kennung, Datum, ausgelegte und gekeimte Körner, Notiz, angelegt am, Artikel. **Ausleihe (MG7):** Kennung, an wen, seit, zurück am, Notiz, angelegt am, Artikel. Beide ändern den Bestand nicht.
- **Anbau (MG8):** Kennung, Name, Sorte, Steckbrief, im Beet ab, im Beet bis (freiwillig), Stand (geplant, angebaut, beendet, ausgefallen), Anzahl (freiwillig), Notiz, Beetname als Kopie, angelegt am, Beet, Pflanze (freiwillig). Ausgefallenes zählt nicht zur Fruchtfolge.
- **Anzucht (MG8):** Kennung, Name, Sorte, Steckbrief, gesät am, Zahl der Samen, gekeimt und wann, pikiert am, verloren, ausgepflanzt, Standort, Notiz, beendet, Name des Saatguts als Kopie, angelegt am, Saatgut (Lagerartikel, freiwillig). Keimquote und Rest werden ausgerechnet.
- Eigene Steckbriefe haben seit MG8 zusätzlich Vorziehen, Auspflanzen, Anbaupause, gute und schlechte Nachbarn (alle freiwillig).
- **Eigene Arbeitsvorlage (MG9):** Kennung, Name, Art, Schritte, Werkzeug, Material, Sicherheit (je Zeile ein Eintrag), Hinweis auf Schnittzeit, nur bei frostfreiem Wetter, geschätzte Minuten, angelegt am. Die 48 mitgelieferten Vorlagen sind Teil der App (`Ressourcen/Arbeitsvorlagen.json`), nicht der Daten.
- **Wassereintrag (MG9):** Kennung, Art (gegossen in Litern für ein Beet, Regen in mm für einen Garten), Menge, Datum, Herkunft des Wassers (freiwillig), Notiz, Name des Ortes als Kopie, angelegt am, Beet oder Garten. Liter je m² werden aus der Beetgröße ausgerechnet; ohne Größe bleiben sie unbekannt.
- **Bodenmessung (MG9):** Kennung, Messgröße, eigener Name, Wert, Einheit, Datum, Verfahren, Tiefe in cm, Notiz, Beetname als Kopie, angelegt am, Beet. Nur gleiche Größe mit gleicher Einheit bildet eine Reihe.
- **Bodengabe (MG9):** Kennung, Art (Dünger, Kompost, Kalk, Mulch, sonstiges), Name, Menge (freiwillig), Einheit, Datum, aus dem Bestand, Notiz, Beetname als Kopie, angelegt am, Beet.
- **Kompost (MG9):** Kennung, Name, Standort, begonnen am, Stand (nur von Hand), Notiz, angelegt am. **Kompostereignis (MG9):** Kennung, Art, Wert in Litern oder °C (freiwillig), Datum, Notiz, angelegt am, Kompost; wird mit ihm gelöscht.
- **Gartenplan (MG10):** Der Garten hat dazu Breite und Länge des Plans in m, die Richtung des Nordpfeils und die Ebenen (Reihenfolge, sichtbar, gesperrt, eigene). Ohne Breite und Länge gibt es keinen Plan.
- **Planobjekt (MG10):** Kennung, Garten, Beet (freiwillig) und der Inhalt als JSON: Art, Name, Form mit Lage, Maßen in m, Drehung und Punkten, Höhe, Material, Farbe, Ebene, Herkunft der Maße, Genauigkeit in cm, Notiz, gesperrt, Rang. Wird ein Beet gelöscht, bleibt die Zeichnung mit seinem Namen stehen; mit dem Garten wird sie gelöscht. Ein Beet steht höchstens einmal im Plan.
- **Pflanzgruppe (MG10):** Kennung, Beet und der Inhalt als JSON: Name, Sorte, Steckbrief, Pflanzabstand in cm (freiwillig), Jahr, mehrjährig, Plätze in cm ab der Beetmitte, Notiz. Wird mit dem Beet gelöscht. Sie ändert weder Pflanzenbestand noch Anbauplan.
- **Blühbeobachtung (MG11):** Kennung, erste Blüte, letzte Blüte (freiwillig), Notiz, angelegt am, Pflanze; wird mit ihr gelöscht. Ohne Ende zählt sie im laufenden Jahr bis heute, in früheren Jahren nur den ersten Monat.
- **Staudenkombination (MG11):** Kennung, Name, angelegt am und der Inhalt als JSON: Notiz, Idee, Fläche in m², Licht, Boden, Blickrichtung, Beet (nur die Kennung) und je Pflanze Name, Steckbrief, Aufgabe, Anteil in %, eigene Annahme Stück je m² oder feste Stückzahl. Sie ändert weder Bestand noch Pflanzplan.
- **Gesundheitsfall (MG12):** Kennung, Titel, angelegt am und der Inhalt als JSON: Pflanze und Beet (nur die Kennungen), Name als Kopie, bemerkt am, abgeschlossen am und Ergebnis, Beobachtungen (Datum, Symptome, Ausbreitung, Notiz), Verdacht (Name, Art, Stand, Quelle, Notiz, Datum), Maßnahmen (Art, Text, erledigt am, Wirkung, Nebenwirkung, bei Mitteln: Zulassung geprüft, Etikett gelesen, Wartezeit laut Etikett als Text), Kennung der Nachkontrolle (eine Gartenarbeit), Notiz.
- **Tagebucheintrag (MG12):** Kennung, Datum, Titel, im Papierkorb seit, geändert am, angelegt am, frühere Fassungen (JSON: Stand, Titel, Text, Schlagwörter) und der Inhalt als JSON: Text (Markdown), Schlagwörter, Bezug (Garten, Beet oder Pflanze, nur die Kennung), Name als Kopie, übernommene Ereignisse (Art, Datum, Text als Kopie).
- **Gartenbild (MG12):** Kennung, aufgenommen am, Bild (wie Pflanzenfotos), Kennung des Falls oder Eintrags. Wird mit ihm gelöscht.
- Steckbriefe haben seit MG11 zusätzlich Blütenfarben, Laub, Stück je m², Geselligkeit, Lebensbereich und Winterbild (alle freiwillig; die letzten vier nur aus eigenen Angaben).
- Beete haben seit MG9 zusätzlich Bodenart, Humus, Verdichtung, Wasserabzug und eine Bodennotiz (alle freiwillig).
- Mengen haben höchstens zwei Nachkommastellen. Zusammengezählt werden nur g mit kg und ml mit l, nie Stück mit Gewicht.
- **Gartenarbeit:** Kennung, Titel, Art, fällig am (Tag, gespeichert als 12 Uhr), Wiederholung (Text, z. B. `tage:3`), erinnern, abgeschlossen, angelegt am, Garten, Bereich, Beet oder Pflanze (höchstens eines; keines = alle Gärten). Seit MG9 dazu: Vorlage, Schritte (Kopie), geschätzte Minuten, laufende Zeitmessung (Beginn und gesammelte Sekunden). Arbeiten in archivierten Gärten und Beeten ruhen.
- **Erledigung (Verlauf):** Kennung, Titel und „wofür“ als Kopie, erledigt am, war fällig am (für „Rückgängig“), Arbeit (freiwillig). Seit MG9 dazu: Art, Dauer in Minuten (freiwillig, nie aus dem Abhaken abgeleitet), geschätzte Minuten, Personen, teilweise, Notiz, geändert am.
- Wird ein Beet oder eine Pflanze gelöscht, bleiben Pflanzen und Arbeiten ohne diese Zuordnung erhalten. Wird eine Arbeit gelöscht, bleibt ihr Verlauf.
- Austausch (MG3, keine neuen eigenen Daten): liest `garten` aus der Ablage von Mein Wetter (Ort, Liter je m², Begründung, Frost, Stand; gilt nur am selben Tag) und meldet offene Arbeiten bis 14 Tage im Voraus als Tagesaufgaben.
- Der Speicher liegt im eigenen Ordner der App, nicht in der App-Gruppe (D106).
- Die Sicherung enthält alles (Datenversion 9, auch Fotos; Versionen 1 bis 8 bleiben lesbar).

## 6. Abgleich zwischen den eigenen Geräten (iCloud)

| Punkt | Festlegung | Status |
|---|---|---|
| Weg | Private iCloud-Datenbank der Person (SwiftData mit CloudKit). Die Daten liegen im iCloud-Konto der Person, nicht beim Entwickler. | [bestätigt, 1a] |
| Standard | Ausgeschaltet; je App in den Einstellungen einschaltbar. | [bestätigt, 2a] |
| Was wird abgeglichen | Nur eigene Daten (z. B. Orte). Nicht: Zwischenspeicher, Austauschablage, Zugangsschlüssel. | [Vorschlag] |
| Empfehlung | In den iCloud-Einstellungen des Geräts den „Erweiterten Datenschutz“ einschalten; dann kann auch Apple die Daten nicht lesen. | [Vorschlag, Hinweis in den App-Einstellungen] |
| Voraussetzung | Kostenpflichtiges Apple-Entwicklerkonto (O16). | – |

## 7. Sicherung und Wiederherstellung (LifeBackup)

| Punkt | Festlegung | Status |
|---|---|---|
| Auslöser | Von Hand: „Sicherung erstellen“ in jeder App; „Alle Apps sichern“ in Mein Leben. | [bestätigt, 6a] |
| Speicherort | Die Person wählt den Ort selbst (z. B. Ordner auf dem Mac über die App „Dateien“). | [bestätigt, 6a] |
| Erinnerung | Mitteilung, wenn die letzte Sicherung älter als 30 Tage ist (über LifeNotify). | [bestätigt, 6a] |
| Verschlüsselung | Mit einem Passwort, das die Person beim Sichern festlegt. Das Passwort wird nicht gespeichert. Ohne Passwort ist die Sicherung nicht lesbar. | [bestätigt, 7a] |
| Inhalt | Eigene Daten der App mit Versionsnummer des Datenmodells. Nicht enthalten: Zwischenspeicher, Austauschablage, Zugangsschlüssel. Mein Wetter ab 2.0 (W4): auch Kachel-Auswahl, Sport-Grenzwerte, eigene Schwellen und das Archiv; ältere Sicherungen bleiben lesbar. | [Vorschlag] |
| Dateiformat | Eine Datei je App, bei „Alle Apps sichern“ eine Sammeldatei. Innen ein lesbares Format (JSON), außen verschlüsselt. | [Vorschlag] |
| Wiederherstellen | Datei und Passwort auswählen; nach Rückfrage **ersetzt** die Sicherung die aktuellen Daten der App. Ältere Sicherungen werden auf die aktuelle Modellversion umgestellt. | [Vorschlag] |
| Auch für Umzug | Dieselbe Datei dient zum Übertragen auf ein neues Gerät (Export/Import). | [Vorschlag] |

## 8. Daten löschen

- In den Einstellungen jeder App: „Alle Daten dieser App löschen“ mit Rückfrage. Ist der iCloud-Abgleich eingeschaltet, wird gefragt, ob die Daten auch in iCloud gelöscht werden sollen. [Vorschlag]
- Wird eine App vom Gerät entfernt, löscht das Betriebssystem ihre lokalen Daten.

## 9. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O16 | **Kostenpflichtiges Apple-Entwicklerkonto** (99 € im Jahr) fehlt bisher (Interview 3b). Ohne es gibt es keinen iCloud-Abgleich und keine Austauschablage; Mein Leben könnte dann das Wetter aus Mein Wetter nicht anzeigen, und selbst installierte Apps laufen nur 7 Tage. Entscheidung spätestens in P8. | P8 |
| O7 | Datenquelle der Wettervorhersage – **gelöst in P6: Bright Sky (DWD-Daten), D030** | P6 |
| O10 | Format der Medien-Nachrichten (A12) | später |
| O11 | Weitere Inhalte der Einstellungen – **gelöst in P6 (D034, PACKAGES.md 7)** | P6 |
| O12 | Technischer Weg der Sprungziele – **gelöst in P7: eigene App-Adressen (D041, ARCHITECTURE.md 4)** | P7 |
| O2 | Übernahme aus Obsidian – bleibt verschoben, bis Mein Wissen festgelegt ist [bestätigt, 9a] | später |
| O17 | Datenmodelle von A02–A09 im Detail | P15, je App vor dem Bau |
