# Architektur

## Grundaufbau
Monorepo mit eigenständigen App-Projekten und gemeinsam nutzbaren Swift Packages.

```
Apps/            16 eigenständige Apps (A01–A16), je eigenes Verzeichnis
Packages/        Gemeinsame Swift Packages
Dokumentation/   Konzepte, Architektur, Designsystem, Datenmodelle, Abnahmeprotokolle
Tests/           App-übergreifende Tests
Scripts/         Hilfsskripte
```

## Geplante gemeinsame Pakete
LifeDesign, LifeConnect, LifeAI, LifeBackup, LifeNotify, LifeSettings, LifeTime. Aufgaben, Schnittstellen und Abhängigkeiten stehen in PACKAGES.md (Phase P6). Weitere Pakete nur nach Prüfung und Freigabe.

## Technische Grundsätze (aus den Projektvorgaben)
- Swift, SwiftUI, SwiftData, Swift Concurrency
- Klare Trennung von Oberfläche, Anwendungs- und Geschäftslogik, Datenmodellen, Datenzugriff, Diensten, Konfiguration und Tests
- Vorgesehen: MVVM mit getrennter Service- und Datenschicht
- Keine unnötigen externen Bibliotheken; jede Abhängigkeit wird begründet

Die konkrete Architektur wird in der zuständigen Projektphase ausgearbeitet und in DECISIONS.md festgehalten.
