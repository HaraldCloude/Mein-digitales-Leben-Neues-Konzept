# Abnahmeprotokoll – GD1: gemeinsame Grundlagen

- Datum: 15.12.2026
- Grundlage: Gesamtplan (D109, D110), Festlegungen D111
- Status: **zur Abnahme vorgelegt**

## Umfang
- Ruhezeit (anfangs 22 bis 7 Uhr) und „Inhalt verbergen“ für Mein Wetter und Mein Garten; Mein Leben hat keine Mitteilungen
- Mein Wetter: Unwetterwarnungen auf Wunsch auch in der Ruhezeit mit Ton
- Sperre mit Face ID, Touch ID oder Gerätecode in Mein Leben, Mein Wetter und Mein Garten, anfangs aus
- Sicherungs-Erinnerung nach 7 oder 30 Tagen
- Farben und Symbole für A11 bis A16 (`Dokumentation/Konzepte/Prototyp/GD1_Farben.png`)

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 23 von 23 Schritten grün (Pakete, drei Apps auf Mac, iPhone- und iPad-Simulator).
- Neu geprüft: Ruhezeit über Mitternacht, leise Zustellung, Verbergen, Unwetter als wichtig, Sperre beim Start und nach dem Verlassen, offene Eingabe bleibt auf iPhone und iPad erhalten.
- Bilder vom iPhone angesehen (`GD1_Bilder.png`).

## Hinweise
- Nicht geprüft: echtes Face ID (Tests nutzen einen Ersatz), echte Zustellung in der Nacht, echte Geräte, Oberfläche auf dem Mac.
- Mac: Geht die App gesperrt in den Hintergrund, schließen offene Eingabefenster; nicht Gesichertes geht dabei verloren.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
