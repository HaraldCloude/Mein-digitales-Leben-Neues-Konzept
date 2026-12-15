# Abnahmeprotokoll – Mein Garten, Etappe MG3: Austausch mit Mein Wetter und Mein Leben

- Datum: 15.12.2026
- Grundlage: Konzept Mein Garten (D101), Festlegungen D105 und D106
- Status: **abgenommen** (Entscheidung A von Harald, 15.12.2026)

## Umfang
- Mein Garten zeigt oben in „Arbeiten“ und bei Gießarbeiten das Gartenwetter aus Mein Wetter: gießen oder nicht, Begründung, Frost, Ort und Stand.
- Frostempfindliche Pflanzen sind bei Frost gekennzeichnet.
- Mein Leben zeigt unter „Tägliche Aufgaben“ heute fällige und überfällige Gartenarbeiten; ein Tipp öffnet Mein Garten.
- Mein Wetter gibt das Gartenwetter beim Öffnen, im Hintergrund und beim Ändern der Rolle „Garten“ weiter.

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 23 von 23 Schritten grün (iPhone- und iPad-Simulator, Logik-Tests auf dem Mac).
- Echter Austausch der drei Apps im iPhone-Simulator mit echtem Wetter für Berlin: Gießhinweis kam in Mein Garten an, die Arbeit „Gießen“ in Mein Leben.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/MG3_*.png`.

## Gefundener und behobener Fehler
- Mit der App-Gruppe legte Mein Garten seinen Speicher an dieselbe Stelle wie Mein Wetter. Im Simulator ging dadurch der Test-Ort in Mein Wetter verloren. Mein Garten speichert jetzt wieder im eigenen Ordner (D106), ein Test prüft das. Danach blieb der Speicher von Mein Wetter beim Öffnen von Mein Garten unverändert. Auf echten Geräten war dieser Stand nie.

## Hinweise
- Nicht auf echten Geräten geprüft. Die App-Kennung von Mein Garten ist noch nicht bei Apple angemeldet.
- Auf dem Mac liefen nur Logik-Tests; Oberfläche und Austausch wurden dort nicht angesehen.
- Das Gartenwetter braucht in Mein Wetter einen Ort mit der Rolle „Garten“ und gilt nur am selben Tag.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
