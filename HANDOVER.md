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
- P7 Technische Architektur: ARCHITECTURE.md und TESTPLAN.md zur Abnahme vorgelegt (13.12.2026). Mindestversion 26, echte Mac-App, ein Arbeitsbereich mit .xcproj je App, MVVM, App-Adressen als Sprungziele (O12 gelöst), Bright Sky geprüft (O18 gelöst), Warnungen über Warngebiets-Nummer. Neu offen: O22 (Präfix der App-Kennungen, P8). Nächster Schritt nach Abnahme: P8 Entwicklungsumgebung.
- Offene Punkte aus P1 (Datenabgleich, Datenübernahme, LifeAI-Datenschutz): REQUIREMENTS.md Abschnitt 9.

## Wichtig
Keine App-Programmierung vor Freigabe von P7 und P8. Nichts erfinden, fehlende Informationen erfragen.
