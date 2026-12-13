# Entscheidungen

| Nr. | Datum | Entscheidung | Begründung |
|---|---|---|---|
| D001 | 13.12.2026 | Monorepo mit `Apps/`, `Packages/`, `Dokumentation/`, `Tests/`, `Scripts/` | Vorgabe des Auftraggebers: gemeinsame Codebasis und gemeinsames Designsystem |
| D002 | 13.12.2026 | 16 Apps (A01–A16), A10 = Mein Wetter, A12 = Meine Nachrichten | Klärung durch den Auftraggeber |
| D003 | 13.12.2026 | App-Verzeichnisse nach Schema `Axx-Name` ohne Umlaute und Leerzeichen | Vermeidet Probleme mit Xcode, Git und Skripten |
| D004 | 13.12.2026 | P1–P16 sind Projektphasen und werden neu erstellt | Klärung durch den Auftraggeber |
| D005 | 13.12.2026 | Leere Verzeichnisse erhalten eine README.md | Git speichert keine leeren Ordner |
| D006 | 13.12.2026 | Projektphasen P1–P16 benannt (siehe ROADMAP.md) | Vorschlag auf Basis der 9 Entwicklungsphasen, vom Auftraggeber freigegeben |
| D007 | 13.12.2026 | Entwicklung mit Xcode 27.2 | Installierte Version auf dem MacBook des Auftraggebers |
| D008 | 13.12.2026 | Erste Referenzimplementierung: Mein Leben (A01) und Mein Wetter (A10), danach Mein Garten (A02) | Entscheidung des Auftraggebers in P1 |
| D009 | 13.12.2026 | Mein Leben öffnet die anderen Apps nur; Einträge erfolgen in der jeweiligen App | Vorgabe des Auftraggebers in P1 |
| D010 | 13.12.2026 | Jede Person hat nur eigene Daten; kein Teilen in der Familie; eigene Daten auf allen eigenen Geräten gleich (Weg offen, P5) | Vorgabe des Auftraggebers in P1 |
| D011 | 13.12.2026 | LifeConnect gilt für alle 16 Apps (Vorgabe in Dokumentation/Konzepte/LifeConnect-Vorgabe.md) | Vorgabe des Auftraggebers in P1 |
| D012 | 13.12.2026 | Tägliche Aufgaben in Mein Leben meldet jede App selbst; Termine vorerst aus dem Apple Kalender (nur Anzeige), später auch aus den Apps | Entscheidung des Auftraggebers in P2 |
| D013 | 13.12.2026 | „Nachrichten“ in Mein Leben = Medien-Nachrichten und Mitteilungen der eigenen Apps | Entscheidung des Auftraggebers in P2 |
| D014 | 13.12.2026 | Reihenfolge: Mein Leben, Mein Wetter, Mein Garten, Küche, Einkauf, Finanzen, Sport, Gesundheit, Reisen, Freizeit, danach A11–A16 | Vorschlag nach Datenflüssen, vom Auftraggeber bestätigt |
| D015 | 13.12.2026 | Aufgaben von A11–A16 werden später festgelegt | Entscheidung des Auftraggebers in P2 |
| D016 | 13.12.2026 | Bedienmuster aller Apps: iPhone Tab-Leiste unten (max. 5 Bereiche), iPad und Mac Seitenleiste links | Apple-Standard, vom Auftraggeber in P3 gewählt |
| D017 | 13.12.2026 | Mein Leben: Bereiche Heute, Apps, Einstellungen; Apps öffnen über Bereich „Apps“ und App-Symbole auf „Heute“ | Entscheidung des Auftraggebers in P3 |
| D018 | 13.12.2026 | „Heute“: Kacheln Wetter, Termine, tägliche Aufgaben, Nachrichten; Tippen öffnet die zuständige App; Aufgaben werden in der App abgehakt, nicht in Mein Leben | Entscheidung des Auftraggebers in P3 |
| D019 | 13.12.2026 | Mein Wetter: Bereiche Wetter, Orte, Warnungen, Einstellungen; zuerst aktueller Standort; Vorhersage stündlich für heute und morgen plus 7 Tage | Entscheidung des Auftraggebers in P3 |
| D020 | 13.12.2026 | Grundstil Apple-Standard: Systemfarben, native Flächen und Bedienelemente; Hell/Dunkel folgt automatisch dem Gerät; Schrift SF Pro mit Dynamic Type; Inhalte in abgerundeten Karten | Entscheidung des Auftraggebers in P4 |
| D021 | 13.12.2026 | Jede App hat eine Erkennungsfarbe (Apple-Systemfarbe) und ein SF Symbol auf Farbfläche als App-Symbol; Zuordnung für A01–A10 in DESIGN.md | Entscheidung des Auftraggebers in P4 |
| D022 | 13.12.2026 | Kacheln und Einträge auf „Heute“ tragen die Farbe der zuständigen App | Entscheidung des Auftraggebers in P4 |
| D023 | 13.12.2026 | Auf „Heute“ stehen die Symbole aller verfügbaren Apps (O9) | Entscheidung des Auftraggebers in P4 |
| D024 | 13.12.2026 | Abgleich der eigenen Daten zwischen iPhone, iPad und Mac über die private iCloud der Person (SwiftData mit CloudKit); anfangs ausgeschaltet, je App in den Einstellungen einschaltbar | Entscheidung des Auftraggebers in P5 (ausdrückliche iCloud-Freigabe nach CLAUDE.md) |
| D025 | 13.12.2026 | Mein Wetter nutzt den Standort nur „Beim Verwenden der App“; der Standort wird nicht gespeichert, an den Wetterdienst geht ein auf etwa 1 km gerundeter Ort | Entscheidung des Auftraggebers in P5 |
| D026 | 13.12.2026 | Die zuletzt geladene Vorhersage wird zwischengespeichert und ohne Internet mit „Stand: …“ gezeigt | Entscheidung des Auftraggebers in P5 |
| D027 | 13.12.2026 | Sicherung von Hand je App und „Alle Apps sichern“ in Mein Leben, mit Passwort verschlüsselt, Erinnerung nach 30 Tagen | Entscheidung des Auftraggebers in P5 |
| D028 | 13.12.2026 | Daten gehen nie automatisch an KI-Dienste; vor jedem Senden zeigt die App den Inhalt und wartet auf Bestätigung; Schlüssel im Apple-Schlüsselbund | Entscheidung des Auftraggebers in P5 |
| D029 | 13.12.2026 | Übernahme aus Obsidian bleibt verschoben, bis Mein Wissen festgelegt ist | Entscheidung des Auftraggebers in P5 |
| D030 | 13.12.2026 | Wettervorhersage und DWD-Warnungen über Bright Sky (offene Daten des Deutschen Wetterdienstes), austauschbar angebunden in LifeConnect (O7) | Entscheidung des Auftraggebers in P6 |
| D031 | 13.12.2026 | Ortssuche über Apples eingebaute Ortssuche | Entscheidung des Auftraggebers in P6 |
| D032 | 13.12.2026 | Pakete werden für den Weg mit bezahltem Apple-Entwicklerkonto geplant; ohne Konto zeigen die betroffenen Kacheln einen Hinweis | Entscheidung des Auftraggebers in P6 (Konto-Entscheidung bleibt in P8, O16) |
| D033 | 13.12.2026 | Mein Wetter schickt bei einer neuen DWD-Warnung eine Mitteilung, sobald die App sie findet (ohne Zeitgarantie); nur Mitteilungen auf dem Gerät, keine Push-Mitteilungen | Entscheidung des Auftraggebers in P6 |
| D034 | 13.12.2026 | Gemeinsamer Grundblock der Einstellungen in allen Apps (iCloud, Sicherung, Mitteilungen, Freigaben, Daten löschen, Über die App); Temperatur immer °C (O11) | Entscheidung des Auftraggebers in P6 |
| D035 | 13.12.2026 | LifeAI in der ersten Version nur beschrieben, kein Code; Anbieter Anthropic und OpenAI wählbar | Entscheidung des Auftraggebers in P6 |
| D036 | 13.12.2026 | LifeTime = gemeinsame Zeitfunktionen, später Wiederholungen und Timer; LifeConnect legt zuerst nur den Apple Kalender (lesen) genau fest, übrige Anbindungen mit der App, die sie braucht | Entscheidung des Auftraggebers in P6 |
| D037 | 13.12.2026 | Älteste unterstützte Version: iOS, iPadOS und macOS 26 | Entscheidung des Auftraggebers in P7 (3a) |
| D038 | 13.12.2026 | Mac-Version als echte Mac-App aus demselben SwiftUI-Code, kein Mac Catalyst | Entscheidung des Auftraggebers in P7 (1a) |
| D039 | 13.12.2026 | Ein Xcode-Arbeitsbereich für alle Apps und Pakete, jede App ein eigenes Projekt im lesbaren Format „.xcproj“ | Entscheidung des Auftraggebers in P7 (2a, 8a) |
| D040 | 13.12.2026 | MVVM mit Diensten hinter Schnittstellen, zwei SwiftData-Speicher je App (eigene Daten / Zwischenspeicher), Swift 6 mit strenger Prüfung, keine Fremdbibliotheken | Vorschlag in P7 (ARCHITECTURE.md), abgenommen am 13.12.2026 |
| D041 | 13.12.2026 | Sprungziele über eigene App-Adressen (URL-Schema, z. B. meinwetter://warnungen); löst O12 | Entscheidung des Auftraggebers in P7 (4a) |
| D042 | 13.12.2026 | Warnungen für gespeicherte Orte über die einmal ermittelte Warngebiets-Nummer; aktueller Standort weiter mit gerundeten Koordinaten | Entscheidung des Auftraggebers in P7 (5a) |
| D043 | 13.12.2026 | Kein automatischer Ersatzdienst für Bright Sky; Anbindung austauschbar, bei Ausfall letzter Stand | Entscheidung des Auftraggebers in P7 (6a) |
| D044 | 13.12.2026 | Tests: alle Logik und Pakete automatisch (Swift Testing), wenige Oberflächen-Tests für Hauptwege (XCTest), jede Funktion mit Test | Entscheidung des Auftraggebers in P7 (7a) |
| D045 | 13.12.2026 | Austauschablage als eine JSON-Datei je App im Ordner der App-Gruppe, keine gemeinsame Datenbank | Vorschlag in P7, abgenommen am 13.12.2026 |
| D046 | 13.12.2026 | Bezahltes Apple-Entwicklerkonto jetzt nicht kaufen; für P8 und P9 reicht das kostenlose Konto. Claude meldet sich rechtzeitig, bevor es gebraucht wird (spätestens Austauschablage), und meldet sich nie selbst an oder kauft (O16) | Entscheidung des Auftraggebers in P8 (1a) |
| D047 | 13.12.2026 | Präfix der App-Kennungen `io.github.haraldcloude`, z. B. `io.github.haraldcloude.meinwetter` (O22) | Entscheidung des Auftraggebers in P8 (2a) |
| D048 | 13.12.2026 | Leeres Grundgerüst (Apps zeigen nur ihren Namen) schon in P8 anlegen, bauen und testen | Entscheidung des Auftraggebers in P8 (3a) |
| D049 | 13.12.2026 | Prüfungen: Prüfskript auf dem Mac und GitHub-Prüfung nur bei Pull Requests mit Code-Änderungen; Einschalten auf GitHub vorher mit dem Auftraggeber abstimmen | Entscheidung des Auftraggebers in P8 (4a) |
| D050 | 13.12.2026 | Projektordner auf dem Mac: `/Volumes/SSD Eins Brain/Developer/MeinDigitalesLeben` (externe SSD) | Entscheidung des Auftraggebers in P8 (5b) |
| D051 | 13.12.2026 | Arbeit auf dem Mac durch Claude; nichts installieren, kein sudo ohne Zustimmung | Entscheidung des Auftraggebers in P8 (6a) |
| D052 | 13.12.2026 | App-Projekte werden mit dem Xcode-Werkzeug `xcodeproj` per Skript angelegt (`Scripts/app-anlegen.sh`); Projektdatei im lesbaren Format: `<App>.xcodeproj/project.xcproj` | Vorschlag in P8: gleiche Einstellungen für jede App, nachvollziehbar und wiederholbar |
| D053 | 13.12.2026 | Oberflächen-Tests laufen im Prüfskript auf dem iPhone-Simulator; auf dem Mac nur mit `--mac-oberflaeche`, weil macOS dafür einmal eine Erlaubnis des Menschen am Mac braucht | Vorschlag in P8 |
| D054 | 13.12.2026 | Umfang P9: Mein Wetter zeigt echtes Wetter von Bright Sky für einen festen Ort (Berlin) mit Zwischenspeicher; beide Apps mit ihren Bereichen; Wetterabruf gleich in LifeConnect hinter „Wetteranbieter“ | Entscheidung des Auftraggebers in P9 (1b, 2a, 3a, 4a) |
| D055 | 13.12.2026 | Tageswerte aus Stundenwerten: Höchst-/Tiefstwert über alle Stunden, Regenwahrscheinlichkeit = höchster Wert, Tagessymbol = häufigstes Symbol von 6 bis 21 Uhr, bei Gleichstand das schwerere | Vorschlag in P9; Bright Sky liefert keine Tageswerte (geprüft 13.12.2026) |
| D056 | 13.12.2026 | Wettersymbole in festen Farben (Wolken grau, Sonne gelb, Niederschlag blau) statt der mehrfarbigen SF-Varianten | Vorschlag in P9: mehrfarbige Wolken sind weiß und auf hellen Karten unsichtbar (DESIGN.md 5.2 angepasst) |
| D057 | 13.12.2026 | Entwicklungssprache der App-Projekte Deutsch | Vorschlag in P9: sonst erscheinen Wochentage auf Englisch |
| D058 | 13.12.2026 | Zwischenspeicher Mein Wetter: je Ort ein Eintrag „Wetterstand“ mit der ganzen Vorhersage (SwiftData, nur auf dem Gerät, Schema-Version 1) | Vorschlag in P9: wird immer als Ganzes geladen, gezeigt und ersetzt |
| D059 | 13.12.2026 | Oberflächen-Tests starten die App mit „-Oberflaechentest“: erfundene Wetterdaten, nichts wird gespeichert, kein Internet | Vorschlag in P9 (TESTPLAN.md 5: nur Testdaten) |
| D060 | 13.12.2026 | P10 in fünf Etappen (Orte, Standort, Warnungen, Termine-Kachel, Einstellungen), Abnahme einmal am Ende, ohne bezahltes Konto weiter | Entscheidung des Auftraggebers in P10 („1a, 2b, 3a“) |
| D061 | 13.12.2026 | Warngebiet eines gespeicherten Ortes wird beim ersten Laden einmal über die gerundeten Koordinaten ermittelt und beim Ort gespeichert; danach geht nur die Nummer hinaus. Liefert Bright Sky „nicht abgedeckt“ (Ausland), merkt sich die App das und fragt nicht erneut | Vorschlag in P10, setzt D042 um (geprüft 13.12.2026: Berlin → 711000101, Madrid → 404) |
| D062 | 13.12.2026 | Orte: Der erste Ort wird Wohnort; wird der Wohnort entfernt, wird der nächste Ort Wohnort; ein Ort mit gleicher gerundeter Lage wird nicht doppelt angelegt; mit dem Ort werden sein Wetter- und Warnstand gelöscht | Vorschlag in P10 |
| D063 | 13.12.2026 | Reihenfolge beim Wischen: Standort (wenn nicht abgelehnt), Wohnort, übrige Orte in der Reihenfolge der Liste „Orte“. Auf dem Mac eine Auswahlleiste statt Wischen | Vorschlag in P10 (NAVIGATION.md 3.2); Wischen gibt es auf dem Mac nicht |
| D064 | 13.12.2026 | Kacheln „Tägliche Aufgaben“ und „Nachrichten“ zeigen einen Hinweis, bis eine App etwas meldet; Wetter-Kachel zeigt einen Hinweis und öffnet Mein Wetter (D032) | Folgt aus D014 und D032 |
| D065 | 13.12.2026 | Termine-Kachel liest die Termine bei jedem Öffnen frisch aus dem Apple Kalender (höchstens 6 sichtbar, ganztägige zuerst), nichts wird gespeichert; „Kalender öffnen“ öffnet die Kalender-App | Vorschlag in P10 (D012, NAVIGATION.md 2.2) |
| D066 | 13.12.2026 | Mein Wetter hat zwei SwiftData-Speicher: „EigeneDaten“ (Orte) und „Zwischenspeicher“ (Wetter- und Warnstand), beide nur auf dem Gerät | Vorschlag in P10 (DATA_MODEL.md 3, ARCHITECTURE.md 5.3) |
| D067 | 13.12.2026 | P11 mit allen sechs Paket-Etappen (LifeDesign, LifeTime, LifeSettings, LifeNotify, LifeBackup, LifeConnect-Kern), Abnahme einmal am Ende; Warnungen beim Öffnen und mit Apples Hintergrundaktualisierung prüfen | Entscheidung des Auftraggebers in P11 („1a, 2b, 3a“) |
| D068 | 13.12.2026 | „Stand“ einheitlich über LifeTime: „gerade eben“, „vor X Min.“ (unter 1 Stunde), sonst Uhrzeit, an anderen Tagen Datum und Uhrzeit; Anzeige aktualisiert sich jede Minute | Vorschlag in P11 (DESIGN.md 5.4); vorher immer „Stand: HH:mm“ |
| D069 | 13.12.2026 | Kachel-Überschriften in Mein Leben (Termine, Tägliche Aufgaben, Nachrichten) in der Farbe von Mein Leben (Indigo), die Wetter-Kachel in der Farbe von Mein Wetter | Vorschlag in P11, folgt DESIGN.md 2.4 (Erkennungsfarbe der Quelle) |
| D070 | 13.12.2026 | Austauschablage: Mein Wetter schreibt Wetter-Kurzinfo (ohne Koordinaten) und aktive Warnungen als Mitteilungen in seine Datei `A10.json`; Mein Leben liest sie beim Öffnen und beim Zurückkehren. Ohne bezahltes Konto gibt es den gemeinsamen Ordner nicht: Mein Wetter schreibt dann nichts, Mein Leben zeigt einen Hinweis | Vorschlag in P11, setzt D045 und D032 um |
| D071 | 13.12.2026 | Warnungs-Mitteilungen: je Warnung genau eine (Kennung wird gemerkt), auch wenn sie mehrere Orte betrifft; Erlaubnis wird beim Hinzufügen des ersten Ortes erfragt; in den Einstellungen ausschaltbar; Antippen öffnet „Warnungen“. Hintergrund: Apple entscheidet, wann die App nachsehen darf (frühestens stündlich angefragt), nur iPhone/iPad | Vorschlag in P11 (D033, Entscheidung 3a) |
| D072 | 13.12.2026 | Sicherungs-Erinnerung: wenn die letzte Sicherung (ohne Sicherung: der erste Start) älter als 30 Tage ist, danach frühestens wieder nach 30 Tagen; Antippen öffnet „Einstellungen“ | Vorschlag in P11 (DATA_MODEL.md 7) |
| D073 | 13.12.2026 | Sicherungsdatei: lesbarer Kopf (App, Datum, Modellversion) und mit AES-GCM verschlüsselter Inhalt (JSON); Schlüssel aus dem Passwort über PBKDF2-SHA256 mit 600.000 Runden und zufälligem Salz; Passwort mindestens 8 Zeichen, wird nie gespeichert; Kopf ist mitgeprüft. Wiederherstellen ersetzt nach Rückfrage alle Daten der App | Vorschlag in P11 (SECURITY.md, nur Apple-Bordmittel CryptoKit/CommonCrypto) |
| D074 | 13.12.2026 | Mein Wetter sichert nur die Orte (nicht Wetter und Warnungen). Mein Leben hat noch keine eigenen Daten; „Alle Apps sichern“ zeigt einen Hinweis, bis die Austauschablage mit dem bezahlten Konto verfügbar ist | Vorschlag in P11 (DATA_MODEL.md 7) |
| D075 | 13.12.2026 | Einstellungen beider Apps aus dem gemeinsamen Grundblock (LifeSettings): iCloud-Abgleich (Hinweis „nicht verfügbar“), Sicherung, Mitteilungen, Freigaben, Alle Daten löschen, Über die App; eigene Punkte der App stehen darüber | Vorschlag in P11 (D034, PACKAGES.md 7.1) |
