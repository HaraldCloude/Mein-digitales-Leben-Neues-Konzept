# Übergabe an eine neue KI-Sitzung

Stand: 13.12.2026

## Bitte zuerst lesen
CLAUDE.md, REQUIREMENTS.md, APP_KATALOG.md, NAVIGATION.md, DESIGN.md, DATA_MODEL.md, PRIVACY.md, SECURITY.md, PACKAGES.md, ARCHITECTURE.md, TESTPLAN.md, PROGRESS.md, TASKS.md, ROADMAP.md, DECISIONS.md.

## Aktueller Stand
- Grundstruktur und Dokumentation sind angelegt. Es gibt noch keinen Programmcode.
- 16 Apps geplant (A01–A16), „Mein Leben“ (A01) und „Mein Wetter“ (A10) sind die erste Referenz, danach „Mein Garten“ (A02).
- 7 gemeinsame Pakete: Aufgaben und Schnittstellen in PACKAGES.md (P6), noch kein Code.

- Branches `main` und `develop` vorhanden. Entwicklung läuft über `develop`.
- Projektphasen P1 bis P16 sind benannt (siehe ROADMAP.md).
- P1 Anforderungsanalyse abgenommen (REQUIREMENTS.md).
- Entwicklungsrechner: MacBook mit Xcode 27.2.

## Offene Punkte
- Swift- und Git-Version auf dem MacBook ungeprüft (spätestens in P8).
- P2 App-Katalog (APP_KATALOG.md) abgenommen. A11–A16 verschoben, Aufgaben später.
- P3 App-Struktur und Navigation: NAVIGATION.md und klickbarer HTML-Prototyp abgenommen (13.12.2026). O9 in P4 gelöst.
- P4 Designsystem: DESIGN.md und Variantenvergleich `Dokumentation/Designsystem/Prototyp/P04_Designvarianten.html` abgenommen (13.12.2026). 
- P5 Datenmodell und Datenschutz: DATA_MODEL.md, PRIVACY.md und SECURITY.md abgenommen (13.12.2026). iCloud-Abgleich freigegeben, anfangs aus (D024). Wichtig: Kein bezahltes Apple-Entwicklerkonto vorhanden (O16) – nötig für iCloud und App Groups. Nächster Schritt nach Abnahme: P6 Gemeinsame Pakete.
- P6 Gemeinsame Pakete: PACKAGES.md abgenommen (13.12.2026). Wetterdienst Bright Sky (DWD-Daten, D030), Einstellungen-Grundblock (D034), LifeAI erst später (D035). Nächster Schritt nach Abnahme: P7 Technische Architektur.
- P7 Technische Architektur: ARCHITECTURE.md und TESTPLAN.md abgenommen (13.12.2026). Mindestversion 26, echte Mac-App, ein Arbeitsbereich mit .xcproj je App, MVVM, App-Adressen als Sprungziele (O12 gelöst), Bright Sky geprüft (O18 gelöst), Warnungen über Warngebiets-Nummer. Neu offen: O22 (Präfix der App-Kennungen, P8). Nächster Schritt nach Abnahme: P8 Entwicklungsumgebung.
- Offene Punkte aus P1 (Datenabgleich, Datenübernahme, LifeAI-Datenschutz): REQUIREMENTS.md Abschnitt 9.

## Wichtig
Keine App-Programmierung vor Freigabe von P7 und P8. Nichts erfinden, fehlende Informationen erfragen.

## P8 Entwicklungsumgebung – Übergabe (13.12.2026, in Arbeit)
Arbeitszweig: `claude/project-thread-eppfmp` (aus `develop`). P8 wird in einem neuen Claude-Projekt in der Desktop-App fortgesetzt, weil nur dort der Mac des Auftraggebers erreichbar ist.

Entscheidungen des Auftraggebers am 13.12.2026 (Antwort „1a, 2a, 3a, 4a, 5b, 6a“):
- O16: Bezahltes Apple-Entwicklerkonto jetzt **nicht** kaufen; für P8/P9 reicht das kostenlose Konto. Rechtzeitig vorher Bescheid geben (spätestens Austauschablage). Nie für ihn anmelden oder kaufen.
- O22: Präfix der App-Kennungen `io.github.haraldcloude` (z. B. `io.github.haraldcloude.meinwetter`, `io.github.haraldcloude.meinleben`).
- Leeres Grundgerüst schon in P8 anlegen, wirklich bauen und testen (keine App-Funktionen, die Apps zeigen nur ihren Namen).
- Prüfungen: Prüfskript auf dem Mac **und** GitHub-Prüfung nur bei Pull Requests. GitHub Free: 12 USD/Monat Inklusiv-Rechenzeit ≈ 190 macOS-Minuten; vor dem Einschalten mit ihm abstimmen.
- Projektordner auf dem Mac: `/Volumes/SSD Eins Brain/Developer/MeinDigitalesLeben` (externe SSD, Leerzeichen im Pfad).
- Arbeit auf dem Mac per Claude (Remote Control/Ordnerzugriff); nichts installieren, kein sudo ohne Zustimmung.
- App-Adressen `meinleben://` und `meinwetter://`: per Websuche keine fremde App gefunden.

Schon vorbereitet (Commit auf dem Arbeitszweig, **noch nie gebaut**, im Container gab es kein Swift):
- Sechs Pakete mit Platzhalter und je einem Test: LifeDesign, LifeTime, LifeConnect, LifeBackup, LifeNotify, LifeSettings (LifeAI bewusst nicht, D035). Abhängigkeiten laut PACKAGES.md Abschnitt 2.
- `MeinDigitalesLeben.xcworkspace` (bisher nur mit den Paketen).
- `Scripts/pruefen.sh`: baut und testet alle Pakete und App-Projekte.
- `.github/workflows/pruefung.yml`: GitHub-Prüfung (Runner `xcode-27`), nur bei Pull Requests mit Code-Änderungen.

Noch zu tun in P8:
1. Mac prüfen: macOS-Version, `xcodebuild -version`, `swift --version`, `git --version`, Git-Name/E-Mail, installierte Simulatoren (iOS 26/27), freier Platz auf der SSD.
2. Repository in den Projektordner holen (bzw. vorhandenen Stand prüfen), Arbeitszweig auschecken.
3. In Xcode 27.2 die App-Projekte `Apps/A01-MeinLeben/MeinLeben.xcproj` und `Apps/A10-MeinWetter/MeinWetter.xcproj` anlegen (ein Ziel für iPhone, iPad, Mac; Mindestversion 26; Swift 6 strikt; Tests mit Swift Testing, UI-Tests mit XCTest; Kennung siehe oben) und in den Arbeitsbereich aufnehmen.
4. `./Scripts/pruefen.sh` laufen lassen, Fehler beheben, echte Ergebnisse berichten.
5. TESTPLAN.md (Befehle), PROGRESS, TASKS, CHANGELOG, DECISIONS (O16/O22), Bericht mit A–E.
