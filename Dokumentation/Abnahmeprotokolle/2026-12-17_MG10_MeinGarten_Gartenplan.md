# Abnahmeprotokoll – Mein Garten, Etappe MG10: Gartenplan und Pflanzplan

- Datum: 17.12.2026
- Grundlage: Umsetzungsplan (D107), Modulkonzepte M02.02 und M02.03, Entscheidung D124
- Status: **abgenommen am 17.12.2026**

## Umfang
- Gartenplan je Garten: maßstäblich, Zoom, Maßstabsleiste, Nordpfeil, Raster mit Einrasten
- 64 Objekte als fertige Form oder selbst gezeichnet; verschieben, drehen, duplizieren, sperren, rückgängig machen
- 14 Ebenen und eigene Ebenen, Liste aller Objekte, Abstand messen, Flächenübersicht mit Abweichungen
- Pflanzplan je Beet und Jahr: einzeln oder in Reihen, freie Plätze, Hinweise auf zu enge Stellen und auf Nachbarn
- Sicherung (Datenversion 8, ältere bleiben lesbar), „Alle Daten löschen“, Duplizieren und Umziehen erweitert

## Prüfungen (tatsächlich ausgeführt)
- `./Scripts/pruefen.sh`: 22 von 23 Schritten grün, darunter alle drei Schritte von Mein Garten (Mac 155 Tests, iPhone und iPad je 204). Rot: ein Test in Mein Leben auf dem iPhone (`testProfileUndKartenAnpassen`, Karte mit dem Finger umsortieren). MG10 hat an Mein Leben und den gemeinsamen Paketen nichts geändert. Alle Tests von Mein Leben auf dem iPhone danach einzeln wiederholt: grün. Ursache nicht geklärt, vermutlich das simulierte Ziehen
- 155 Logik-Tests, darunter Daten und Sicherungen aus MG9 (nachgebauter alter Stand)
- Neue Abläufe auf iPhone und iPad im Simulator, auch Ziehen mit dem Finger, dazu Apples Prüfung der Bedienungshilfen; iPhone mit sehr großer Schrift
- Bilder angesehen: `Dokumentation/Konzepte/Prototyp/MG10_Gartenplan_iPhone.png`, `MG10_Pflanzplan_iPhone.png` (Daten erfunden)

## Hinweise
- Der Plan ist keine amtliche Vermessung. Startmaße der Objekte und der Randabstand von 15 cm sind Vorschläge von Claude.
- Pflanzabstände liefert die App nicht, weil die freigegebenen Quellen keine enthalten.
- Bekannter Fehler, älter als MG10 und in allen drei Apps: Nach dem Rollen öffnet ein Tipp auf die Beschriftung eines Eingabefelds die Eingabe nicht immer; ein Tipp auf das Feld selbst schon, unmittelbar nach dem Rollen im Test manchmal erst beim zweiten Mal. Als eigene Aufgabe in TASKS.md.
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac, Zoomen mit zwei Fingern (nur die Berechnung und die Knöpfe).
- Noch nicht enthalten: Objekte gruppieren, Deckkraft je Ebene, eigene Objektvorlagen, Saatband, Übernahme in den Anbauplan; Sonne und Schatten, Varianten, Einlesen und Ausgeben kommen mit MG13.

## Entscheidung
**A, abgenommen** durch den Auftraggeber am 17.12.2026.
