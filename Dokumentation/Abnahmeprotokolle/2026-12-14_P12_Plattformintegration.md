# Abnahme: Phase P12 Plattformintegration

- Datum: 14.12.2026
- Entscheidung: A – Phase abgenommen (eine Abnahme am Ende, D076). Die als Vorschlag markierten Punkte (D077–D082) gelten mit der Abnahme als bestätigt.
- Ergebnis Mein Leben: „Heute“ zeigt die Kacheln ab 700 Punkten Breite in zwei Spalten, Bereich „Apps“ mit größeren Symbolen, Seitenleiste auf dem iPad. Neues Home-Bildschirm-Symbol (aufgehende Sonne auf Indigo).
- Ergebnis Mein Wetter: links aktuelles Wetter, Warnung und stündlich, rechts die 7 Tage. Warnungen mit Liste links und Text rechts. Neues Home-Bildschirm-Symbol (Sonne und Wolke auf Blau).
- Beide Apps: Menü „Darstellung“ mit ⌘1–⌘4 für die Bereiche, ⌘, für „Einstellungen“, ⌘R für sofortiges Aktualisieren (Mac und iPad mit Tastatur).
- Prüfung: `./Scripts/pruefen.sh` auf dem MacBook am 14.12.2026 – 18 von 18 Schritten grün, neu mit dem iPad-Simulator (iPad Pro 11 Zoll, iOS 27.2). Pakete 44 Tests; Mein Wetter 32 Logik- und 3 Oberflächen-Tests; Mein Leben 5 Logik- und 4 Oberflächen-Tests. Die neuen Tests prüfen Tastenkürzel und zwei Spalten auf dem iPad.
- Mac: Beide Apps bauen ohne Fehler und Warnungen, die Logik-Tests laufen auf dem Mac grün. Die Oberflächen-Tests auf dem Mac (Wahl 3a) liefen am 14.12.2026 nicht durch: Die Erlaubnis „Bedienungshilfen“ ist erteilt, aber die Tests finden das App-Fenster auf diesem Rechner mit drei Bildschirmen nicht zuverlässig (auch nicht mit ausgeschaltetem Stage Manager). Das liegt am Test-Aufbau, nicht an den Apps; als offene Aufgabe notiert.
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/P12_*.png` (iPad).
- Wichtige Entscheidungen: D076–D082.
- Offen: Mac-Oberflächentests zuverlässig machen; Sichtprüfung auf dem eigenen iPad/Mac; O16 (bezahltes Konto), O19, O20, O21.
- Nächster Schritt nach Abnahme: P13 (beginnt erst nach ausdrücklicher Freigabe).
