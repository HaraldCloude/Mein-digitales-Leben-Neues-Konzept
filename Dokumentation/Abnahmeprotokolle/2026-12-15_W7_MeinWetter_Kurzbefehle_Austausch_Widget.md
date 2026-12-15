# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W7: Kurzbefehle, Austausch, Widget

- Datum: 15.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereich 12; Entscheidung D096
- Quellen: keine neue
- Status: **abgenommen** (Entscheidung A von Harald, 15.12.2026)

## Umfang
- Kurzbefehle und Siri: „Wetter jetzt“ und „Wetter morgen“ für den Wohnort, „Muss ich heute gießen?“ für alle Garten-Orte. Sie erscheinen ohne Einrichten in der App „Kurzbefehle“.
- Widget „Wetter am Wohnort“: Ort, Temperatur, Höchst- und Tiefstwert, Warnung, Stand. Größen klein und mittel, auf dem iPhone auch für den Sperrbildschirm. Es lädt nichts selbst, sondern zeigt, was die App zuletzt geladen hat.
- Austauschablage: zusätzlich Gießempfehlung (für Mein Garten), Trainingsfenster der nächsten 3 Tage (für Mein Sport), Wetter des Reiseziels (für Meine Reisen).
- App-Gruppe für Mein Wetter und das Widget eingetragen (iPhone und iPad).

## Prüfungen (tatsächlich ausgeführt)
- LifeConnect: 48 Tests grün (1 neu). Mein Wetter: 3 neue Logik-Tests grün (Antworttexte, Gießantwort, Austausch für Garten, Sport, Reise).
- Build für iPhone-Simulator und Mac erfolgreich, Widget ist in beiden Apps eingebettet.
- Im iPhone-Simulator mit echten Daten: App schreibt `A10.json` mit Wetter und Trainingsfenstern in die App-Gruppe; Widget auf dem Home-Bildschirm zeigt Berlin, 1°, H 9° T 2°; die drei Kurzbefehle erscheinen unter „Mein Wetter“ in der App „Kurzbefehle“.
- `./Scripts/pruefen.sh`: 18 von 18 Schritten grün (erster Lauf).
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/W7_Widget.png`, `W7_Kurzbefehle.png`.

## Hinweise
- Die Kurzbefehle selbst (gesprochene Antwort) wurden nicht über Siri ausgeführt; die Antworttexte sind durch Tests geprüft.
- Auf echten Geräten brauchen App-Gruppe und Widget das Team in Xcode (Harald). Auf dem Mac ist die App-Gruppe noch nicht eingetragen; das Widget zeigt dort einen Hinweis.
- Mein Leben ist noch nicht in der App-Gruppe und liest die Austauschablage daher noch nicht.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
