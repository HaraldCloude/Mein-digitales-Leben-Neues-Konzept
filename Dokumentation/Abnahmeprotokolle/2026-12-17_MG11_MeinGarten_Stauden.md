# Abnahmeprotokoll – Mein Garten, Etappe MG11: Stauden – Blühkalender, Standort, Gestaltung

- Datum: 17.12.2026
- Grundlage: Umsetzungsplan (D107), Modulkonzept M02.06, Entscheidung D125
- Status: **abgenommen am 17.12.2026**

## Umfang
- „Stauden“ im Bereich „Garten“: Blüte, Standort, Gestaltung
- Blühkalender für alle Pflanzen, einen Garten, ein Beet oder die Bibliothek; Blühlücken von März bis Oktober nur bei genug bekannten Blütezeiten
- Eigene Blühbeobachtungen je Pflanze und Jahr, getrennt vom Steckbrief
- Suche nach Licht, Boden und Blütenfarbe; Hinweise, wenn die Lage eines Beetes nicht zum Licht der Pflanze passt
- Eigene Kombinationen mit Aufgaben, Stückzahl mit sichtbarer Rechnung, Höhen, Farben, Blüte, Winter; 22 Ideen als Suchhilfe; Übernahme auf die Wunschliste nur nach Auswahl
- 24 weitere Stauden, Farne und Gräser (124 Steckbriefe, davon 53 Stauden), Blütenfarbe und Laub aus den freigegebenen Wikipedia-Artikeln
- Sicherung (Datenversion 9, ältere bleiben lesbar) und „Alle Daten löschen“ erweitert

## Prüfungen (tatsächlich ausgeführt)
- 168 Logik-Tests auf dem Mac grün, darunter Daten aus MG10 (nachgebauter alter Stand) und eine Sicherung der Version 8
- Neue Abläufe (6 Tests, mit Apples Prüfung der Bedienungshilfen) auf iPad und iPhone grün, iPhone auch mit sehr großer Schrift
- Beim Ausprobieren gefunden und behoben: Das Blatt „Blüte eintragen“ schloss sich sofort wieder
- `./Scripts/pruefen.sh`: 22 von 23 Schritten grün. Rot: Mein Garten auf dem iPad. Ursache: Der iPad-Test-Simulator stand auf „Apps als Fenster“ statt Vollbild; im kleinen Fenster fehlten Knöpfe, die die Tests suchen. Simulator zurückgestellt
- Danach alle Tests von Mein Garten erneut: iPhone 203 von 203 grün, iPad 201 von 203. Die zwei roten nachgebessert (Stauden-Seite mit kleinem Titel, weil der große auf dem iPad halb unter dem Umschalter lag und Apples Prüfung ihn meldete; Test rollt zur Pflanzenzeile zurück). Diese und alle neuen Abläufe danach auf iPad und iPhone erneut grün
- Die Monatsleiste ist für VoiceOver beschrieben (vorher versteckt)
- Bilder angesehen: `Dokumentation/Konzepte/Prototyp/MG11_Bluehkalender_iPhone.png`, `MG11_Gestaltung_iPhone.png` (Daten erfunden)

## Hinweise
- Stück je m², Geselligkeit, Lebensbereiche und Winterbild liefert die App nicht, weil die freigegebenen Quellen keine enthalten; man kann sie selbst eintragen.
- Die Ideen sind Suchmerkmale mit Texten von Claude, keine geprüften Pflanzenlisten.
- Nicht geprüft: echte Geräte, Oberfläche auf dem Mac.
- Noch nicht enthalten: Übernahme in den Pflanzplan und Varianten (MG13), Vorlagen für Insekten, pflegeleichte Beete und Blattschmuck (keine Quelle), Entwicklung über fünf Jahre, Statistik (MG14).

## Entscheidung
**A, abgenommen** durch den Auftraggeber am 17.12.2026.
