# App-Struktur und Navigation – Phase P3

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), APP_KATALOG.md (P2) und das P3-Interview mit dem Auftraggeber am 13.12.2026. Schwerpunkt sind die erste Referenz **Mein Leben (A01)** und **Mein Wetter (A10)**. Für die übrigen Apps wird nur das gemeinsame Bedienmuster festgelegt.

Kennzeichnung: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt. **[Vorschlag]** = von Claude vorgeschlagen, mit der Abnahme am 13.12.2026 bestätigt.

Zum Anschauen gibt es einen klickbaren Prototyp: [`Dokumentation/Konzepte/Prototyp/P03_Prototyp.html`](Dokumentation/Konzepte/Prototyp/P03_Prototyp.html) (im Browser öffnen, kein App-Code, nur Beispieldaten).

## 1. Gemeinsames Bedienmuster aller Apps

| Gerät | Navigation | Status |
|---|---|---|
| iPhone | Leiste unten mit den Bereichen der App (Tab-Leiste, höchstens 5 Bereiche) | [bestätigt] |
| iPad | Seitenleiste links mit denselben Bereichen, Inhalt rechts | [bestätigt] |
| Mac | Seitenleiste links wie auf dem iPad, dazu die übliche Menüleiste mit Tastenkürzeln (z. B. ⌘1, ⌘2 für die Bereiche, ⌘, für Einstellungen) | Seitenleiste [bestätigt], Menüleiste und Tastenkürzel [Vorschlag] |

Weitere Regeln für alle Apps:
- Jede App hat dieselben Bereiche auf allen drei Geräten, nur anders angeordnet. [Vorschlag, folgt aus K2 „alle Apps sehen gleich aus und bedienen sich gleich“]
- Jede App hat einen Bereich **Einstellungen** als letzten Bereich. [Vorschlag, bestätigt für Mein Leben und Mein Wetter] Inhalt der Einstellungen folgt in P6 (Paket LifeSettings).
- Innerhalb eines Bereichs geht es per Tippen auf einen Eintrag in die Detailansicht und mit „Zurück“ wieder heraus (Apple-Standard). [Vorschlag]
- Ohne Internet zeigen die Apps die zuletzt geladenen Daten mit dem Hinweis „Stand: Uhrzeit“. [Vorschlag, folgt aus S4]

## 2. Mein Leben (A01)

### 2.1 Bereiche [bestätigt]

| Bereich | Inhalt |
|---|---|
| **Heute** | Tagesüberblick (Startbildschirm) |
| **Planen** | Eigene Aufgaben, daneben die Aufgaben der Apps [ML2, D113]; oben umschaltbar auf den Kalender mit Monat, Woche, Tag und Liste [ML3, D114]; später Erinnerungen, Countdowns |
| **Apps** | Alle Apps zum Öffnen |
| **Einstellungen** | Einstellungen von Mein Leben (Inhalt in P6) |

### 2.2 Bereich „Heute“ (Startbildschirm)

Ganz oben: Wochentag, Datum, Kalenderwoche und Uhrzeit, digital oder analog (Wahl in den Einstellungen). [bestätigt, 15.12.2026, D103]

Darunter die Karten des gewählten Profils (Alltag, Morgen, Abend, Garten). Oben rechts wechselt man das Profil und öffnet „Karten anpassen“: ein- und ausblenden, Reihenfolge ändern, zurücksetzen. Jedes Profil merkt sich seine Karten. [ML1, D112]

Das Profil „Alltag“ zeigt anfangs diese Karten [bestätigt]:

| Kachel | Inhalt | Tippen öffnet |
|---|---|---|
| **Wetter** | Ort, Temperatur, Wettersymbol, Höchst- und Tiefstwert, eine aktive DWD-Warnung falls vorhanden [bestätigt] | Mein Wetter [bestätigt] |
| **Termine** | Heutige eigene Termine, Feiertage und die Termine aus dem Apple Kalender, diese nur zur Anzeige (D012, D114) | „Kalender öffnen“: Planen, Kalender (seit ML3). Dort öffnet ein Apple-Termin den Apple Kalender |
| **Tägliche Aufgaben** | Seit ML2 zuerst die eigenen Aufgaben mit Haken. Darunter Aufgaben, die die Apps melden, mit Name der App (z. B. „Gießen – Mein Garten“) | Die App, die die Aufgabe gemeldet hat. Abgehakt wird dort, nicht in Mein Leben [bestätigt]. Gebaut mit Mein Garten MG3: heute Fälliges und Überfälliges, höchstens 6 Zeilen |
| **Nachrichten** | Mitteilungen der eigenen Apps und Medien-Nachrichten (D013) | Mitteilung: die meldende App [Vorschlag]. Medien-Nachricht: offen, hängt an Meine Nachrichten (A12, verschoben) |

Weitere Karten seit ML1: **Termine morgen** (Apple Kalender), **Gießen und Frost** und **Draußen trainieren** (beide aus Mein Wetter). Zeigt ein Profil weder Wetter noch Nachrichten, stehen gültige Unwetterwarnungen oben.

Als letzte Karte: **App-Symbole** zum direkten Öffnen [bestätigt]. Dort stehen alle verfügbaren Apps (O9, entschieden in P4, siehe DESIGN.md).

Solange eine App noch nicht gebaut ist, liefert sie keine Aufgaben oder Mitteilungen. In der ersten Version kommen Daten also nur von Mein Wetter und dem Apple Kalender. [folgt aus der Reihenfolge D014]

### 2.3 Bereich „Apps“

- Raster mit den App-Symbolen. [bestätigt]
- Es werden alle 16 Apps gezeigt. Apps, die es noch nicht gibt, erscheinen blass mit dem Hinweis „noch nicht verfügbar“. [Vorschlag]
- Ist eine App gebaut, aber auf diesem Gerät nicht installiert, erscheint ein Hinweis. [Vorschlag]
- Reihenfolge: nach Nummer A01–A16. [Vorschlag]

### 2.4 Weg durch die App (Beispiel)

Mein Leben öffnen → „Heute“ → Kachel „Tägliche Aufgaben“ → „Gießen – Mein Garten“ antippen → Mein Garten öffnet sich → dort abhaken → zurück zu Mein Leben: Aufgabe ist erledigt.

## 3. Mein Wetter (A10)

### 3.1 Bereiche [bestätigt]

| Bereich | Inhalt |
|---|---|
| **Wetter** | Wetter und Vorhersage je Ort |
| **Orte** | Gespeicherte Orte verwalten |
| **Warnungen** | DWD-Unwetter- und Frostwarnungen |
| **Einstellungen** | Einstellungen von Mein Wetter (Inhalt in P6) |

### 3.2 Bereich „Wetter“
- Zuerst der **aktuelle Standort**. Wohnort und gespeicherte Orte liegen daneben und werden per Wischen erreicht. [bestätigt]
- Je Ort: aktuelle Temperatur, Wettersymbol, Höchst- und Tiefstwert, aktive Warnung als Hinweis oben. [Vorschlag, entspricht der Wetter-Kachel]
- Vorhersage **stündlich für heute und morgen** und **für die nächsten 7 Tage**. [bestätigt]
- Ist die Standortfreigabe nicht erteilt, beginnt die Ansicht mit dem Wohnort. [Vorschlag; Datenschutz in P5, O8]

### 3.3 Bereich „Orte“
- Liste: aktueller Standort, Wohnort (markiert), weitere Orte. [Vorschlag]
- Ort hinzufügen über Suche nach Ortsname, Ort entfernen, Wohnort festlegen, Reihenfolge ändern. [Vorschlag]

### 3.4 Bereich „Warnungen“
- Liste der aktiven DWD-Warnungen für alle gespeicherten Orte, die schwerste zuerst. Tippen zeigt den vollständigen Warntext. [Vorschlag]
- Ohne Warnung: Hinweis „Keine Warnungen“. [Vorschlag]

## 3a. Mein Garten (A02), Stand MG12
- Bereiche: **Arbeiten** (Start), **Garten**, **Pflanzen**, **Ernte** (seit MG7), **Einstellungen**.
- Garten: eine Karte je Garten, Suche über Gärten, Bereiche und Beete, Menü mit Archiv und eigenen Beetvorlagen. Karte → Garten (Angaben, Bereiche als Baum, Beete, Fläche, Arbeiten) → Bereich oder Beet.
- Arbeiten: Überfällig, Heute, Demnächst; von dort zum Verlauf und zur einzelnen Arbeit. Beet- und Pflanzenseiten zeigen ihre Arbeiten.
- Arbeiten beginnt mit dem Gartenwetter aus Mein Wetter (gießen oder nicht, Frost). Fehlt eine Angabe von heute, führt ein Knopf zu Mein Wetter. Auf der Seite einer Gießarbeit steht es ebenfalls.
- App-Adresse `meingarten://` mit `arbeiten`, `garten` (bis MG3 `beete`), `pflanzen`, `ernte`, `einstellungen`.
- Ernte: Umschalter **Ernten** (nach Jahr), **Vergleich** (Summen je Pflanze und Jahr) und **Bestand** (Saatgut, Dünger, Erde, Pflanzenschutz, Werkzeug, Verbrauchsmaterial, mit Filter). Die Seite einer Pflanze zeigt ihre Ernten.
- Gemüse anbauen (MG8): Karte oben im Bereich „Garten“ und Eintrag im Menü. Umschalter **Kalender** (nach Monat), **Plan** (nach Jahr und Beet) und **Anzucht**. Von Plan und Beetseite geht es zu Fruchtfolge und Nachbarn des Beets.
- Pflege (MG9): Menü „Mehr“ im Bereich „Arbeiten“ mit **Arbeitsvorlagen** und **Urlaubsvertretung**. Die Seite einer Arbeit hat Zeitmessung und Schritte; Einträge im Verlauf öffnen die Einzelheiten der Ausführung.
- Wasser, Boden, Kompost (MG9): zweite Karte oben im Bereich „Garten“ und Eintrag im Menü. Umschalter **Wasser**, **Boden**, **Kompost**. Die Beetseite führt zu Boden und Wasser des Beets.
- Gartenplan (MG10): auf der Seite eines Gartens mit kleiner Vorschau. Oben Rückgängig, Wiederholen, Menü „Mehr“ (**Alle Objekte**, **Ebenen**, **Flächen**, **Abstand messen**, Anzeige, Größe und Norden, Plan löschen) und „+“ für die Objektbibliothek. Ein gewähltes Objekt wird unter dem Plan bearbeitet; von einem Beet geht es zum Beet und zum Pflanzplan.
- Pflanzplan (MG10): auf der Seite eines Beetes und im Gartenplan; oben die Zeichnung, darunter ausgewählter Platz, Pflanzen des Jahres und Hinweise.
- Stauden (MG11): dritte Karte oben im Bereich „Garten“ und Eintrag im Menü. Umschalter **Blüte** (Kalender), **Standort** (Suche, von dort „Passen meine Pflanzen zum Beet?“) und **Gestaltung** (eigene Kombinationen). Die Seite einer Pflanze hat den Abschnitt „Blüte“ zum Eintragen.
- Pflanzengesundheit und Gartentagebuch (MG12): vierte und fünfte Karte oben im Bereich „Garten“ und Einträge im Menü. Gesundheit: Liste mit Umschalter **Offen**, **Abgeschlossen**, **Alle** und Filter nach Symptom; die Seite eines Falls hat Beobachtungen, Fotos, Verdacht, Maßnahmen, Nachkontrolle und Abschluss. Tagebuch: Umschalter **Chronik** und **Rückblick**, Menü „Mehr“ mit Export und **Papierkorb**; ein Eintrag zeigt Text, Fotos, übernommene Ereignisse und frühere Fassungen. Die Seite einer Pflanze hat den Abschnitt „Gesundheit und Tagebuch“.

## 4. Bildschirmübersicht (erste Referenz)

| App | Bildschirm | iPhone | iPad und Mac |
|---|---|---|---|
| Mein Leben | Heute | Bereich 1 der Leiste | Seitenleiste, Kacheln in zwei Spalten |
| Mein Leben | Planen | Bereich 2 | Seitenleiste |
| Mein Leben | Apps | Bereich 3 | Seitenleiste, größeres Raster |
| Mein Leben | Einstellungen | Bereich 4 | Seitenleiste |
| Mein Wetter | Wetter (je Ort) | Bereich 1, Orte per Wischen | Seitenleiste, Vorhersage neben dem aktuellen Wetter |
| Mein Wetter | Orte, Ort hinzufügen | Bereich 2 | Seitenleiste |
| Mein Wetter | Warnungen, Warnung im Detail | Bereich 3 | Seitenleiste, Liste links, Text rechts |
| Mein Wetter | Einstellungen | Bereich 4 | Seitenleiste |

Die Spaltenaufteilung auf iPad und Mac ist in P12 umgesetzt (D077, D078); Tastenkürzel siehe D080. Farben, Schriften und Symbole stehen in DESIGN.md (P4). Der Prototyp zeigt deshalb nur die Anordnung, nicht das endgültige Aussehen.

## 5. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O9 | Welche App-Symbole unten auf „Heute“ stehen – **gelöst in P4: alle verfügbaren Apps** | P4 |
| O10 | Wohin eine Medien-Nachricht führt (hängt an A12) | später |
| O11 | Inhalt der Einstellungen in Mein Leben und Mein Wetter – **gelöst in P6 (D034, PACKAGES.md 7)** | P6 |
| O8 | Standortfreigabe für Mein Wetter (aus P2) – **gelöst in P5 (D025)** | P5 |
| O7 | Datenquelle der Vorhersage (aus P2) – **gelöst in P6 (D030)** | P6 |
| O12 | Technischer Weg, wie Mein Leben andere Apps öffnet – **gelöst in P7: eigene App-Adressen (D041, ARCHITECTURE.md 4)** | P7 |
