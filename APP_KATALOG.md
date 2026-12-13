# App-Katalog – Phase P2

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), die LifeConnect-Vorgabe (`Dokumentation/Konzepte/LifeConnect-Vorgabe.md`) und das P2-Interview mit dem Auftraggeber am 13.12.2026. Es steht nur, was der Auftraggeber gesagt oder ausdrücklich bestätigt hat. Die Aufgaben wurden als Vorschlag vorgelegt und vom Auftraggeber bestätigt oder ergänzt.

## 1. Übersicht

| Nr. | App | Kurzbeschreibung | Reihenfolge | Entwicklungsstand |
|---|---|---|---|---|
| A01 | Mein Leben | Zentrale App: Tagesüberblick, öffnet alle anderen Apps | 1 | Geplant, Aufgaben festgelegt |
| A10 | Mein Wetter | Wetter, Vorhersage, DWD-Warnungen | 2 | Geplant, Aufgaben festgelegt |
| A02 | Mein Garten | Pflanzen, Beete, Gartenarbeiten, Ernte | 3 | Geplant, Aufgaben festgelegt |
| A05 | Meine Küche | Rezepte, Vorrat, Essensplan | 4 | Geplant, Aufgaben festgelegt |
| A06 | Mein Einkauf | Einkaufslisten | 5 | Geplant, Aufgaben festgelegt |
| A07 | Meine Finanzen | Einnahmen und Ausgaben | 6 | Geplant, Aufgaben festgelegt |
| A04 | Mein Sport | Trainings erfassen und auswerten | 7 | Geplant, Aufgaben festgelegt |
| A03 | Meine Gesundheit | Health-Werte, Medikamente, Termine | 8 | Geplant, Aufgaben festgelegt |
| A08 | Meine Reisen | Reiseplanung mit Packliste | 9 | Geplant, Aufgaben festgelegt |
| A09 | Meine Freizeit | Veranstaltungen, Ausflüge, Komoot-Touren | 10 | Geplant, Aufgaben festgelegt |
| A11 | Mein Wissen | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |
| A12 | Meine Nachrichten | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |
| A13 | Mein Zuhause | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |
| A14 | Meine Fotos | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |
| A15 | Meine Technik | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |
| A16 | Meine Projekte | Aufgaben werden später festgelegt | 11–16 | Geplant, verschoben |

„Entwicklungsstand“: Es gibt für keine App Programmcode. Programmierung erst nach Freigabe von P7 und P8.

## 2. Apps im Einzelnen

### A01 Mein Leben (erste Referenz)
- Zentrale App. Öffnet die anderen Apps. Einträge werden nur in der jeweiligen App angelegt und geändert, nicht in Mein Leben (D009).
- Zeigt beim Öffnen zuerst: **Wetter**, **Termine**, **tägliche Aufgaben**, **Nachrichten**.
- **Termine:** vorerst aus dem Apple Kalender, nur Anzeige. Später zusätzlich aus den anderen Apps (z. B. Reisetermine, Veranstaltungen).
- **Tägliche Aufgaben:** jede App meldet ihre eigenen Aufgaben (z. B. Mein Garten: „gießen“).
- **Nachrichten:** beides, Nachrichten aus Medien (über Meine Nachrichten) und Mitteilungen der eigenen Apps.

### A10 Mein Wetter (erste Referenz)
- Aktuelles Wetter und Vorhersage für den Wohnort.
- Wetter am **aktuellen Standort**.
- Unwetter- und Frostwarnungen vom DWD.
- Weitere Orte speicherbar.
- Spätere Erweiterungen möglich („vorerst“).

### A02 Mein Garten
- Pflanzen und Beete verwalten.
- Gartenarbeiten mit Erinnerung (z. B. gießen).
- Ernte erfassen.

### A03 Meine Gesundheit
- Freigegebene Werte aus Apple Health anzeigen.
- Trainingsdaten von Mein Sport.
- Medikamente.
- Termine (z. B. Arzttermine).

### A04 Mein Sport
- Trainings erfassen und auswerten.

### A05 Meine Küche
- Rezepte, Vorrat und Essensplan.

### A06 Mein Einkauf
- Einkaufslisten.

### A07 Meine Finanzen
- Einnahmen und Ausgaben, Übersicht pro Monat.
- Daten werden **nur selbst eingetragen**, kein Einlesen von Bankdaten.

### A08 Meine Reisen
- Reisen planen mit Ziel, Datum und Orten (Apple Karten).
- Packliste.

### A09 Meine Freizeit
- Veranstaltungen und Ausflüge.
- Komoot-Touren.

### A11 bis A16 (verschoben)
Mein Wissen, Meine Nachrichten, Mein Zuhause, Meine Fotos, Meine Technik und Meine Projekte gehören weiter zum Projekt. Ihre Aufgaben legt der Auftraggeber später fest. Ausnahme: Medien-Nachrichten sollen in Mein Leben erscheinen (siehe A01); die Quellen werden mit A12 festgelegt.

## 3. Abhängigkeiten (Datenaustausch über LifeConnect)

| Von | An | Was |
|---|---|---|
| Mein Wetter | Mein Leben | Wetter für den Tagesüberblick |
| Mein Wetter | Mein Garten | Frostwarnungen |
| Mein Wetter | Meine Reisen | Reisewetter |
| Mein Garten | Mein Leben | Heutige Gartenarbeiten |
| Mein Garten | Meine Küche | Geerntetes Gemüse |
| Meine Küche | Mein Einkauf | Fehlende Zutaten |
| Mein Einkauf | Meine Finanzen | Einkaufsausgaben |
| Mein Sport | Meine Gesundheit | Trainingsdaten |
| Meine Reisen | Mein Leben | Reisetermine |
| Meine Freizeit | Mein Leben | Veranstaltungen |
| Mein Wissen | Mein Garten | Pflanzensteckbriefe (erst wenn A11 festgelegt ist) |
| Meine Nachrichten | Mein Leben | Medien-Nachrichten (erst wenn A12 festgelegt ist) |
| Alle Apps | Mein Leben | Tägliche Aufgaben und Mitteilungen |

Externe Anbindungen: Apple Kalender (Mein Leben), Apple Health (Meine Gesundheit), Apple Karten (Meine Reisen), DWD (Mein Wetter), Komoot (Meine Freizeit).

Jede App bleibt eigenständig nutzbar (LifeConnect-Vorgabe).

## 4. Abgrenzung

- Mein Leben zeigt an und öffnet, es legt keine Einträge an.
- Tägliche Aufgaben kommen aus den Apps, nicht aus Apple Erinnerungen.
- Komoot gehört zu Meine Freizeit, nicht zu Mein Sport.
- Arzttermine und Medikamente gehören zu Meine Gesundheit.
- Meine Finanzen hat keine Bankanbindung.

## 5. Reihenfolge der Entwicklung

1. Mein Leben und 2. Mein Wetter (erste Referenz, P9–P14), 3. Mein Garten, 4. Meine Küche, 5. Mein Einkauf, 6. Meine Finanzen, 7. Mein Sport, 8. Meine Gesundheit, 9. Meine Reisen, 10. Meine Freizeit, 11.–16. die verschobenen Apps (Reihenfolge später).

Die Reihenfolge ab Platz 4 folgt den Datenflüssen und wurde vom Auftraggeber bestätigt (13.12.2026).

## 6. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O2 | Welche Daten aus Obsidian übernommen werden (hängt an Mein Wissen, verschoben) | später |
| O6 | Aufgaben und Reihenfolge von A11 bis A16 | später |
| O7 | Datenquelle für die Wettervorhersage (DWD ist für Warnungen genannt) – **gelöst in P6: Bright Sky (DWD-Daten), D030** | P6 |
| O8 | Standortfreigabe für Mein Wetter (Datenschutz) – **gelöst in P5 (D025)** | P5 |

Erledigt aus P1: **O4** – Termine kommen vorerst aus dem Apple Kalender, tägliche Aufgaben melden die Apps selbst.
