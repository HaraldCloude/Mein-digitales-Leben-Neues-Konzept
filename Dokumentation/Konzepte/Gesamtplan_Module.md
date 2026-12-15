# Gesamtplan nach den Modulkonzepten

- Stand: 15.12.2026, **abgenommen am 15.12.2026**
- Grundlage: `Fachmodule_Vergleich.md` und die Modulkonzepte M01 bis M16, Dienste D01 bis D20
- Dieser Plan ist keine Programmierfreigabe. Jede Etappe endet wie bisher mit Prüfung, Bildern und Abnahme (A bis E).

## 1. Umfang

16 Apps mit je 12 Teilen, also 192 Teile, dazu 20 gemeinsame Dienste. In den Teilkonzepten stehen rund 7200 einzelne Funktionen. Das ist viel mehr, als eine App auf einmal braucht. Deshalb baut jede Etappe zuerst das, was man täglich benutzt; Auswertungen, Apple Watch und seltene Funktionen kommen zuletzt. Zielgrößen wie „1000 Rezepte“ sind Ziele, die Konzepte enthalten keine Daten dazu.

## 2. Anpassungen an den fertigen Apps

### Gemeinsame Grundlagen

| Etappe | Inhalt | Betrifft |
|---|---|---|
| GD1 | Ruhezeit 22 bis 7 Uhr (Ausnahmen nur nach Freigabe), verdeckte Vorschau bei Mitteilungen, App auf Wunsch mit Face ID sperren, Sicherungs-Erinnerung nach 7 oder 30 Tagen, Farben und Symbole für A11 bis A16 | LifeNotify, LifeSettings, LifeDesign; Mein Leben, Mein Wetter, Mein Garten |

### Mein Leben 2.0 (eigene Einträge freigegeben, D110)

| Etappe | Inhalt | Teile |
|---|---|---|
| ML1 | Dashboard: Karten auswählen und ordnen, erste Profile, Mitteilungen der Apps in „Nachrichten“ | M01.01 |
| ML2 | Eigene Aufgaben mit Priorität, Serien und Vorlagen; Aufgaben der Apps stehen daneben und werden weiter in der App abgehakt | M01.03 |
| ML3 | Kalender: Monat, Woche, Tag, Agenda; Apple Kalender nur lesen; eigene Termine; Feiertage; Schulferien (Quelle vorher zeigen) | M01.04 |
| ML4 | Mein Tag: Zeitstrahl, Zeitblöcke, Routinen, Reserve, Rückblick | M01.02 |
| ML5 | Erinnerungen und Countdowns | M01.09, .08 |
| ML6 | Zeit: Timer, Stoppuhr, Pomodoro, Weltzeit, Tisch- und Nachtuhr; Wecker nach technischer Prüfung | M01.05 |
| ML7 | Gewohnheiten und Ziele | M01.06, .07 |
| ML8 | Tagebuch mit Sperre, Markdown-Export für Obsidian | M01.10 |
| ML9 | Assistent, Meine Module, „Alle Apps sichern“, Widgets, Auswertungen | M01.11, .12 |

Vorschlag für die Bereiche (höchstens fünf, D016):

| Bereich | Enthält |
|---|---|
| Heute | Dashboard, Mein Tag |
| Planen | Aufgaben, Kalender, Erinnerungen, Countdowns |
| Persönlich | Gewohnheiten, Ziele, Tagebuch, Zeit |
| Apps | alle Apps, Meine Module, Assistent |
| Einstellungen | wie bisher |

Feste Regel: Jeder Eintrag hat genau einen Platz. Persönliche Aufgaben gehören Mein Leben, Gartenarbeiten gehören Mein Garten. Nichts wird kopiert.

### Mein Wetter

| Etappe | Inhalt | Neue Quellen |
|---|---|---|
| W9 | 10 und 14 Tage mit Unsicherheit, Goldene und Blaue Stunde, Sonnenstand, weitere Sportarten, Verlauf der Warnungen | keine (Open-Meteo ist freigegeben) |
| W10 | Weitere Karten (Satellit, Temperatur, Wind), Ensemble | ja, vorher zeigen |
| W11 | Küste und See, Vergleich mit 1991 bis 2020, Güte der Vorhersage | ja, vorher zeigen |
| W12 | Eigene Wetterstation aus Datei, Profile, restliche Werte | keine |
| W13 | Polarlicht für Orte nördlich des 60. Breitengrads (D115), vorgezogen nach ML3 | NOAA, freigegeben am 15.12.2026 |

### Mein Garten

MG5 bis MG14 bleiben wie abgenommen (D107), mit den Ergänzungen aus `Fachmodule_Vergleich.md`, Abschnitt 4.

## 3. Vorgeschlagene Reihenfolge

1. GD1, ML1, ML2, ML3: Grundlagen und das tägliche Cockpit. Davon haben alle weiteren Apps etwas.
2. MG5 bis MG8: Mein Garten bis zum Anbaukalender.
3. W9 und ML4 bis ML6.
4. MG9 bis MG14, ML7 bis ML9, W10 bis W12.
5. Danach die neuen Apps ab Meine Küche (D014).

## 4. Neue Apps

Reihenfolge nach D014. Die genauen Etappen werden vor jeder App noch einmal vorgelegt.

| App | Etappen (Vorschlag) | Vorher klären |
|---|---|---|
| A05 Meine Küche | 1 Rezepte und Kochen mit Timern · 2 Lebensmittel und Vorräte · 3 Essensplan mit Bedarf · 4 Gartenküche · 5 Nährwerte · 6 Fermentation, Haltbarmachen, Grillen, Geräte · 7 Kochtagebuch | Quellen für Rezepte und Nährwerte; geprüfte Verfahren fürs Haltbarmachen |
| A06 Mein Einkauf | 1 Listen und Einkaufsmodus · 2 Produkte, Scanner · 3 Einkaufsbedarf aus Küche und Garten · 4 Händler, Preise · 5 Käufe, Bestellungen, Retouren · 6 Angebote, Coupons | Quellen für Angebote und Produkte |
| A07 Meine Finanzen | 1 Konten, Haushaltsbuch · 2 Budgets, Zahlungen · 3 Verträge, Versicherungen · 4 Rücklagen, Rente · 5 Vermögen, Immobilien · 6 Berichte | Kontoauszüge einlesen oder nicht (O23); Sperre der App |
| A04 Mein Sport | 1 Übungen, Trainingspläne · 2 Kraft, Ausdauer, Beweglichkeit · 3 Wandern, Radfahren mit GPX · 4 Studio, Geräte · 5 Statistik, Tagebuch | Standort, Apple Health |
| A03 Meine Gesundheit | 1 Vitalwerte, Gewicht · 2 Medikamente, Arzttermine · 3 Befunde, Vorsorge · 4 Schlaf, Wohlbefinden · 5 Ernährung, Fasten · 6 Berichte | Apple Health je Wert freigeben; keine Diagnosen, keine KI mit Gesundheitsdaten |
| A08 Meine Reisen | 1 Reisen, Tagesprogramm · 2 Vorbereitung, Dokumente · 3 Ziele, Sehenswürdigkeiten, Ideen · 4 Unterkünfte, Verkehr, Routen · 5 Kosten · 6 Reisetagebuch | Karten ohne Internet; Quellen für Orte |
| A09 Meine Freizeit | 1 Ideen, Favoriten, Planung · 2 Veranstaltungen, Kultur, Tickets · 3 Ausflüge, Natur, Sehenswürdigkeiten, Gastronomie · 4 Hobbys, Erlebnisse | Quellen für Veranstaltungen; Komoot |
| A12 Meine Nachrichten | 1 Quellen und Übersicht · 2 Morgenbriefing um 7 Uhr mit Vorlesen · 3 Themenbereiche · 4 Leseliste, Archiv | Nachrichtenquellen und ihre Nutzungsrechte |
| A11 Mein Wissen | 1 Wiki, Wissensdatenbank · 2 Dokumente, Bücher · 3 Lernkarten, Lernplanung · 4 Sprachen, Englisch mit Jane Eyre, Kurse · 5 Obsidian, Wissensgraph, Recherche | Textausgabe für Jane Eyre; Ordner von Obsidian |
| A13 Mein Zuhause | 1 Räume, Inventar, Geräte · 2 Hausarbeit, Reinigung, Wartung · 3 Haushaltsbestand, Reparaturen, Dienstleister · 4 Energie · 5 Wohnprojekte, Smart Home nur lesend | HomeKit |
| A16 Meine Projekte | 1 Ideen, Ziele, Phasen · 2 Aufgaben (Kanban), Roadmaps · 3 Entscheidungen, Risiken, Abnahmen · 4 Kosten, Dokumente, Archiv | – |
| A15 Meine Technik | 1 Geräte, Software, Abos, Lizenzen · 2 Datenträger, Sicherungen, Updates · 3 Netzwerk, Probleme, KI-Werkzeuge, Planung | – |
| A14 Meine Fotos | 1 Archive, Importe · 2 Auswahl, Schlagwörter · 3 Ablauf mit Excire und Luminar, Apple Fotos · 4 Ausrüstung, Planung, Erinnerungen | Was Excire und Luminar wirklich austauschen; eigenes Sicherungskonzept für Fotos |

Die Reihenfolge der letzten sechs Apps ist ein Vorschlag: Meine Nachrichten zuerst, weil Mein Leben die Nachrichten schon vorsieht; Meine Fotos zuletzt, weil der Ablauf mit fremden Programmen am unsichersten ist.

## 5. Gemeinsame Dienste und Pakete

Die 20 Dienste sind Aufgaben, keine 20 Pakete. Ein neues Paket entsteht erst, wenn zwei Apps es brauchen und der Auftraggeber zustimmt (PACKAGES.md, R7).

| Dienst | Paket | Nächster Schritt |
|---|---|---|
| D01 Design | LifeDesign | GD1 |
| D02 Kalender | LifeConnect (Apple Kalender lesen) | ML3 |
| D03 Aufgaben | LifeConnect (Austauschablage) | ML2 |
| D04 Zeit | LifeTime | Timer mit ML6 |
| D05 Benachrichtigungen | LifeNotify | GD1, ML5 |
| D06 Dokumente | noch keins | mit A05 oder A03 |
| D07 Medien | noch keins | Fotos in MG5, gemeinsam mit A05 |
| D08 Kontakte | noch keins | mit A03 |
| D09 Geografie | LifeConnect (Orte, Route) | mit A04 und A08 |
| D10 Wetterdaten | LifeConnect, Mein Wetter | W9 bis W12 |
| D11 Suche | noch keins | mit A11 |
| D12 KI | LifeAI | gemeinsames Limit für alle Apps vor der zweiten App mit KI |
| D13 Kommunikation | LifeConnect | Übergabe mit Empfangsbestätigung vor A05 |
| D14 Statistik | in den Apps | später prüfen |
| D15 Einstellungen | LifeSettings | GD1 |
| D16 Sicherheit | LifeSettings, LifeBackup | GD1 (Sperre) |
| D17 Datensicherung | LifeBackup | „Alle Apps sichern“ mit ML9 |
| D18 Automatisierung | keins, nur Vorschläge mit Bestätigung | – |
| D19 Einheiten | noch keins | mit A05 |
| D20 Datenverwaltung | in den Apps (Archiv, Papierkorb, Löschen) | ML2 |

Heute melden die Apps nur etwas an andere (Austauschablage). Sobald eine App bei einer anderen etwas buchen soll, z. B. Ernte in den Vorrat, braucht es eine Übergabe mit fester Kennung und Empfangsbestätigung, damit nichts doppelt zählt.

## 6. Feste Regeln aus allen Konzepten

- Jeder Eintrag gehört genau einer App, andere verweisen darauf.
- Nichts wird von allein gebucht, bezahlt, bestellt, gekündigt, gelöscht oder gesendet. Die App schlägt vor, der Nutzer bestätigt.
- Unbekannte Werte werden als unbekannt gezeigt, nie als null.
- Quelle und Stand stehen dabei. Plan und Ergebnis bleiben getrennt.
- KI nur auf Anfrage, mit Vorschau vor dem Senden (D028).
- Keine Diagnosen, keine Dosierungen, keine Rechts-, Steuer- oder Anlageberatung.
- Grundfunktionen gehen ohne Internet.
