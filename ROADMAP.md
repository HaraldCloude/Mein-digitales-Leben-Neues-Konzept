# Roadmap

Das Projekt wird in den Projektphasen P1 bis P16 entwickelt. Die Phasen wurden am 13.12.2026 vom Auftraggeber freigegeben. Die Konzepte der Phasen werden neu erstellt und in `Dokumentation/Konzepte/` abgelegt.

| Phase | Name | Inhalt | Status |
|---|---|---|---|
| P1 | Anforderungsanalyse | Ziele, Zielgruppe, Nutzungsszenarien (REQUIREMENTS.md) | Abgenommen (13.12.2026) |
| P2 | App-Katalog | Aufgaben, Abgrenzung und Prioritäten der 16 Apps (APP_KATALOG.md) | Abgenommen (13.12.2026) |
| P3 | App-Struktur und Navigation | Bildschirmkonzepte, Bedienung auf iPhone, iPad und Mac (NAVIGATION.md) | Abgenommen (13.12.2026) |
| P4 | Designsystem | Farben, Schriften, Komponenten (DESIGN.md, LifeDesign) | Abgenommen (13.12.2026) |
| P5 | Datenmodell und Datenschutz | SwiftData-Modelle, Local First, Sicherungen (DATA_MODEL.md, PRIVACY.md, SECURITY.md) | Abgenommen (13.12.2026) |
| P6 | Gemeinsame Pakete | Aufgaben und Schnittstellen der 7 Life-Pakete (PACKAGES.md) | Abgenommen (13.12.2026) |
| P7 | Technische Architektur | Projektaufbau, MVVM, Testkonzept (ARCHITECTURE.md, TESTPLAN.md) | Abgenommen (13.12.2026) |
| P8 | Entwicklungsumgebung | Xcode-Projekt, Swift-/Git-Prüfung, automatische Prüfungen | Abgenommen (13.12.2026) |
| P9 | Prototyp Mein Leben und Mein Wetter | Grundgerüst, erste Kernfunktion | Abgenommen (13.12.2026) |
| P10 | Funktionsentwicklung Mein Leben und Mein Wetter | Funktionen einzeln mit Tests | Abgenommen |
| P11 | Gemeinsame Pakete umsetzen | Was Mein Leben und Mein Wetter brauchen, wird zum Paket | Abgenommen |
| P12 | Plattformintegration | iPad und Mac | Abgenommen (14.12.2026) |
| P13 | Qualitätssicherung | Tests, Datenschutz, Barrierefreiheit, Performance | Abgenommen (14.12.2026) |
| P14 | Veröffentlichung Mein Leben und Mein Wetter | Version 1.0, GitHub Release, TestFlight | Abgenommen (14.12.2026; TestFlight später, D088) |
| W1–W8 | Mein Wetter 2.0 (vor P15, D089) | Konzept `Dokumentation/Konzepte/MeinWetter-2.0_Konzept.md`; acht Etappen mit eigener Abnahme | W1 abgenommen (14.12.2026), W2 abgenommen (14.12.2026), W3 abgenommen (14.12.2026), W4 abgenommen (14.12.2026), W5 abgenommen (14.12.2026), W6 abgenommen (15.12.2026), W7 abgenommen (15.12.2026), W8 abgenommen (15.12.2026) |
| GD1, ML1–ML9, W9–W12 | Anpassung der fertigen Apps an die Modulkonzepte (D109) | Plan `Dokumentation/Konzepte/Gesamtplan_Module.md`: gemeinsame Grundlagen, Mein Leben 2.0, Ausbau Mein Wetter | Plan abgenommen (15.12.2026); GD1 abgenommen, ML1 abgenommen, ML2 abgenommen, ML3 abgenommen, W13 (Polarlicht) abgenommen |
| P15 | Weitere Apps | Die übrigen 14 Apps nacheinander nach diesem Muster, Reihenfolge laut APP_KATALOG.md (zuerst Mein Garten) | Begonnen (Mein Garten, MG5 von MG14 abgenommen, MG6 gebaut, Abnahme offen) |
| P16 | Pflege und Weiterentwicklung | Updates, neue Apps, Fehlerbehebung | Offen |

Feste Vorgaben:
- App-Programmierung beginnt erst nach ausdrücklicher Freigabe von P7 und P8.
- „Mein Leben“ (A01) und „Mein Wetter“ (A10) sind die erste Referenzimplementierung, danach folgt „Mein Garten“ (A02). Geändert am 13.12.2026 durch den Auftraggeber (D008).
- Jede Phase endet mit einer Abnahme.

Zuordnung zu den 9 Entwicklungsphasen der Projektanweisungen: P1–P2 = Anforderungsanalyse, P3–P6 = Konzeption, P7 = Technische Architektur, P8 = Entwicklungsumgebung, P9 = Prototyp, P10–P11 = Funktionsentwicklung, P12 = Plattformintegration, P13 = Qualitätssicherung, P14 = Veröffentlichung. P15–P16 ergänzen den Ausbau und die Pflege.
