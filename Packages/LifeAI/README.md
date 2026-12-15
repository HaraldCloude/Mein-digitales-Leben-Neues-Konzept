# LifeAI

Status: Umgesetzt seit 15.12.2026 (D097), genutzt von Mein Wetter. Gemeinsames Swift Package, nutzt kein anderes Life-Paket und keine fremde Bibliothek.

Aufgabe: Fragen an den gewählten KI-Dienst (Claude oder ChatGPT) senden, Zugangsschlüssel verwahren, Kosten begrenzen.

- `KIDienst`, `KIPreis`: Dienste, Modelle, Listenpreise. Bei Preisänderungen hier anpassen, auch `KIPreis.stand`.
- `OnlineKI`: Abruf über HTTPS bei Anthropic (Messages API) und OpenAI (Responses API).
- `AppleSchluesselbund`: Schlüssel nur auf diesem Gerät.
- `ICloudAbgleich`: teilt die Verbrauchszähler der eigenen Geräte über die private iCloud (D098). Die App braucht dafür die Berechtigung „Key-value storage“.
- `KIVerbrauch`: zählt je Monat über alle Geräte, warnt bei 50, 80 und 90 %, sperrt am Limit.
- `KIAssistent`: verbindet die Teile für die App.

Pflicht für jede App: Daten gehen nie automatisch an KI-Dienste. Vor jedem Senden zeigt die App den vollständigen Inhalt und wartet auf Bestätigung (D028, PRIVACY.md Abschnitt 5, SECURITY.md).
