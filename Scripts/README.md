# Scripts

Hilfsskripte für die Entwicklung (z. B. Prüfungen, Builds). Skripte dürfen nur innerhalb des Projektverzeichnisses arbeiten und keine Zugangsdaten enthalten.

## Vorhandene Skripte

| Skript | Zweck |
|---|---|
| `pruefen.sh` | Baut und testet alle Pakete und Apps (Mac, iPhone- und iPad-Simulator). Mit `--mac-oberflaeche` auch die Oberflächen-Tests auf dem Mac. Siehe TESTPLAN.md 2.1. |
| `app-anlegen.sh` | Legt das leere Grundgerüst einer App an (Projekt, Startansicht, Logik- und Oberflächen-Test, gemeinsames Schema). Beispiel: `./Scripts/app-anlegen.sh A10-MeinWetter MeinWetter meinwetter "Mein Wetter"`. Überschreibt nie ein vorhandenes Projekt. |
| `app-symbole.swift` | Zeichnet die Home-Bildschirm-Symbole (ohne SF Symbols) und schreibt sie in die Asset-Kataloge der Apps. Aufruf: `swift Scripts/app-symbole.swift`. Überschreibt nur die Dateien in `AppIcon.appiconset`. |
