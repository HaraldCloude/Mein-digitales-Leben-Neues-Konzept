# App-Katalog – Phase P2

Stand: 15.12.2026 · Status: abgenommen am 13.12.2026; Erweiterung nach den Modulkonzepten (Abschnitt 7, A11 bis A16) zur Abnahme

Grundlage sind REQUIREMENTS.md (P1), die LifeConnect-Vorgabe (`Dokumentation/Konzepte/LifeConnect-Vorgabe.md`) und das P2-Interview mit dem Auftraggeber am 13.12.2026. Es steht nur, was der Auftraggeber gesagt oder ausdrücklich bestätigt hat. Die Aufgaben wurden als Vorschlag vorgelegt und vom Auftraggeber bestätigt oder ergänzt.

## 1. Übersicht

| Nr. | App | Kurzbeschreibung | Reihenfolge | Entwicklungsstand |
|---|---|---|---|---|
| A01 | Mein Leben | Zentrale App: Tagesüberblick, öffnet alle anderen Apps | 1 | Version 1.0 abgenommen, Ausbau vorgeschlagen |
| A10 | Mein Wetter | Wetter, Vorhersage, DWD-Warnungen | 2 | Version 2.0 (W1–W8) abgenommen, Ausbau vorgeschlagen |
| A02 | Mein Garten | Pflanzen, Beete, Gartenarbeiten, Ernte | 3 | Im Bau (MG4 von MG14) |
| A05 | Meine Küche | Rezepte, Vorrat, Essensplan | 4 | Geplant, Aufgaben festgelegt |
| A06 | Mein Einkauf | Einkaufslisten | 5 | Geplant, Aufgaben festgelegt |
| A07 | Meine Finanzen | Einnahmen und Ausgaben | 6 | Geplant, Aufgaben festgelegt |
| A04 | Mein Sport | Trainings erfassen und auswerten | 7 | Geplant, Aufgaben festgelegt |
| A03 | Meine Gesundheit | Health-Werte, Medikamente, Termine | 8 | Geplant, Aufgaben festgelegt |
| A08 | Meine Reisen | Reiseplanung mit Packliste | 9 | Geplant, Aufgaben festgelegt |
| A09 | Meine Freizeit | Veranstaltungen, Ausflüge, Komoot-Touren | 10 | Geplant, Aufgaben festgelegt |
| A11 | Mein Wissen | Wiki, Dokumente, Bücher, Lernen, Sprachen, Obsidian | 12 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |
| A12 | Meine Nachrichten | Nachrichten nach Themen und Region, Morgenbriefing, Leseliste | 11 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |
| A13 | Mein Zuhause | Räume, Inventar, Geräte, Hausarbeit, Wartung, Energie | 13 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |
| A14 | Meine Fotos | Archive, Importe, Auswahl, Schlagwörter, Bearbeitungsablauf | 16 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |
| A15 | Meine Technik | Geräte, Software, Abos, Datenträger, Sicherungen, Updates | 15 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |
| A16 | Meine Projekte | Ideen, Ziele, Phasen, Aufgaben, Roadmaps, Entscheidungen | 14 (Vorschlag) | Aufgaben nach Modulkonzept, zur Abnahme |

„Entwicklungsstand“: Stand 15.12.2026, Einzelheiten in ROADMAP.md. Jede neue Etappe beginnt erst nach Abnahme.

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

### A11 bis A16 (nach den Modulkonzepten, zur Abnahme)
- **A11 Mein Wissen:** Wiki, Wissensdatenbank, Dokumente, Bücher, Recherche, Wissensgraph, Lernkurse, Sprachen, Englisch, Lernkarten, Obsidian, Lernplanung.
- **A12 Meine Nachrichten:** Übersicht, Morgenbriefing, lokale Nachrichten, Deutschland, Europa und Welt, Technik, KI, Sport, Kultur, Quellen, Leseliste, Archiv. Die Quellen werden vor dem Bau gezeigt.
- **A13 Mein Zuhause:** Wohnbereiche, Inventar, Geräte, Hausarbeit, Reinigung, Wartung, Reparaturen, Energie, Haushaltsbestand, Dienstleister, Smart Home (nur lesen), Wohnprojekte.
- **A14 Meine Fotos:** Übersicht, Archive, Importe, Bildauswahl, Schlagwörter, Bearbeitung, Excire, Luminar, Apple Fotos, Ausrüstung, Planung, Erinnerungen. Originale werden nie verändert.
- **A15 Meine Technik:** Apple-Geräte, Computertechnik, Software, Abos, KI-Werkzeuge, Netzwerk, Datenträger, Datensicherungen, Updates, Lizenzen, Probleme, Planung.
- **A16 Meine Projekte:** Übersicht, Ideen, Ziele, Phasen, Aufgaben, Roadmaps, Entscheidungen, Dokumente, Kosten, Risiken, Abnahmen, Archiv.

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
| Mein Garten, Meine Küche, Mein Zuhause | Mein Einkauf | Fehlendes Material und Bedarf (nach Bestätigung) |
| Mein Einkauf | Meine Küche, Mein Zuhause | Gekaufte Ware als Zugang (nach Bestätigung) |
| Meine Küche | Meine Gesundheit | Bestätigter Verzehr und Nährwerte |
| Meine Reisen, Meine Freizeit, Mein Zuhause, Meine Projekte | Meine Finanzen | Kosten als Buchungsvorschlag |
| Meine Nachrichten | Meine Freizeit, Meine Technik | Hinweise auf Veranstaltungen und Updates |
| Mein Wetter | Mein Sport, Meine Fotos | Trainingsfenster, Licht und Wetter |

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
| O2 | Welche Daten aus Obsidian übernommen werden. Weg nach M11: von Hand, Markdown, bei Konflikt bleibt die vorhandene Fassung | mit A11 |
| O6 | Aufgaben von A11 bis A16 – nach den Modulkonzepten festgelegt, Reihenfolge vorgeschlagen (D109) | zur Abnahme |
| O23 | Meine Finanzen: Kontoauszüge als Datei einlesen (M07) oder weiter nur selbst eintragen | vor A07 |
| O24 | Mein Leben: eigene Aufgaben, Termine, Ziele und Tagebuch (M01) oder weiter nur anzeigen (D009) | vor ML2 |
| O7 | Datenquelle für die Wettervorhersage (DWD ist für Warnungen genannt) – **gelöst in P6: Bright Sky (DWD-Daten), D030** | P6 |
| O8 | Standortfreigabe für Mein Wetter (Datenschutz) – **gelöst in P5 (D025)** | P5 |

Erledigt aus P1: **O4** – Termine kommen vorerst aus dem Apple Kalender, tägliche Aufgaben melden die Apps selbst.

## 7. Erweiterung nach den Modulkonzepten (15.12.2026, zur Abnahme)

Seit dem 15.12.2026 gibt es für jede App ein Modulkonzept mit zwölf Teilen. Es erweitert die Aufgaben aus Abschnitt 2; was dort steht, bleibt enthalten. Umfang, Etappen und offene Fragen je App stehen in `Dokumentation/Konzepte/Gesamtplan_Module.md`, der Vergleich mit den fertigen Apps in `Dokumentation/Konzepte/Fachmodule_Vergleich.md`.

Abschnitt 4 gilt, bis O23 und O24 entschieden sind: Mein Leben legt keine Einträge an, Meine Finanzen liest keine Bankdaten ein.
