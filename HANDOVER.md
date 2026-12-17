# Übergabe an eine neue KI-Sitzung

Stand: 14.12.2026

## Bitte zuerst lesen
CLAUDE.md, REQUIREMENTS.md, APP_KATALOG.md, NAVIGATION.md, DESIGN.md, DATA_MODEL.md, PRIVACY.md, SECURITY.md, PACKAGES.md, ARCHITECTURE.md, TESTPLAN.md, PROGRESS.md, TASKS.md, ROADMAP.md, DECISIONS.md.

## Aktueller Stand
- Grundstruktur und Dokumentation sind angelegt. Seit P8 gibt es ein leeres, geprüftes Grundgerüst (6 Pakete, Apps Mein Leben und Mein Wetter, die nur ihren Namen zeigen). Noch keine App-Funktionen.
- 16 Apps geplant (A01–A16), „Mein Leben“ (A01) und „Mein Wetter“ (A10) sind die erste Referenz, danach „Mein Garten“ (A02).
- 7 gemeinsame Pakete: Aufgaben und Schnittstellen in PACKAGES.md (P6), noch kein Code.

- Branches `main` und `develop` vorhanden. Entwicklung läuft über `develop`.
- Projektphasen P1 bis P16 sind benannt (siehe ROADMAP.md).
- P1 Anforderungsanalyse abgenommen (REQUIREMENTS.md).
- Entwicklungsrechner: MacBook mit macOS 27.2.1, Xcode 27.2, Swift 6.4.2, Git 2.54.0. Projektordner: `/Volumes/SSD Eins Brain/Developer/MeinDigitalesLeben`.

## Offene Punkte
- P2 App-Katalog (APP_KATALOG.md) abgenommen. A11–A16 verschoben, Aufgaben später.
- P3 App-Struktur und Navigation: NAVIGATION.md und klickbarer HTML-Prototyp abgenommen (13.12.2026). O9 in P4 gelöst.
- P4 Designsystem: DESIGN.md und Variantenvergleich `Dokumentation/Designsystem/Prototyp/P04_Designvarianten.html` abgenommen (13.12.2026). 
- P5 Datenmodell und Datenschutz: DATA_MODEL.md, PRIVACY.md und SECURITY.md abgenommen (13.12.2026). iCloud-Abgleich freigegeben, anfangs aus (D024). Wichtig: Kein bezahltes Apple-Entwicklerkonto vorhanden (O16) – nötig für iCloud und App Groups. Nächster Schritt nach Abnahme: P6 Gemeinsame Pakete.
- P6 Gemeinsame Pakete: PACKAGES.md abgenommen (13.12.2026). Wetterdienst Bright Sky (DWD-Daten, D030), Einstellungen-Grundblock (D034), LifeAI erst später (D035). Nächster Schritt nach Abnahme: P7 Technische Architektur.
- P7 Technische Architektur: ARCHITECTURE.md und TESTPLAN.md abgenommen (13.12.2026). Mindestversion 26, echte Mac-App, ein Arbeitsbereich mit .xcproj je App, MVVM, App-Adressen als Sprungziele (O12 gelöst), Bright Sky geprüft (O18 gelöst), Warnungen über Warngebiets-Nummer. Neu offen: O22 (Präfix der App-Kennungen, P8). Nächster Schritt nach Abnahme: P8 Entwicklungsumgebung.
- Offene Punkte aus P1 (Datenabgleich, Datenübernahme, LifeAI-Datenschutz): REQUIREMENTS.md Abschnitt 9.

## Wichtig
Keine App-Programmierung vor Freigabe von P7 und P8. Nichts erfinden, fehlende Informationen erfragen.

## P8 Entwicklungsumgebung (abgenommen am 13.12.2026)
Arbeitszweig: `claude/project-thread-eppfmp` (aus `develop`). P8 wird in einem neuen Claude-Projekt in der Desktop-App fortgesetzt, weil nur dort der Mac des Auftraggebers erreichbar ist.

Entscheidungen des Auftraggebers am 13.12.2026 (Antwort „1a, 2a, 3a, 4a, 5b, 6a“):
- O16: Bezahltes Apple-Entwicklerkonto jetzt **nicht** kaufen; für P8/P9 reicht das kostenlose Konto. Rechtzeitig vorher Bescheid geben (spätestens Austauschablage). Nie für ihn anmelden oder kaufen.
- O22: Präfix der App-Kennungen `io.github.haraldcloude` (z. B. `io.github.haraldcloude.meinwetter`, `io.github.haraldcloude.meinleben`).
- Leeres Grundgerüst schon in P8 anlegen, wirklich bauen und testen (keine App-Funktionen, die Apps zeigen nur ihren Namen).
- Prüfungen: Prüfskript auf dem Mac **und** GitHub-Prüfung nur bei Pull Requests. GitHub Free: 12 USD/Monat Inklusiv-Rechenzeit ≈ 190 macOS-Minuten; vor dem Einschalten mit ihm abstimmen.
- Projektordner auf dem Mac: `/Volumes/SSD Eins Brain/Developer/MeinDigitalesLeben` (externe SSD, Leerzeichen im Pfad).
- Arbeit auf dem Mac per Claude (Remote Control/Ordnerzugriff); nichts installieren, kein sudo ohne Zustimmung.
- App-Adressen `meinleben://` und `meinwetter://`: per Websuche keine fremde App gefunden.

Ergebnis (auf dem MacBook gebaut und getestet, 13.12.2026):
- Mac geprüft: macOS 27.2.1, Xcode 27.2 (27B52), Swift 6.4.2, Git 2.54.0 (Name und E-Mail gesetzt), Simulatoren iOS 26.5 und 27.2, auf der SSD 1,8 TB frei.
- Sechs Pakete mit Platzhalter und je einem Test (LifeAI bewusst nicht, D035).
- App-Projekte `Apps/A01-MeinLeben/MeinLeben.xcodeproj` und `Apps/A10-MeinWetter/MeinWetter.xcodeproj` (Projektdatei im lesbaren Format `project.xcproj`), angelegt mit `Scripts/app-anlegen.sh` über das Xcode-Werkzeug `xcrun xcodeproj` (D052). Gemeinsames Schema in `xcshareddata`.
- Arbeitsbereich enthält beide Apps und alle Pakete.
- `./Scripts/pruefen.sh`: 16 von 16 Schritten grün. Oberflächen-Tests laufen auf dem iPhone-Simulator; auf dem Mac nur mit `--mac-oberflaeche` (D053).
- `.github/workflows/pruefung.yml` liegt bereit, ist aber noch nie auf GitHub gelaufen; Runner-Bezeichnung `xcode-27` ungeprüft. Einschalten nur nach Absprache (D049).

Offen nach P8:
- P8 abgenommen (13.12.2026, Abnahmeprotokoll). Nächster Schritt: P9 Prototyp, erst nach ausdrücklicher Freigabe.
- Oberflächen-Tests auf dem Mac: Beim ersten Versuch (13.12.2026) hing der Test-Runner, und macOS zeigte ein Erlaubnis-Fenster. Der Auftraggeber muss die Erlaubnis selbst geben; danach `./Scripts/pruefen.sh --mac-oberflaeche`.
- Entwickler-Team im Projekt leer (kostenloses Konto noch nicht eingetragen). Für Simulator und Mac-Tests nicht nötig; für die App auf dem eigenen iPhone in P9 in Xcode unter „Signing & Capabilities“ das eigene Konto wählen.
- Home-Bildschirm-Symbole (O14) noch nicht gestaltet.
- App-Adressen (`meinleben://`, `meinwetter://`) sind noch nicht im Projekt eingetragen; das gehört zu den Funktionen ab P9.

## P9 Prototyp (abgenommen am 13.12.2026)
Arbeitszweig: `feature/p9-prototyp` (abgezweigt vom P8-Zweig, weil P8 noch nicht in `develop` ist). Entscheidungen „1b, 2a, 3a, 4a“ (D054).

Ergebnis (auf dem MacBook gebaut und getestet):
- LifeConnect: `Wetteranbieter` + `BrightSkyAnbieter` (Ordner `Sources/LifeConnect/Wetter`), Tests mit echten, bereinigten Beispielantworten.
- Mein Wetter: fester Ort Berlin (`Dienste/Prototyport.swift`), `WetterDienst` (30-Minuten-Regel, letzter Stand mit Hinweis), `Tageswerte` (D055), SwiftData-Zwischenspeicher `Wetterstand`. Bereiche Orte, Warnungen, Einstellungen zeigen „folgt in P10“.
- Mein Leben: Heute (nur App-Symbole, Kacheln folgen in P10), Apps (alle 16, nicht gebaute blass), Einstellungen (Platzhalter).
- App-Adressen über je eine kleine Info.plist neben dem Projekt (`MeinWetter-Info.plist`, `MeinLeben-Info.plist`).
- `./Scripts/pruefen.sh`: 16 von 16 Schritten grün. Echter Abruf in der laufenden App im Simulator geprüft (Bildschirmfoto).

Offen nach P9:
- P9 abgenommen (Abnahmeprotokoll). Nächster Schritt: P10, erst nach ausdrücklicher Freigabe.
- Pull Request `feature/p9-prototyp` → `develop` (enthält P8 und P9) (der Auftraggeber überträgt selbst, Claude hat vom Mac aus keinen GitHub-Schreibzugang).
- Oberflächen-Tests auf dem Mac (Erlaubnis am Mac), Mac- und iPad-Ansicht noch nicht von Hand angesehen (P12).
- Wetter-Kachel auf „Heute“ braucht die Austauschablage und damit das bezahlte Konto (O16).

## P10 Funktionsentwicklung (abgenommen am 13.12.2026)
Arbeitszweig: `feature/p10-funktionen` (abgezweigt von `feature/p9-prototyp`, weil P9 noch nicht in `develop` ist). Entscheidungen „1a, 2b, 3a“ (D060): fünf Etappen, Abnahme einmal am Ende, ohne bezahltes Konto.

Ergebnis (auf dem MacBook gebaut und getestet):
- LifeConnect: `Wetter/Warnungen.swift` (Warnung, Warnstufe, Warnort, Warnlage), `BrightSkyAnbieter.warnlage(fuer:)`; `Orte/Ortssuche.swift` (MapKit), `Orte/Standort.swift` (Core Location, gerundet), `Kalender/Kalender.swift` (EventKit, nur lesen), `Freigaben/Freigabe.swift`. Beispieldaten `brightsky-alerts.json` (echte Antwort Berlin).
- Mein Wetter: `Modelle/Ort.swift`, `Dienste/OrteDienst.swift` (D062), `WetterDienst` jetzt je Ort und mit Warnungen (D061), `App/AppDienste.swift` (echte oder Beispieldienste), Bereiche Orte, Warnungen, Einstellungen. Standort- und Netz-Freigaben in den Build-Einstellungen (`INFOPLIST_KEY_NSLocationWhenInUseUsageDescription`, `ENABLE_RESOURCE_ACCESS_LOCATION`).
- Mein Leben: LifeConnect eingebunden; Heute mit vier Kacheln (D064, D065), Einstellungen. Kalender-Freigabe in den Build-Einstellungen (`INFOPLIST_KEY_NSCalendarsFullAccessUsageDescription`, `ENABLE_RESOURCE_ACCESS_CALENDARS`).
- Oberflächen-Tests nutzen Beispieldienste (erfundene Orte „Musterstadt“, Frostwarnung, Termine), kein Internet, kein Standort.

Offen nach P10:
- P10 abgenommen (Abnahmeprotokoll). Nächster Schritt: P11 (gemeinsame Pakete), erst nach ausdrücklicher Freigabe.
- Pull Request `feature/p10-funktionen` → `develop` (enthält P8, P9, P10); der Auftraggeber überträgt selbst.
- Echte Freigabe-Abfragen (Standort, Kalender) nur von Hand prüfbar; im Simulator-Test nicht abgedeckt.
- Mitteilungen bei neuen Warnungen (D033) gehören zu LifeNotify (P11).

## P11 Gemeinsame Pakete (abgenommen am 13.12.2026)
Arbeitszweig: `feature/p11-pakete` (abgezweigt von `develop` mit P8–P10). Entscheidungen „1a, 2b, 3a“ (D067): alle sechs Etappen, Abnahme einmal am Ende, Warnungen beim Öffnen und im Hintergrund.

Ergebnis (auf dem MacBook gebaut und getestet):
- LifeTime `Zeitangaben.swift`; LifeDesign `LifeTheme.swift`, `Bausteine.swift`.
- LifeConnect `Kern/AppKennung.swift` (App-Kennung, Sprungziel), `Kern/Austauschablage.swift` (Formate, `OrdnerAblage`; `.appGruppe()` liefert ohne bezahltes Konto keinen Ordner, dann passiert nichts).
- LifeNotify `Mitteilungen.swift` (Apple/Test), `Merkliste.swift` (nur einmal, Ein/Aus, Sicherungs-Erinnerung).
- LifeBackup `Sicherungsdatei.swift` (D073), `SicherungsDokument.swift`.
- LifeSettings `Grundblock.swift`, `SicherungsAbschnitt.swift` (D075).
- Mein Wetter: `Dienste/WarnungsMelder.swift` (Hintergrundkennung `io.github.haraldcloude.meinwetter.warnungen` in `MeinWetter-Info.plist`), `Dienste/Austausch.swift`, `Dienste/OrteSicherung.swift`; Einstellungen aus LifeSettings.
- Mein Leben: Wetter-Kachel liest die Ablage; Einstellungen aus LifeSettings; `AppEintrag` = `AppKennung`.

Offen nach P11:
- P11 abgenommen (Abnahmeprotokoll). Nächster Schritt: P12, erst nach ausdrücklicher Freigabe.
- Pull Request `feature/p11-pakete` → `develop` (der Auftraggeber überträgt selbst).
- Erlaubnis-Abfrage für Mitteilungen, Hintergrundaktualisierung und „Sichern unter“ nur von Hand auf einem Gerät prüfbar.
- Austauschablage, iCloud und „Alle Apps sichern“ brauchen das bezahlte Apple-Entwicklerkonto (O16, D046).

## P12 Plattformintegration (abgenommen am 14.12.2026)
Arbeitszweig: `feature/p12-plattformen` (aus `feature/p11-pakete`). Entscheidung des Auftraggebers „1a, 2a, 3a“ (D076).
- Zwei Spalten ab 700 Punkten tatsächlicher Breite (`lifeBreite` in LifeDesign), Seitenleiste auf dem iPad (`lifeSeitenleiste`), D077–D079.
- Tastenkürzel in `App/Befehle.swift` beider Apps; ⌘R zählt `Navigation.aktualisierung` hoch, die Ansichten laden dann neu (D080).
- App-Symbole: `swift Scripts/app-symbole.swift` zeichnet sie neu nach `Apps/<App>/<App>/Assets.xcassets/AppIcon.appiconset` (D081). Für neue Apps dort eine Zeichnung ergänzen.
- Startoption `-Beispielorte` (nur mit `-Oberflaechentest`) legt Musterstadt und Musterdorf an (D082).
- Oberflächen-Tests: auf iPad und Mac wechseln sie die Bereiche per Tastenkürzel, das iPad wird quer gedreht. Prüfskript: iPad-Simulator fest (`PRUEF_IPAD=<Geräte-ID>` zum Festlegen).
- Mac-Oberflächentests (`./Scripts/pruefen.sh --mac-oberflaeche`): brauchen beim ersten Mal die Erlaubnis „Bedienungshilfen“ für Xcode Helper (nur der Auftraggeber bestätigt) Am 14.12.2026 erteilt; die Tests fanden das Fenster auf dem MacBook mit drei Bildschirmen trotzdem nicht zuverlässig (mit und ohne Stage Manager) – offene Aufgabe in TASKS.md.

Offen nach P12:
- P12 abgenommen (Abnahmeprotokoll). Nächster Schritt: P13, erst nach ausdrücklicher Freigabe.

## P13 Qualitätssicherung (abgenommen am 14.12.2026)
Arbeitszweig: `feature/p13-qualitaet` aus `main` (D086: `develop` ruht, Pull Requests nach `main`). Entscheidung „1a, 2a, 3a“.
- Prüfbericht mit allen Messwerten: `Dokumentation/Qualitaet/P13_Pruefbericht.md`.
- Barrierefreiheit: `testBarrierefreiheitAllerBereiche` in beiden Apps (D083). Neue Ansichten müssen dort ohne harte Fehler durchlaufen.
- Schrift in Erkennungsfarbe immer mit `lifeLesbar` (D084), nicht mit `.foregroundStyle(farbe)`.
- Datenschutz-Manifest `PrivacyInfo.xcprivacy` je App; neue Apps brauchen eines (D087).
- Mac-Oberflächentests weiter offen: Fenster steht richtig (D085), die Tests sehen es trotzdem nicht.

Offen nach P13:
- P13 abgenommen (Abnahmeprotokoll). Nächster Schritt: P14 Veröffentlichung, erst nach ausdrücklicher Freigabe.

## P14 Veröffentlichung (abgenommen am 14.12.2026)
Arbeitszweig: `feature/p14-version-1-0`. Entscheidung „1a, 2a, 3a“ (D088): kein bezahltes Konto, kein TestFlight, App Store offen.
- Version 1.0 (1) in beiden Projekten (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`).
- Versionshinweise und Anleitung: `Dokumentation/Veroeffentlichung/`.
- GitHub Release „v1.0“ legt der Auftraggeber auf GitHub an (Tag auf `main` nach Übernahme).

Offen nach P14:
- P14 abgenommen (Abnahmeprotokoll). Nächster Schritt: P15 (weitere Apps, zuerst Mein Garten), erst nach ausdrücklicher Freigabe.

## Mein Wetter 2.0 (ab 14.12.2026)
Konzept abgenommen (D089), Arbeitszweig `feature/mein-wetter-2-konzept`. Etappe W1 umgesetzt (D090), zur Abnahme:
- Neu: `Dienste/Wetterrechnung.swift`, `Modelle/WetterKachel.swift`, `Modelle/OrtRolle.swift`, `Bereiche/Wetter/KachelAnsicht.swift`; LifeConnect `Wetterdetails`.
- Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W1_*.png`.
- W1 abgenommen. Etappe W2 umgesetzt (D091) und abgenommen (14.12.2026):
  - Neu: `Dienste/Astronomie.swift`, `Dienste/UmweltDienst.swift`; LifeConnect `Umwelt/Pollenflug.swift`, `Umwelt/Luftqualitaet.swift`, `Kern/Netz.swift`.
  - Kacheln „Sonne und Mond“, „Pollenflug“, „Luftqualität und UV“; Schalter je Quelle in den Einstellungen.
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W2_*.png`.
- Harald hat seit 14.12.2026 ein bezahltes Apple-Konto: TestFlight und WeatherKit als eigene Entscheidung vorlegen (D088 überholt).
- Etappe W3 umgesetzt (D092) und abgenommen (14.12.2026):
  - Neu: `Dienste/Gartenrechnung.swift`, `Dienste/GartenDienst.swift`, `Dienste/Sportrechnung.swift`, `Modelle/Sport.swift`, `Modelle/Schwelle.swift`, `Bereiche/Einstellungen/SportUndSchwellenAnsicht.swift`.
  - Eigene Schwellen werden im `WarnungsMelder` mitgeprüft; Anzeige im Bereich „Warnungen“.
  - Beispielorte im Oberflächentest: Musterstadt hat die Rolle Garten.
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W3_*.png`.
- Etappe W4 umgesetzt (D093), abgenommen am 14.12.2026:
  - Neu: `Modelle/Archivtag.swift` (eigener Speicher „Archiv“), `Dienste/ArchivDienst.swift`, `Dienste/Archivstatistik.swift`, `Dienste/Export.swift`, `Bereiche/Wetter/ArchivAnsicht.swift`; LifeConnect `Archivanbieter`.
  - Sicherung (`OrteSicherung`) enthält Einstellungen und Archiv; Wiederherstellen braucht dafür `dienste`.
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W4_*.png`.
- Etappe W5 umgesetzt (D094), abgenommen am 14.12.2026:
  - Neu: LifeConnect `Wetter/Modellvergleich.swift`, `Karten/Regenradar.swift` (Radar und Warnkarten-Kacheln); App `Bereiche/Wetter/ModellKachel.swift`, `Bereiche/Wetter/RadarAnsicht.swift` (MapKit-Karte für iOS und macOS).
  - `UmweltDienst` lädt auch Modellvergleich und Radar; Warnkarte nur, wenn `warnkachel` gesetzt ist (nicht bei Beispieldaten).
  - Die Warnkarte wurde mit einer echten Kachel geprüft (curl), in der App nur mit Beispieldaten ohne Warnkarte.
- Etappe W6 umgesetzt (D095), abgenommen am 15.12.2026:
  - Neu: LifeConnect `Wetter/Reisewetter.swift`, `Wetter/OpenMeteoWetterAnbieter.swift` (mit `WeltweiterWetteranbieter`: Bright Sky, bei 404 Open-Meteo), `Orte/Route.swift` (MKDirections); App `Bereiche/Reise/ReiseAnsicht.swift` (mit `ReiseEinstellungen`), `Bereiche/Reise/RoutenAnsicht.swift`, `Dienste/RoutenDienst.swift`.
  - Erreichbar über „Orte“ → Koffer-Symbol; Reise und Route als Umschalter.
  - In der App nur mit Beispieldaten getestet (gerade Linie statt echter Route); Open-Meteo-Formate mit curl geprüft, Apple-Routen nicht automatisch getestet.
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W6_*.png`.
- Etappe W7 umgesetzt (D096), abgenommen am 15.12.2026:
  - Neu: `App/Kurzbefehle.swift` (App Intents, `KurzbefehlZugang` wird in `MeinWetterApp.init` gesetzt), `Dienste/Kurzantworten.swift`; Ziel `MeinWetterWidget` (Ordner `MeinWetterWidget/`, `MeinWetterWidget-Info.plist`, `MeinWetterWidget.entitlements`), eingebettet über die Phase „Embed Foundation Extensions“; `MeinWetter.entitlements` (App-Gruppe, nur `sdk=iphone*`).
  - `Austausch` meldet Gießempfehlung (Garten-Kachel), Trainingsfenster (beim Laden des Wohnorts), Reisewetter (Reise-Ansicht) und lädt danach das Widget neu.
  - Im Simulator geprüft: App-Gruppe vorhanden, `A10.json` mit echten Werten geschrieben, Widget zeigt sie, Kurzbefehle erscheinen in der App „Kurzbefehle“. Auf echten Geräten nicht geprüft (Team fehlt).
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W7_*.png`.
- Etappe W8 umgesetzt (D097, D098), abgenommen am 15.12.2026:
  - Paket `Packages/LifeAI`; App: `Bereiche/Assistent/`, `Dienste/Wetterfrage.swift` (baut den gesendeten Text), `AppDienste.ki` und `kiLimitEuro`.
  - Preise und Modelle stehen fest in `KIDienst.swift` (Stand 15.12.2026); bei Änderungen der Anbieter dort anpassen.
  - Mit echtem Schlüssel und echter KI-Antwort noch nicht ausprobiert; das Antwortformat ist nach der Dokumentation der Anbieter nachgebaut.
  - Gemeinsamer Verbrauch (D098): `KIAbgleich.swift`, `KIVerbrauch.swift`. Berechtigung in `MeinWetter.entitlements` (alle Plattformen, D100), Team 7CP23T6B9N (D099). Signierte Builds: `xcodebuild … -allowProvisioningUpdates`. Ohne Berechtigung zählt ein Gerät nur sich selbst und zeigt einen Hinweis.
  - Oberflächen-Test: `-KIFastHalb` startet mit 4,99 Euro Verbrauch.
  - Bildschirmfotos `Dokumentation/Konzepte/Prototyp/W8_*.png`.
- Datenaustausch (D100): Mein Leben liest über die App-Gruppe `A10.json` und zeigt das Wetter auf „Heute“. Trainingsfenster, Gießempfehlung und Reisewetter liegen in der Ablage, werden von Mein Leben aber noch nicht angezeigt.
- Mein Wetter 2.0 (W1–W8) ist vollständig abgenommen. P15 (Mein Garten) ist seit 15.12.2026 begonnen: Konzept `Dokumentation/Konzepte/MeinGarten_Konzept.md` abgenommen (1a–5a, D101).
- Mein Garten, Etappe MG1 (abgenommen am 15.12.2026): `Apps/A02-MeinGarten`, Zweig `feature/mein-garten-mg1`.
  - Bereiche Beete, Pflanzen, Einstellungen. „Ernte“ kommt in MG4.
  - Logik in `Dienste/GartenDienst.swift`, Eingabe über Entwürfe (`Modelle/Entwurf.swift`), Sicherung in `Dienste/GartenSicherung.swift` (datenVersion 1). Seiten merken sich nur Kennungen (`Ziel`).
  - Team ist eingetragen, die App-Kennung aber nicht bei Apple angemeldet. Vor dem ersten Build mit `-allowProvisioningUpdates` fragen.
- Mein Garten, Etappe MG2 (abgenommen am 15.12.2026): Zweig `feature/mein-garten-mg2`, enthält auch `feature/mein-leben-uhr` (D103).
  - `Erinnerungsplan` berechnet die Mitteilungen (D104), `HauptAnsicht` plant sie bei jeder Änderung und beim Öffnen neu. Wird die App länger als 30 Tage nicht geöffnet, kommen nur noch Mitteilungen an neuen Fälligkeitstagen.
  - Neue Modelle ohne Umstellungsplan ergänzt; ein Test öffnet einen MG1-Speicher.
  - Testargumente: `-Oberflaechentest`, `-Beispielgarten`.
- Mein Garten, Etappe MG4 (abgenommen am 15.12.2026): Zweig `feature/mein-garten-mg4`.
  - Modelle `Garten`, `Gartenbereich`, `Beetvorlage`; `GartenDienst+Gaerten.swift` mit Übernahme alter Beete (`ergaenzen`), Archiv, Duplizieren; Flächen in `Flaechen.swift`; Oberfläche in `Bereiche/Garten`.
  - Noch offen aus M02.01 und M02.03: Saison, Pflegeziele und Profile (MG9), Fotos (MG5), Beetformen und Pflanzplan (MG10), Mischkultur und Fruchtfolge (MG8), Historie (MG12), Statistik und Export (MG14).
- Mein Garten, Etappe MG3 (abgenommen am 15.12.2026): Zweig `feature/mein-garten-mg3`.
  - `Dienste/Austausch.swift` liest das Gartenwetter aus `A10.json` und schreibt `A02.json`; Anzeige in `Bereiche/Arbeiten/WetterHinweis.swift`. `HauptAnsicht` meldet bei jeder Änderung und beim Öffnen.
  - Mein Wetter: `Austausch.meldeAlleGaerten` läuft beim Öffnen, im Hintergrund und wenn sich eine Rolle ändert.
  - Mein Leben: `Bereiche/Heute/AufgabenKachel.swift`. Testargument `-OhneAustausch`.
  - Neue Apps mit App-Gruppe: im Speicher immer `groupContainer: .none` angeben (D106). Den Speicherort von Mein Wetter nicht ändern, sonst sind die Orte weg.
  - Die App-Kennung von Mein Garten braucht bei der Anmeldung jetzt auch die App-Gruppe.
- Xcode immer über `MeinDigitalesLeben.xcworkspace` öffnen. Sind zwei App-Projekte einzeln offen, meldet Xcode „Missing package product“.

## Modulkonzepte (15.12.2026, Plan abgenommen)
Arbeitszweig: `feature/planung-module` (abgezweigt von `feature/mein-garten-mg4`, nur Dokumente, nicht auf GitHub).
- Quelle: `/Volumes/SSD Eins Brain/Developer/Planung` (`02_Fachmodule`, `03_Gemeinsame_Dienste`), nur lesen. Nicht ins Repository kopieren, es ist öffentlich sichtbar.
- Ergebnis: `Fachmodule_Vergleich.md`, `Gesamtplan_Module.md`, APP_KATALOG.md Abschnitt 7, D109.
- Vor jeder Etappe die passenden Teilkonzepte lesen, dort stehen die Einzelheiten (Funktionen, Auswahl des Auftraggebers, Prüfkriterien).
- Offen: O23 (Kontoauszüge).

## GD1 gemeinsame Grundlagen (abgenommen am 15.12.2026)
Arbeitszweig: `feature/gd1-grundlagen` (aus `feature/planung-module`, darin auch MG4; auf GitHub).
- LifeNotify `Zustellung`: Ruhezeit und Verbergen; `AppleMitteilungen` wendet sie beim Senden und Planen an. Geplante Mitteilungen müssen nach einer Änderung neu geplant werden (Mein Garten beobachtet dafür `zustellungSchluessel`).
- LifeSettings `Sperre.swift`: `AppSperre`, `.lifeSperre(_:app:)` in der App-Datei, Schalter im Grundblock. Neue Apps: beides einsetzen und `INFOPLIST_KEY_NSFaceIDUsageDescription` eintragen.
- Oberflächen-Tests: „-Gesperrt“ startet gesperrt, der erste Versuch schlägt fehl, der zweite gelingt.

## ML1 Dashboard in Mein Leben (abgenommen am 15.12.2026)
Arbeitszweig: `feature/mein-leben-ml1` (aus `feature/gd1-grundlagen`).
- `Modelle/HeuteKarten.swift`: Karten, Profile, Speicherform. Neue Karte: Fall in `HeuteKarte` ergänzen und in `HeuteAnsicht.kachel(_:)` zuordnen.
- `Bereiche/Heute/MeldungsKacheln.swift`: Karten aus der Austauschablage. Beim Lesen wird `aufgeraeumt` angewendet, weil die meldende App ihre Datei nur beim Öffnen erneuert.

## ML2 Eigene Aufgaben in Mein Leben (abgenommen am 15.12.2026)
Arbeitszweig: `feature/mein-leben-ml2` (aus `feature/mein-leben-ml1`, auf GitHub).
- `Modelle/Aufgabe.swift` und `Speicher.swift` (SwiftData, erste Fassung `EigeneDatenV1`): Nach der Auslieferung neue Felder nur über eine neue Fassung oder mit Vorgabewert. `Dienste/AufgabenDienst.swift` ist der einzige Weg zum Ändern, `LebenSicherung.swift` muss jedes neue Feld kennen.
- LifeTime `naechsterKalendertermin(_:anker:faellig:erledigt:)`: fester Takt ab dem Serienbeginn. Mein Garten nutzt weiter `naechsterTermin` (ab dem Abhaken).
- `FormularRahmen`, `EingabeZeile` und `fehlerHinweis` sind von Mein Garten nach LifeDesign umgezogen.

## ML3 Kalender in Mein Leben (abgenommen am 15.12.2026)
Arbeitszweig: `feature/mein-leben-ml3` (aus `feature/mein-leben-ml2`).
- `Dienste/Kalenderdaten.swift` führt alle Quellen zusammen, die Ansichten liegen in `Bereiche/Planen/Kalender/`. `Dienste/TerminDienst.swift` ist der einzige Weg zum Ändern eigener Termine, `LebenSicherung.swift` (Datenversion 2) muss jedes neue Feld kennen.
- `Modelle/KalenderEinstellungen.swift` lädt Schulferien nur für gewählte Länder. Oberflächen-Tests nutzen `BeispielFerien` und gehen nicht ins Internet.
- Der Speicher wurde nur ergänzt; ein Test öffnet einen Speicher aus ML2.
- Bildschirmfotos vom iPad im Querformat sind aus den Tests heraus beschnitten; vollständig gelingen sie mit `xcrun simctl io … screenshot`.
- Danach: Polarlicht-Vorhersage in Mein Wetter (D115), dann MG5. Vor MG5 die Quellen für Pflanzendaten zeigen.

## W13 Polarlicht in Mein Wetter (abgenommen am 15.12.2026)
Arbeitszweig: `feature/wetter-polarlicht` (aus `feature/mein-leben-ml3`).
- LifeConnect `Umwelt/Polarlicht.swift` lädt und liest, `Dienste/Polarlichtrechnung.swift` rechnet (Aktivität, Dunkelheit, Wolken, beste Zeit), `Bereiche/Wetter/PolarlichtKachel.swift` zeigt an.
- Eine Nacht reicht von Mittag bis Mittag nach mittlerer Ortszeit, damit auch Orte in anderen Zeitzonen stimmen. Angezeigt wird die Zeit des Geräts.
- Test-Ort „Musternord“ (69,6° N) in `BeispielOrtssuche`.

## MG5 Pflanzen in Mein Garten (abgenommen am 16.12.2026)
Arbeitszweig: `feature/mein-garten-mg5` (aus `feature/wetter-polarlicht`).
- Quellen, Regeln und Messwerte: `Dokumentation/Pflanzenbibliothek.md`. Die Daten liegen als JSON in `Ressourcen/`; neue Pflanzen nur mit Quelle und Artikelfassung.
- `Modelle/Steckbrief.swift` (Bibliothek, Giftliste), `Modelle/Bestand.swift`, `Dienste/Angabenleser.swift` (eine Erkennung für Artikel, eingefügten Text und Markdown), `Dienste/GartenDienst+Pflanzen.swift`, `Dienste/Fotowerkzeug.swift`, Ansichten in `Bereiche/Pflanzen/`. Abruf: LifeConnect `Pflanzen/Pflanzenauskunft.swift`.
- Eine neue Angabe im Steckbrief braucht: Feld in `Steckbrief` samt Leser, Fall in `Steckbrieffeld`, Zeilen in `pruefen`, `leeren`, `eintragen` und `wert`.
- Oberflächen-Tests gehen nicht ins Internet (`Testauskunft`) und bekommen beim Import einen festen Text statt der Dateiauswahl.
- Blätter und Hinweise in Listen an eine Zeile hängen, nie an den Abschnitt: sonst bekommt jede Zeile eines.
- Mac: `ENABLE_USER_SELECTED_FILES = readwrite` ist für alle Dateifenster nötig, auch in neuen Apps (`Scripts/app-anlegen.sh`).
- Noch offen aus M02.04: Zustände wie „In Anzucht“ und „Ruhephase“, Preisrahmen bei Wünschen, Quelle je einzelnem Feld.

## MG6 Bestimmung per Foto in Mein Garten (abgenommen am 16.12.2026)
Arbeitszweig: `feature/mein-garten-mg6` (aus `feature/mein-garten-mg5`).
- Abruf: LifeConnect `Pflanzen/Pflanzenbestimmung.swift`. App: `Dienste/Bestimmungszugang.swift` (Schlüssel, Meldungen, Entwürfe), `Dienste/Kamera.swift`, `Bereiche/Pflanzen/BestimmungAnsicht.swift`. Einstieg: Kamera-Knopf im Bereich „Pflanzen“.
- Schlüssel: `Schluesselfach` in LifeAI, auch Grundlage von `AppleSchluesselbund`; die Ablage von Mein Wetter ist unverändert.
- Oberflächen-Tests senden nichts: `Bestimmungszugang.test()` liefert erfundene Vorschläge und zwei gemalte Bilder; der Schlüssel „falsch“ wird abgelehnt.
- Auf dem iPad meldet Apples Bedienungshilfen-Prüfung bei jedem offenen Fenster den abgedunkelten Text dahinter. Dafür gibt es `pruefeBarrierefreiheit(…, fenster: true)`.
- Mein Wetter: Die Bedienungshilfen-Prüfung läuft in zwei Teilen, zuerst die harten Punkte, dann Kontrast und Schrift. Apples Schriftprüfung verstellt die Schriftgröße, dabei springt eine lange Liste; in einem Durchgang gab das wechselnde Falschmeldungen.
- Der Simulator meldet mit Xcode 27.3 eine Kamera. Aufgenommen wurde damit nichts.
- Noch offen: echte Bestimmung mit Schlüssel; Ergebnis für eine schon vorhandene Pflanze übernehmen; Verlauf der Bestimmungen (M02.04).

## MG7 Ernte und Gartenbestand in Mein Garten (abgenommen am 16.12.2026)
Arbeitszweig: `feature/mein-garten-mg7` (aus `feature/mein-garten-mg6`).
- Modelle: `Modelle/Ernte.swift`, `Modelle/Lager.swift`, `Modelle/Mengen.swift` (Einheiten, Summen), Entwürfe in `Modelle/ErnteEntwurf.swift`. Buchungen: `Dienste/GartenDienst+Ernte.swift`. Ansichten: `Bereiche/Ernte/`.
- Der Name von Pflanze und Beet steht als Kopie in der Ernte; beim Löschen schreibt `erntenLoesen(von:)` den letzten Stand hinein. Neue Wege zum Löschen müssen das auch tun.
- Nach der ersten Buchung oder Verwendung bleibt die Einheit fest, sonst stimmte die Rechnung nicht mehr.
- Umschalter über Listen als `safeAreaBar` an die Liste hängen, nicht in einem `VStack` darüber: sonst schiebt sich der Titel darüber, wenn sich die Schriftgröße ändert.
- `MengenZeile` ordnet Text und Menge bei sehr großer Schrift untereinander an.
- **Logik-Tests auf dem Mac brauchen einen wachen Bildschirm.** Am 16.12.2026 wurde die Test-App bei schlafendem Bildschirm mehrmals von außen beendet; welches Programm das tat, stand nicht im Protokoll. Mit `caffeinate -dis` davor liefen alle Tests durch. Das passt auch zum roten Schritt von Mein Wetter bei MG6.
- Noch offen aus M02.10 und M02.11: Reservierungen, Ertrag je Fläche, Lagerorte in Ebenen, Wartung und Zustand von Werkzeug, Fotos beim Artikel, Übergabe an Meine Küche und Mein Einkauf, Ernteprognose (nach MG8).

## MG8 Gemüse anbauen in Mein Garten (abgenommen am 16.12.2026)
Arbeitszweig: `feature/mein-garten-mg8` (aus `feature/mein-garten-mg7`).
- Daten: `Ressourcen/Anbaudaten.json` (Zeiten in Monatsdritteln 1 bis 36, Pausen, Nachbarpaare, Quellen mit Fassung), gelesen von `Modelle/Anbaudaten.swift`. `Anbauangaben(steckbrief)` gibt eigene Angaben vor mitgelieferten zurück; Ansichten nie direkt auf die Datei zugreifen lassen.
- Modelle: `Modelle/Anbau.swift` (Anbau, Anzucht), Entwürfe in `Modelle/AnbauEntwurf.swift`. Regeln ohne Oberfläche: `Dienste/Anbauberatung.swift`. Buchungen: `Dienste/GartenDienst+Anbau.swift`. Ansichten: `Bereiche/Anbau/`.
- Die Fruchtfolge nimmt den Anbauplan und dazu Gemüse und Kräuter mit Pflanzdatum, die keinen Planeintrag haben. Eine Pflanze aus dem Plan zählt deshalb nicht doppelt.
- Pause „4 Jahre“ heißt: frühestens im fünften Jahr wieder. Ohne Zahl aus einer Quelle gibt es kein „zu früh“.
- Wer ein Beet löscht, muss `anbauLoesen(von:)` aufrufen, beim Löschen von Saatgut `anzuchtenLoesen(von:)`; beide schreiben den letzten Namen hinein.
- Einlesen: `Angabenleser.datei` versucht zuerst beschriftete Zeilen, sonst sucht es in den Sätzen und kennzeichnet das. Überschriften wie „Anbau“ oder „Standort“ zählen nicht als Pflanze.
- Obsidian-Notizen (`type: pflanze` oder `botanisch` in den Eigenschaften) liest `Dienste/Notizleser.swift`. Die Beispiele des Auftraggebers sind seine persönlichen Daten: nie ins Repository, in Tests stehen nur erfundene Notizen.
- Große Schrift: nach `simctl ui … content_size` immer mit demselben Befehl ohne Wert nachsehen. Er brach einmal mit „Connection interrupted“ ab, und der Durchlauf lief unbemerkt mit normaler Schrift.
- Noch offen aus M02.05: Gewächshaus und geschützter Anbau, Düngung, Ernteprognose, Erinnerungen aus dem Anbauplan.

## MG12 Pflanzengesundheit und Gartentagebuch in Mein Garten (abgenommen am 17.12.2026)
Arbeitszweig: `feature/mein-garten-mg12` (aus `feature/mein-garten-mg11`).
- Werte: `Modelle/Gesundheit.swift` (Fall mit Beobachtungen, Verdacht, Maßnahmen; Regeln in `Fallwerte.hinweise`), `Modelle/Tagebuch.swift` (Eintrag, Fassungen, Papierkorb). Rückblick und Export: `Dienste/Rueckblick.swift`. Speichern und Ereignisse: `Dienste/GartenDienst+Tagebuch.swift`. Ansichten in `Bereiche/Gesundheit/` und `Bereiche/Tagebuch/`.
- Fall und Eintrag liegen als JSON in `daten` (wie die Kombinationen aus MG11): neue Felder nur freiwillig.
- Fotos beider: `Gartenbild` mit `zu` = Kennung des Falls oder Eintrags. `FotoAbschnitt` ist seit MG12 allgemein (`GespeichertesFoto`).
- `GartenDienst.sichern(Fallwerte)` lehnt ein als erledigt eingetragenes, nicht geprüftes Pflanzenschutzmittel ab; die Oberfläche sperrt den Schalter vorher.
- Neue Ereignisarten für Rückblicke in `GartenDienst.ereignisse(in:)` ergänzen; nur Erledigtes und Gemessenes.
- `papierkorbAufraeumen` läuft beim Start (`Speicher.erstellen`), nicht in Tests.
- Testdaten: `-Beispieltagebuch` (schließt `-Beispielgarten` ein).
- Schadbilder: `Ressourcen/Schadbilder.json` (gelesen von `Modelle/Schadbilder.swift`), Ansichten in `Bereiche/Gesundheit/SchadbilderAnsicht.swift`. Texte selbst formuliert, nie aus Wikipedia kopieren; `wikipediaStand` ist die Artikelfassung.
- Noch offen aus M02.09 und M02.12: Bilder zu den Schadbildern, Krankheiten per Foto, KI-Zusammenfassung, Vorlagen, Vorher-Nachher, Wetter zum Eintrag, Verknüpfung mit dem Tagebuch in Mein Leben (ML8), Widgets, Statistik und Export der Fälle (MG14).

## MG11 Stauden in Mein Garten (abgenommen am 17.12.2026)
Arbeitszweig: `feature/mein-garten-mg11` (aus `feature/mein-garten-mg10`).
- Werte, Suche und Ideen: `Modelle/Stauden.swift`. Rechnen: `Dienste/Bluehkalender.swift` (Kalender, Lücken, `Standortpruefung`). Ansichten in `Bereiche/Stauden/`.
- `Staudensuche.urteil` kennt drei Antworten: passt, teils unbekannt, passt nicht. Unbekanntes nie als passend zeigen.
- `Mischungswerte` liegt als JSON in `Staudenmischung.daten`: Neue Felder müssen freiwillig sein, sonst ist Altes nicht mehr lesbar. In der App heißt es „Kombination“.
- Die Bibliothek enthält weder Stück je m² noch Geselligkeit, Lebensbereiche oder Winterbild (keine freigegebene Quelle). Die 22 Ideen sind Suchmerkmale, keine Pflanzenlisten.
- Testdaten: `-Beispielstauden` zusätzlich zu `-Beispielgarten`, damit die Zahlen der älteren Tests stimmen.
- Stehen auf dem iPad viele Tests rot, weil Knöpfe fehlen: im Test-Simulator unter Einstellungen > Multitasking & Gesten „Apps im Vollbildmodus“ prüfen (stand am 17.12.2026 auf „Apps als Fenster“).
- `.sheet` nie an eine `Section` hängen: Das Blatt schließt sich sofort wieder. An eine Zeile oder die Liste hängen.
- Noch offen aus M02.06: Übernahme in den Pflanzplan und Varianten (MG13), Vorlagen für Insekten, pflegeleichte Beete und Blattschmuck (Quelle fehlt), Entwicklung über fünf Jahre, Statistik (MG14). Das Konzept wünscht 50 Arten; es sind 53.

## MG10 Gartenplan und Pflanzplan in Mein Garten (abgenommen am 17.12.2026)
Arbeitszweig: `feature/mein-garten-mg10` (aus `feature/mein-garten-mg9`).
- Rechnen: `Modelle/Plangeometrie.swift` (Meter im Garten, Zentimeter ab Beetmitte im Pflanzplan). Objektarten und Ebenen: `Modelle/Planobjekt.swift`; Plätze, Formel und Abstandsprüfung: `Modelle/Pflanzplan.swift`.
- Ändern: immer über `Aenderung` und `GartenDienst.anwenden` (`Dienste/GartenDienst+Plan.swift`). Nur so stimmen Rückgängig (`Planverlauf`, gilt bis zum Verlassen der Seite) und die Verknüpfung mit dem Beet.
- Die Maße eines Beetes stehen nur in seinem Planobjekt, auch wenn der Garten keinen Plan hat. `Beet.groesse` ändert sich nur durch den Knopf „… eintragen“.
- Wer ein Beet löscht, muss `planLoesen(von:)` aufrufen; beim Wechsel des Gartens `planMitnehmen`.
- Ansichten in `Bereiche/Plan/`: `Zeichenflaeche` (Zoom, Verschieben, Ziehen) wird von beiden Plänen benutzt, `PlanBild` zeichnet Plan und Vorschau. Die Zeichnung selbst kann VoiceOver nicht lesen, deshalb `elemente` und die Liste „Alle Objekte“.
- Startmaße der Objekte und der Randabstand von 15 cm sind Vorschläge von Claude, keine Norm. Pflanzabstände liefert die App nicht, weil die freigegebenen Quellen keine enthalten; sie kommen aus eigenen Steckbriefen oder von Hand.
- Bekannter Fehler, älter als MG10 und in allen drei Apps: Erscheint eine `EingabeZeile` (LifeDesign) erst durch Rollen, öffnet ein Tipp auf die Beschriftung die Eingabe nicht, ein Tipp auf das Feld selbst schon. Der Tipp kommt an, aber das Setzen von `aktiv` wirkt nicht; auch verzögertes Setzen half nicht.
- Noch offen aus M02.02 und M02.03: Objekte gruppieren, Deckkraft je Ebene, eigene Objektvorlagen, Saatband, Übernahme in den Anbauplan; Sonne und Schatten, Varianten, frühere Stände, Einlesen und Ausgeben kommen mit MG13.

## MG9 Pflege, Wasser und Boden in Mein Garten (abgenommen am 16.12.2026)
Arbeitszweig: `feature/mein-garten-mg9` (aus `feature/mein-garten-mg8`).
- Vorlagen: `Ressourcen/Arbeitsvorlagen.json`, gelesen von `Modelle/Arbeitsvorlage.swift`; dort steht auch der Text zu § 39 BNatSchG mit Quelle (gelesen am 16.12.2026). Die Schritte hat Claude allgemein formuliert, sie stammen nicht aus einer geprüften Quelle. Alle Vorlagen beginnen mit 15 Minuten als Schätzung (`anfangsMinuten`).
- `GartenDienst.verbuchen` ist der einzige Weg, eine Arbeit zu erledigen (Abhaken und Ausführung). Dauer wird nie aus dem Abhaken abgeleitet. Ist Zeit gemessen, fragt die App beim Abhaken nach.
- Urlaubsvertretung: `Vertretungsplan` in `Dienste/GartenDienst+Pflege.swift`, wird nicht gespeichert und hakt nichts ab.
- Wasser, Boden, Kompost: `Modelle/WasserBoden.swift`, `Dienste/GartenDienst+Boden.swift`, Ansichten in `Bereiche/Boden/`. Wer ein Beet löscht, muss `bodenLoesen(von:)` aufrufen, bei einem Garten `regenLoesen(von:)`.
- `testBarrierefreiheitUrlaubsvertretung` startet die App eigens neu: Am Ende eines langen Laufs meldete Apples Prüfung auf dem iPad dort manchmal einen Text ohne Element, Ursache unbekannt.
- Lange Prüfungen mit `nohup … & disown` starten, sonst enden sie mit der Sitzung.
- Keine Bilanz (Verdunstung und Versickerung unbekannt), keine Bewertung von Messwerten, keine Düngermengen.
- Noch offen aus M02.07 und M02.08: Jahreszeiten in den Vorlagen (keine freigegebene Quelle), Hinweise zu Hitze, Wind und Regen (Mein Wetter liefert sie nicht), Fotos der Arbeiten (MG12), Bewässerungsanlagen und Sensoren.

## TestFlight (eingerichtet am 16.12.2026)
- Einträge in App Store Connect hat Harald angelegt, je App eine interne Testgruppe. Installation auf seinem iPhone bestätigt, Daten erhalten.
- Neue Version: abgenommenen Stand mit `git archive` nach `build/testflight/quelle` holen, dort `xcodebuild archive` über den Workspace, danach `xcodebuild -exportArchive … -allowProvisioningUpdates` mit `method` = `app-store-connect`, `destination` = `upload`, `testFlightInternalTestingOnly` = ja. Vorher `CURRENT_PROJECT_VERSION` der App erhöhen und committen; jede Build-Nummer geht nur einmal. Nach einer Abnahme ohne Nachfrage (D119), sonst Harald fragen.
- Jede Version läuft nach 90 Tagen ab (die ersten Mitte März 2027).
