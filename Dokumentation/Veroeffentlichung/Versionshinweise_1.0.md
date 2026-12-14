# Mein Leben und Mein Wetter – Version 1.0

Erste Version der beiden Referenz-Apps aus „Mein digitales Leben“. Für iPhone, iPad und Mac. Alle Daten bleiben auf dem Gerät.

## Mein Wetter 1.0
- Wetter für deinen Wohnort, weitere Orte und – wenn du es erlaubst – den aktuellen Standort (auf etwa 1 km gerundet, nie gespeichert).
- Aktuelles Wetter, stündlich und 7 Tage. Daten vom Deutschen Wetterdienst über Bright Sky.
- Amtliche Unwetterwarnungen des DWD, schwerste zuerst; auf Wunsch als Mitteilung.
- Ohne Internet: letzter Stand mit „Stand: …“.
- Orte als verschlüsselte Sicherung mit Passwort sichern und wiederherstellen.
- iPad und Mac: Vorhersage neben dem aktuellen Wetter, Warnungen mit Liste und Text nebeneinander, Tastenkürzel ⌘1–⌘4, ⌘, und ⌘R.

## Mein Leben 1.0
- „Heute“ mit Kacheln für Wetter, Termine aus dem Apple Kalender (nur gelesen), Aufgaben und Nachrichten.
- Übersicht aller 16 geplanten Apps; Mein Wetter lässt sich direkt öffnen.
- Einheitliche Einstellungen mit Freigaben, Mitteilungen, Sicherung und „Alle Daten löschen“.
- iPad und Mac: Kacheln in zwei Spalten, Seitenleiste, Tastenkürzel.

## Bekannte Einschränkungen
- Ohne bezahltes Apple-Entwicklerkonto: Die Wetter-Kachel in Mein Leben zeigt einen Hinweis statt des Wetters (Datenaustausch zwischen den Apps braucht „App Groups“), kein iCloud-Abgleich, kein TestFlight.
- Mit kostenlosem Konto aufs eigene Gerät gespielt, laufen die Apps 7 Tage und müssen dann neu aufgespielt werden.
- Warnungen gibt es nur für Orte in Deutschland.

## Geprüft
- Prüfskript am 14.12.2026: alle Builds und Tests grün auf Mac, iPhone- und iPad-Simulator; Release-Bau für iPhone und Mac ohne Fehler und Warnungen.
- Barrierefreiheit, Kontraste, Datenschutz, Startzeit: siehe `Dokumentation/Qualitaet/P13_Pruefbericht.md`.
