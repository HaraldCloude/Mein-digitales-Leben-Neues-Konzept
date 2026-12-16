# Abnahmeprotokoll – Mein Garten, Etappe MG6: Pflanzen per Foto bestimmen

- Datum: 16.12.2026
- Grundlage: Umsetzungsplan (D107), Konzept Abschnitt 9, Entscheidung D118
- Status: **gebaut, Abnahme offen**

## Umfang
- Bis zu 5 Fotos derselben Pflanze aufnehmen (iPhone, iPad) oder auswählen
- Anzeige, was an Pl@ntNet geht; gesendet wird erst auf Knopfdruck, verkleinert und ohne Aufnahmeort
- Vorschläge mit Wahrscheinlichkeit; in den Garten, auf die Wunschliste oder als Steckbrief übernehmen
- Hinweis auf mögliche Fehler und „nichts essen, was nur per Foto bestimmt ist“, dazu die amtliche Giftliste
- Eigener Zugangsschlüssel im Apple-Schlüsselbund, eingeben und entfernen in der App

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 22 von 23 Schritten grün (16.12.2026). Rot: Logik-Tests von Mein Wetter auf dem Mac; die App wurde dort beendet, bevor ein Test anfing, Ursache unbekannt. Derselbe Schritt danach zweimal einzeln wiederholt: beide Male grün.
- Davor ein Lauf mit zwei roten iPad-Schritten. Mein Garten: zwei Tests suchten die Sicherung an der alten Stelle der Einstellungen (Tests berichtigt). Mein Wetter: Der Polarlicht-Test schwankte (Prüfung in zwei Teile getrennt); dabei fielen zwei Stellen auf, die für die Sprachausgabe nicht lesbar waren (Archiv-Überschrift, Luftdruck; App berichtigt).
- Abläufe auf iPhone und iPad im Simulator mit erfundenen Antworten, dazu Apples Prüfung der Bedienungshilfen
- iPhone mit sehr großer Schrift; Bilder angesehen (`Dokumentation/Konzepte/Prototyp/MG6_Bestimmung_iPhone.png`, Pflanze „Musterkresse“ und Bilder erfunden)
- Von Hand im iPhone-Simulator: drei Beispielfotos ausgewählt, bei fünf Fotos ist Schluss; Kamera abgelehnt, Hinweis erscheint
- Schlüsselbund im Simulator: speichern, ersetzen, löschen

## Hinweise
- **Noch keine echte Bestimmung:** Dafür braucht es den Schlüssel des Auftraggebers. Direkt am Dienst geprüft ist nur, dass er einen falschen Schlüssel ablehnt (401).
- Nicht geprüft: echte Geräte, echte Aufnahme mit der Kamera, Oberfläche auf dem Mac.

## Entscheidung
Offen: A (abnehmen), B (ändern), C (mehr Infos), D (unterbrechen), E (zurück zum letzten freigegebenen Stand).
