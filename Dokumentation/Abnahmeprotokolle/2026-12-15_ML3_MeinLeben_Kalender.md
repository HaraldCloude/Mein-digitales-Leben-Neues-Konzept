# Abnahmeprotokoll – Mein Leben, Etappe ML3: Kalender

- Datum: 15.12.2026
- Grundlage: Gesamtplan (D109, D110), Modulkonzept M01.04, Festlegungen D114
- Status: **abgenommen am 15.12.2026**

## Umfang
- „Planen“ lässt sich auf den Kalender umschalten: Monat (Start), Woche, Tag und Liste, mit Kalenderwochen
- Eigene Termine, auch ganztägig, mehrtägig und als Serie; bei Serien nur diesen, diesen und alle folgenden oder die ganze Serie ändern und löschen
- Termine aus dem Apple Kalender, nur gelesen; einzelne Kalender ausblendbar
- Fällige Aufgaben, Feiertage für Deutschland und Thüringen (auf dem Gerät berechnet)
- Schulferien für bis zu drei Bundesländer, anfangs aus, von der OpenHolidays API (ODbL, Quelle in der App genannt)
- „Termine“ auf „Heute“ zeigt auch eigene Termine und Feiertage
- Sicherung und „Alle Daten löschen“ umfassen die eigenen Termine

## Prüfungen (tatsächlich ausgeführt)
- Erster Lauf von `./Scripts/pruefen.sh`: 20 von 23 Schritten grün. Während des Laufs wurde Xcode auf 27.3 aktualisiert, dadurch starteten die Tests von Mein Wetter auf iPhone und iPad nicht. Auf dem iPad fand ein älterer Test den Knopf für die Sicherung nicht, weil er jetzt unter den Kalender-Einstellungen steht. Der Test wurde angepasst, die App nicht.
- Zweiter, vollständiger Lauf mit Xcode 27.3: **23 von 23 Schritten grün**.
- Neu geprüft: Feiertage, Serien und Ausnahmen, Monatsraster, Sicherung hin und zurück, Sicherung und Speicher aus ML2 weiter lesbar, Bedienung von Anfang bis Ende.
- Schulferien einmal echt abgerufen. Thüringen 2026/27 und 2027/28 stimmt mit der amtlichen Übersicht der Kultusministerkonferenz überein; andere Länder wurden nicht verglichen.
- Bilder von iPhone und iPad angesehen (`Dokumentation/Konzepte/Prototyp/ML3_Kalender_iPhone.png`, `ML3_Woche_iPad.png`).

## Hinweise
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, ein echter Apple Kalender. Die Termine im Test sind erfunden.
- Mit sehr großer Schrift wurden Monat, Woche, Liste, Formular und Terminseite nur von Hand angesehen.
- Noch nicht enthalten: Erinnerungen (ML5), Jahresansicht, Wegezeiten, Import und Export, Terminvorschläge.

## Entscheidung
**A, abgenommen** durch den Auftraggeber am 15.12.2026.
