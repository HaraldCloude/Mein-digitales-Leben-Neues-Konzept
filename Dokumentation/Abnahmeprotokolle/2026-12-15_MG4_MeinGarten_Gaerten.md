# Abnahmeprotokoll – Mein Garten, Etappe MG4: mehrere Gärten, Beete erweitert

- Datum: 15.12.2026
- Grundlage: Umsetzungsplan (D107), Modulkonzept M02.01 und M02.03, Festlegungen D108
- Status: **zur Abnahme vorgelegt**

## Umfang
- Mehrere Gärten mit Arten, Größe, Standort, Wetterort, Favorit, Duplizieren und Archiv
- Bereiche (24 Arten), auch ineinander; Flächenübersicht mit Warnung bei zu großen Teilen
- Beete mit kombinierbaren Typen, Nutzung, Höhe, Zugang, Vorlagen (23 mitgelieferte und eigene), Favorit und Archiv
- Suche über Gärten, Bereiche und Beete; Filter nach Beettyp
- Arbeiten auch für Garten und Bereich; Frosthinweis nach dem Wetterort des Gartens
- Übernahme vorhandener Beete in „Mein Garten“; Sicherung in Version 3, ältere bleiben lesbar

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 23 von 23 Schritten grün. Mein Garten: 48 Prüfungen auf dem Mac, je 57 auf iPhone- und iPad-Simulator, alle bestanden.
- Übernahme alter Daten: Test mit einem Speicher im Aufbau von MG3. Zusätzlich die neue App über die alte im iPhone-Simulator installiert; die vorhandene Arbeit blieb erhalten (dort gab es kein Beet).
- Bilder vom iPhone angesehen (`Dokumentation/Konzepte/Prototyp/MG4_*.png`). Vom iPad quer ist auf den Bildern der Tests nur der linke Teil zu sehen.

## Hinweise
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- Aus M02.01 und M02.03 bewusst später: Saison, Pflegeziele und Profile (MG9), Fotos (MG5), Beetformen und Pflanzplan (MG10), Mischkultur und Fruchtfolge (MG8), Historie (MG12), Statistik und Export (MG14).
- Frühere Logik-Tests auf dem Mac legten Dateien im Benutzerordner unter `Library/Application Support` an (`EigeneDaten.store`, `Archiv.store`, `Zwischenspeicher.store`). Mein Garten tut das nicht mehr. Die Dateien wurden nicht gelöscht.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
