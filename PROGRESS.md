# Entwicklungsstand

Stand: 14.12.2026

## Abgeschlossen
- Bestandsaufnahme: Repository war bis auf eine README.md leer (abgenommen am 13.12.2026).

- Grundstruktur des Monorepos und Projektdokumentation angelegt, in `main` übernommen (13.12.2026).
- Branch `develop` angelegt (13.12.2026).
- Projektphasen P1 bis P16 benannt und freigegeben (13.12.2026).

## Entwicklungsumgebung
- MacBook mit macOS 27.2.1, Xcode 27.3 (27C47, seit 15.12.2026; vorher 27.2), Swift 6.4.2, Git 2.54.0; Simulatoren iOS 26.5 und 27.2; Projektordner auf der externen SSD (geprüft 13.12.2026, P8).

- P1 Anforderungsanalyse abgenommen (13.12.2026), siehe REQUIREMENTS.md.

## In Arbeit
- 17.12.2026 (Mein Garten, MG12 Pflanzengesundheit und Gartentagebuch), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Vorher alle Tests von Mein Garten: iPhone 240 von 240, iPad 238 von 240 (zwei neue Tests nachgebessert, danach grün). Zur Abnahme. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 17.12.2026 (Mein Garten, MG11 Stauden), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün. Rot: Mein Garten auf dem iPad, weil der Test-Simulator auf „Apps als Fenster“ stand; zurückgestellt, alle Tests von Mein Garten wiederholt (iPhone 203 von 203, iPad nach zwei Nachbesserungen grün, Einzelheiten im Abnahmeprotokoll). Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 17.12.2026 (Mein Garten, MG10 Gartenplan und Pflanzplan), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün. Rot: ein Test von Mein Leben auf dem iPhone (Karten umsortieren), ohne Änderung an dieser App; der ganze Schritt danach einzeln wiederholt: grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, Zoomen mit zwei Fingern.
- 16.12.2026 (Mein Garten, MG9 Pflege, Wasser und Boden), `./Scripts/pruefen.sh`: alle 23 Schritte grün, fünf davon nach einer Unterbrechung einzeln ausgeführt, drei erst in der Wiederholung (Einzelheiten im Abnahmeprotokoll). Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 16.12.2026 (Mein Garten, MG8 Gemüse anbauen), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün; der letzte (Mein Wetter, iPad) wurde von außen unterbrochen und danach einzeln wiederholt: grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, Dateiauswahl des Systems, echte PDF-Dateien.
- 16.12.2026 (Mein Garten, MG7 Ernte und Gartenbestand), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 16.12.2026 (Mein Garten, MG6 Bestimmung per Foto), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün. Rot: Logik-Tests von Mein Wetter auf dem Mac; die App wurde dort beendet, bevor ein Test anfing, Ursache unbekannt. Derselbe Schritt danach zweimal einzeln wiederholt: beide Male grün. Abgenommen. Nicht geprüft: echte Bestimmung mit Schlüssel, Aufnahme mit der Kamera, echte Geräte, Oberfläche auf dem Mac.
- 16.12.2026 (Mein Garten, MG5 Pflanzen), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 15.12.2026 (Mein Wetter, W13 Polarlicht), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 15.12.2026 (Mein Leben, ML3), `./Scripts/pruefen.sh` mit Xcode 27.3: 23 von 23 Schritten grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, echter Apple Kalender.
- 15.12.2026 (Mein Leben, ML2), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün; ein iPad-Test angepasst, danach alle Tests von Mein Leben auf iPad und iPhone grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- 15.12.2026 (Mein Leben, ML1), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Abgenommen. Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.

- 15.12.2026 (GD1, gemeinsame Grundlagen), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Abgenommen. Echtes Face ID und Zustellung in der Nacht nicht geprüft.

- 15.12.2026: Modulkonzepte aller 16 Apps und 20 Dienste in die Planung übernommen und mit den fertigen Apps verglichen (D109), abgenommen. Nur Dokumente geändert, kein Build und kein Test ausgeführt.

- P2 App-Katalog: APP_KATALOG.md erstellt und abgenommen (13.12.2026). A11–A16 auf Wunsch des Auftraggebers verschoben.

- P3 App-Struktur und Navigation: NAVIGATION.md und klickbarer Prototyp (Dokumentation/Konzepte/Prototyp/) erstellt und abgenommen (13.12.2026).

- P4 Designsystem: DESIGN.md und klickbare Gegenüberstellung der Varianten (Dokumentation/Designsystem/Prototyp/) erstellt und abgenommen (13.12.2026).

- P5 Datenmodell und Datenschutz: DATA_MODEL.md erstellt, PRIVACY.md und SECURITY.md ergänzt, abgenommen (13.12.2026).

- P6 Gemeinsame Pakete: PACKAGES.md erstellt (Aufgaben und Schnittstellen der 7 Pakete), abgenommen (13.12.2026).

- P7 Technische Architektur: ARCHITECTURE.md und TESTPLAN.md erstellt, abgenommen (13.12.2026).

- P8 Entwicklungsumgebung: Grundgerüst angelegt und geprüft – 6 Pakete, Apps Mein Leben und Mein Wetter (zeigen nur ihren Namen), Arbeitsbereich, Prüfskript, GitHub-Prüfung (noch nicht eingeschaltet). Abgenommen (13.12.2026).

- P9 Prototyp: Mein Wetter zeigt echtes Wetter von Bright Sky für Berlin (aktuell, stündlich heute und morgen, 7 Tage, „Stand: …“, letzter Stand ohne Internet). Beide Apps mit ihren Bereichen (Tab-Leiste/Seitenleiste); Mein Leben öffnet Mein Wetter über `meinwetter://`. Abgenommen (13.12.2026). Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/P09_*.png`.

- P10 Funktionsentwicklung (abgenommen am 13.12.2026): Mein Wetter mit eigenen Orten, Wohnort, Wischen, aktuellem Standort, amtlichen Warnungen und Einstellungen; Mein Leben mit vier Kacheln (Termine aus dem Apple Kalender) und Einstellungen. Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/P10_*.png`.

- P11 Gemeinsame Pakete (abgenommen am 13.12.2026): LifeDesign, LifeTime, LifeConnect-Kern, LifeNotify, LifeBackup und LifeSettings gebaut und in beide Apps eingebunden. Mein Wetter meldet neue Warnungen als Mitteilung (beim Öffnen und im Hintergrund), erinnert an die Sicherung, sichert seine Orte verschlüsselt und schreibt die Wetter-Kurzinfo für Mein Leben. Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/P11_*.png`.
- P12 Plattformintegration (abgenommen am 14.12.2026): iPad und Mac zeigen „Heute“ in zwei Spalten, Mein Wetter mit 7-Tage-Vorhersage neben dem aktuellen Wetter, Warnungen mit Liste links und Text rechts, Seitenleiste auf dem iPad. Menüleiste und Tastenkürzel (⌘1–⌘4, ⌘, , ⌘R). Eigene Home-Bildschirm-Symbole für beide Apps. Prüfskript prüft zusätzlich auf dem iPad-Simulator. Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/P12_*.png`.
- P13 Qualitätssicherung (abgenommen am 14.12.2026): Barrierefreiheits-Prüfung in den Tests, lesbare Schrift in Erkennungsfarben, Datenschutz-Manifest, Startzeit und Testabdeckung gemessen. Prüfbericht: `Dokumentation/Qualitaet/P13_Pruefbericht.md`.
- P14 Veröffentlichung (abgenommen am 14.12.2026): Version 1.0 (1), Release-Bau für iPhone und Mac ohne Fehler und Warnungen, Versionshinweise, Anleitung zum Aufspielen. TestFlight später (kein bezahltes Konto).

## Noch nicht begonnen
- Projektphasen P12 bis P16 (siehe ROADMAP.md).

## Build- und Teststatus
- 13.12.2026, `./Scripts/pruefen.sh` auf dem MacBook: 16 von 16 Schritten grün. 6 Paket-Tests (Mac) und 6 Paket-Builds (iPhone-Simulator); je App Logik-Test auf dem Mac sowie Logik- und Oberflächen-Test auf dem iPhone-Simulator (iPhone 18 Pro Max, iOS 27.2).
- 13.12.2026 (P9), `./Scripts/pruefen.sh`: 16 von 16 Schritten grün. LifeConnect 9 Tests, übrige Pakete je 1; Mein Wetter 14 Logik-Tests (Mac und Simulator) und 2 Oberflächen-Tests; Mein Leben 5 Logik-Tests und 2 Oberflächen-Tests.
- 13.12.2026 (P10), `./Scripts/pruefen.sh`: 16 von 16 Schritten grün. LifeConnect 14 Tests; Mein Wetter 25 Logik-Tests (Mac und Simulator) und 2 Oberflächen-Tests; Mein Leben 5 Logik-Tests und 3 Oberflächen-Tests. Echte Ortssuche, echtes Wetter und echte DWD-Warnungen (Frost, Glätte) für Berlin in der laufenden App im Simulator geprüft.
- Oberflächen-Tests auf dem Mac noch nicht gelaufen: macOS wartet auf eine Erlaubnis des Auftraggebers.
- 13.12.2026 (P11), `./Scripts/pruefen.sh`: 16 von 16 Schritten grün. Pakete: LifeConnect 19, LifeTime 6, LifeDesign 3, LifeNotify 5, LifeBackup 8, LifeSettings 3 Tests. Mein Wetter 32 Logik-Tests und 2 Oberflächen-Tests, Mein Leben 5 Logik-Tests und 3 Oberflächen-Tests.
- 14.12.2026 (P12), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (neu: beide Apps auf dem iPad-Simulator). Pakete 44 Tests. Mein Wetter 32 Logik-Tests und 3 Oberflächen-Tests, Mein Leben 5 Logik-Tests und 4 Oberflächen-Tests (der Tastenkürzel-Test läuft nur auf iPad und Mac).
- 14.12.2026 (P13), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün. Pakete 52 Tests. Mein Wetter 32 Logik- und 5 Oberflächen-Tests, Mein Leben 5 Logik- und 6 Oberflächen-Tests (neu: Barrierefreiheit aller Bereiche, Startzeit).
- 15.12.2026 (Mein Garten, MG4), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Nicht geprüft: echte Geräte, Oberfläche von Mein Garten auf dem Mac.
- 15.12.2026 (Mein Garten, MG3), `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Austausch der drei Apps mit echtem Wetter im iPhone-Simulator angesehen. Nicht geprüft: echte Geräte, Oberfläche von Mein Garten auf dem Mac.
- 15.12.2026 (Mein Garten, MG2, und Uhr in Mein Leben), `./Scripts/pruefen.sh`: 22 von 23 Schritten grün. Mein Leben auf dem iPad mini danach einzeln wiederholt und grün (Test scrollt jetzt bis „Über die App“). Echte Erinnerung im iPhone-Simulator angekommen. Nicht geprüft: echte Geräte, Oberfläche von Mein Garten auf dem Mac.
- 15.12.2026 (Mein Garten, MG1), `./Scripts/pruefen.sh`: 21 von 23 Schritten grün. Danach einzeln wiederholt und grün: Mein Garten auf iPad (Fehler mit dem Ziffernblock in der App behoben), iPhone und Mac, Mein Wetter Logik-Tests auf dem Mac (Testprogramm war von außen beendet worden). Neu: Mein Garten mit 4 Oberflächen-Tests und Logik-Tests, LifeDesign 1 neuer Test.
- 15.12.2026 (Datenaustausch, D100): Im iPhone-Simulator zeigt Mein Leben das echte Wetter aus Mein Wetter (`Dokumentation/Konzepte/Prototyp/Austausch_MeinLeben_Wetter.png`). Signierte Builds beider Apps für iPhone/iPad (Gerät) und Mac erfolgreich, beide Mac-Apps starten. `./Scripts/pruefen.sh`: 20 von 20 Schritten grün. Austausch auf echten Geräten und auf dem Mac nicht mit Daten geprüft.
- 15.12.2026 (Mein Wetter, Signierung D099): signierter Build für iPhone/iPad (Gerät) und Mac erfolgreich, iCloud- und App-Gruppen-Berechtigung enthalten; signierte Mac-App startet. `./Scripts/pruefen.sh`: 20 von 20 Schritten grün. Nicht auf einem echten iPhone oder iPad installiert, Abgleich zwischen Geräten nicht geprüft.
- 15.12.2026 (Mein Wetter 2.0, W8, Änderung D098), `./Scripts/pruefen.sh`: 20 von 20 Schritten grün. LifeAI 14 Tests (3 neu: Geräte gemeinsam, ohne iCloud, nur Beträge). Im iPhone-Simulator mit Apples echter Ablage: zwei simulierte Geräte-Einträge ergeben eine Summe. Abgleich zwischen echten Geräten nicht geprüft.
- 15.12.2026 (Mein Wetter 2.0, W8), `./Scripts/pruefen.sh`: 20 von 20 Schritten grün (erster Lauf, zwei Schritte mehr durch das neue Paket LifeAI). LifeAI 11 Tests, Mein Wetter 3 neue Logik-Tests und 1 neuer Oberflächen-Test (iPhone und iPad). Schlüsselbund und Anfrage an Anthropic mit ungültigem Testschlüssel von Hand im iPhone-Simulator geprüft; keine echte KI-Antwort.
- 15.12.2026 (Mein Wetter 2.0, W7), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (erster Lauf), mit eingebettetem Widget. LifeConnect 1 neuer Test (48 gesamt), Mein Wetter 3 neue Logik-Tests. Widget und Kurzbefehle zusätzlich von Hand im iPhone-Simulator mit echten Daten geprüft.
- 15.12.2026 (Mein Wetter 2.0, W6), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (erster Lauf). LifeConnect 5 neue Tests (47 gesamt), Mein Wetter 5 neue Logik-Tests und 1 neuer Oberflächen-Test (Reise- und Routenwetter, iPhone und iPad).
- 14.12.2026 (Mein Wetter 2.0, W5), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (zweiter Lauf; im ersten Lauf zwei iPad-Oberflächentests an die längere Kachelliste und die neuen Schalter angepasst). LifeConnect 6 neue Tests (42 gesamt), Mein Wetter 5 neue Logik-Tests und 1 neuer Oberflächen-Test (Radar-Karte, iPhone und iPad), Kachel-Test um den Modellvergleich erweitert.
- 14.12.2026 (Mein Wetter 2.0, W4), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (zweiter Lauf). Mein Wetter 7 neue Logik-Tests (Tageswerte, Abschnitte von 31 Tagen, Füllen und Ergänzen des Archivs, Kenntage und Trockenphase, Vorjahresvergleich, CSV/JSON-Export, Sicherung mit Einstellungen und Archiv samt alter Sicherung) und 1 neuer Oberflächen-Test (Archiv-Kachel, Monat, Jahr, Export; iPhone und iPad); LifeConnect 1 neuer Test. Lauf 1: zwei ältere Oberflächentests fanden „Sicherung erstellen“ nicht mehr, weil der neue Export-Abschnitt davor steht; Tests scrollen jetzt.
- 14.12.2026 (Mein Wetter 2.0, W3), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (dritter Lauf). Mein Wetter 10 neue Logik-Tests (Verdunstung gegen FAO-56-Beispiele 8 und 18, Gießempfehlung, Frost/Bodenfrost, Sportfenster, Grenzwerte, Schwellen, Mitteilung einer Schwelle) und 1 neuer Oberflächen-Test (Garten, Sport, Schwelle bis „Warnungen“, iPhone und iPad). Lauf 1: Mac-Testlauf brach vorzeitig ab („test runner exited“) und drei iPhone-Oberflächentests schlugen fehl; einzeln grün, im zweiten Lauf nicht wiederholt (Ausreißer). Lauf 2: „Warnungen und alle Daten löschen“ fand den Mitteilungsschalter nicht, weil der neue Einstellungs-Abschnitt davor steht; Test scrollt jetzt.
- 14.12.2026 (Mein Wetter 2.0, W2), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün. LifeConnect 8 neue Tests (Pollenflug lesen, Region aus Warngebiet, Stufen, keine persönlichen Daten in der Anfrage, Luftqualität lesen, nur gerundete Koordinate, Fehler ohne Verbindung). Mein Wetter 9 neue Logik-Tests (Sonne gegen Tabellenwerte, Polarnacht, Mondphasen, Zwischenspeicher, abgeschaltete Quelle, Regionswahl, Sicherung der Pollenregion, Anzeige) und Oberflächen-Test um Pollen- und Luftkachel erweitert (iPhone und iPad).
- 14.12.2026 (Mein Wetter 2.0, W1), `./Scripts/pruefen.sh`: 18 von 18 Schritten grün. LifeConnect 3 neue Tests (weitere Werte, alte Zwischenspeicher lesbar). Mein Wetter 16 neue Logik-Tests (gefühlte Temperatur gegen Tabellenwerte, Wind, Luftdruck, nächste Stunde, Kacheln, Rolle, Sicherung) und 1 neuer Oberflächen-Test „Kacheln anpassen“ (iPhone und iPad). Zwischenlauf: Tastenkürzel-Test auf dem iPad einmal fehlgeschlagen (Tastendruck verloren), einzeln und im ganzen Satz danach grün; der Test wiederholt jetzt einen verlorenen Tastendruck einmal.
