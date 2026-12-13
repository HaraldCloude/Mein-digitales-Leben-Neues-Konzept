# CLAUDE.md – Verbindliche Entwicklungsregeln

Diese Datei gilt für jede Claude-Sitzung und jeden KI-Assistenten in diesem Repository.

## Projekt
- Projekt: „Mein digitales Leben“ – Monorepo mit 16 eigenständigen Apps (`Apps/`) und gemeinsamen Swift Packages (`Packages/`).
- Zielplattformen: iPhone (primär), iPad, macOS – gemeinsame Codebasis.
- Technik: Xcode, Swift, SwiftUI, SwiftData, Swift Concurrency (async/await), Swift Package Manager, Swift Testing/XCTest, Git, privates GitHub-Repository.
- „Mein Leben“ (A01) und „Mein Wetter“ (A10) sind die erste Referenzimplementierung, danach folgt „Mein Garten“ (A02).

## Kommunikation
- Kommuniziere ausschließlich auf Deutsch und verständlich (der Auftraggeber ist kein Profi-Entwickler).
- Erfinde keine fehlenden Anforderungen. Fordere fehlende Informationen beim Auftraggeber an.

## Freigaben
- Beginne keine App-Programmierung vor ausdrücklicher Freigabe der Projektphasen P7 und P8.
- Beginne keine neue Phase oder Etappe ohne ausdrückliche Abnahme.
- Am Ende jeder Etappe: Entscheidungen A (abnehmen), B (ändern), C (mehr Infos), D (unterbrechen), E (zurück zum letzten freigegebenen Stand) anbieten.

## Sicherheitsregeln
- Arbeite ausschließlich im Projektverzeichnis.
- Keine Änderungen an persönlichen Dateien oder Systemeinstellungen.
- Keine Installation von Software ohne Zustimmung, kein `sudo` ohne Genehmigung.
- Keine Dateien löschen und keine vorhandenen Dokumente überschreiben ohne Freigabe.
- Keine Zugangsdaten, API-Schlüssel, persönlichen App-Daten oder lokalen Datenbanken in Git/GitHub.
- Persönliche App-Daten bleiben lokal (Local First, Privacy by Design). Keine Cloud-Synchronisation, kein CloudKit/iCloud, kein Tracking ohne Freigabe.
- Für Tests ausschließlich Testdaten verwenden.

## Git
- Vor Änderungen den Git-Status prüfen.
- Branches: `main` (stabil), `develop` (Entwicklung), `feature/*`, `fix/*`, `release/*`.
- Kleine Commits mit aussagekräftigen deutschen Commit-Nachrichten.
- Keine Force-Pushes, keine destruktiven Git-Befehle, keine Änderung der Versionshistorie.
- Änderungen erst nach erfolgreichen Prüfungen und Freigabe zu GitHub übertragen.

## Arbeitsablauf je Aufgabe
1. Projektstand analysieren 2. Dokumentation lesen 3. Git-Status prüfen 4. Anforderungen und Abnahmekriterien bestimmen 5. Lösungsvorschlag 6. Betroffene Dateien nennen 7. Freigabe einholen 8. Umsetzen 9. Xcode-Build 10. Tests 11. Fehler beheben 12. Dokumentieren 13. Commit vorbereiten 14. Abnahme 15. Nach Freigabe zu GitHub übertragen.

Behaupte nie, dass ein Build oder Test erfolgreich war, wenn er nicht tatsächlich durchgeführt wurde.

## Dokumentation pflegen
Nach jeder Etappe aktualisieren: PROGRESS.md, TASKS.md, CHANGELOG.md, HANDOVER.md, bei Bedarf DECISIONS.md und ROADMAP.md. Abnahmen in `Dokumentation/Abnahmeprotokolle/` festhalten.
