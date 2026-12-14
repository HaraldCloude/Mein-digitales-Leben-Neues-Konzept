# Prüfbericht Phase P13 – Qualitätssicherung

Stand: 14.12.2026. Geprüft: Mein Leben (A01) und Mein Wetter (A10) auf dem MacBook (Xcode 27.2, iOS 27.2-Simulator).

## 1. Barrierefreiheit
- **Automatische Prüfung** (Apple, `performAccessibilityAudit`) in beiden Apps für alle Bereiche als Oberflächen-Test `testBarrierefreiheitAllerBereiche`, auf iPhone und iPad im Prüfskript.
- **Gefunden und behoben:** Nicht gebaute Apps im Bereich „Apps“ waren insgesamt blass, die Schrift zu schwach (Kontrast) und bei großer Schrift abgeschnitten. Jetzt ist nur die Symbolfläche blass und grau, die Schrift bleibt voll lesbar und bricht um.
- **Harte Fehler im Test:** fehlende Beschriftung, zu kleine Tippfläche, falsche Rolle, fehlende Beschreibung. Ergebnis: keine.
- **Nur als Hinweis** (D083): Kontrast, „abgeschnitten“ und „Dynamic Type“ melden in der automatischen Prüfung vor allem Text unter der durchscheinenden Tab-/Navigationsleiste und Apples eigene Systemfarben. Diese Punkte sind deshalb von Hand (Abschnitt 2) und rechnerisch (Abschnitt 3) geprüft.
- **Offen von Hand:** VoiceOver einmal am eigenen iPhone ausprobieren.

## 2. Sehr große Schrift und Dunkelmodus
- Größte Schrift („Bedienungshilfen XXXL“) und Dunkelmodus auf dem iPhone-Simulator angesehen: Nichts wird abgeschnitten, Texte brechen um, Karten wachsen mit. Bildschirmfotos `Dokumentation/Konzepte/Prototyp/P13_*.png`.
- Die Beschriftungen der Tab-Leiste wachsen nicht mit (Verhalten des Systems).

## 3. Kontraste der Erkennungsfarben (O15)
Gemessen nach WCAG 2.2 gegen die Kartenfläche (Hell #F2F2F7, Dunkel #1C1C1E), Systemfarben von macOS 27:

| Farbe | Hell | Dunkel |
|---|---|---|
| Indigo (Mein Leben) | 4,6 | 4,8 |
| Blau (Mein Wetter) | 3,2 | 5,3 |
| Lila | 3,7 | 4,7 |
| Rot | 3,2 | 5,0 |
| Grün, Mint, Türkis, Cyan, Orange | 1,9–2,1 | 7,6–9,7 |
| Gelb | 1,4 | 12,0 |

- Für Schrift sind 4,5 : 1 nötig. In Hell reichen nur Indigo, im Dunkeln alle.
- **Lösung (D084):** Überschriften der Karten nutzen `lifeLesbar`: Die Erkennungsfarbe wird für Schrift so weit abgedunkelt bzw. aufgehellt, bis 4,5 : 1 erreicht sind. Der Farbton bleibt. Ein Test prüft das für alle 16 Apps in Hell und Dunkel.
- Weiße Symbole auf farbiger App-Fläche erreichen bei hellen Farben weniger als 3 : 1. Das Symbol ist Schmuck, der Name steht immer darunter als Text; deshalb unverändert.
- „Erhöhter Kontrast“ macht die Systemfarben dunkler; `lifeLesbar` dunkelt dann höchstens weniger ab. Am Gerät noch nicht angesehen.

## 4. Datenschutz und Sicherheit
Abgeglichen mit PRIVACY.md und SECURITY.md:
- Ins Internet geht nur der Abruf bei Bright Sky (einzige Stelle mit `URLSession`: `BrightSkyAnbieter`). Koordinaten werden vor dem Abruf auf zwei Nachkommastellen (etwa 1 km) gerundet, auch die gespeicherter Orte (strenger als PRIVACY.md 1 verlangt). Warnungen gespeicherter Orte über die Warngebiets-Nummer.
- Ortssuche über Apple Karten (nur der eingegebene Name).
- Kein Tracking, keine Analyse, keine Protokolle mit persönlichen Daten (kein `print`/`Logger` in den Apps und Paketen).
- Speicher: SwiftData lokal, ausdrücklich ohne CloudKit (`cloudKitDatabase: .none`). Standort wird nicht gespeichert.
- Sicherung: verschlüsselt mit Passwort; Tests für falsches Passwort und beschädigte Datei vorhanden (LifeBackup).
- Neu: **Datenschutz-Manifest** `PrivacyInfo.xcprivacy` je App. Beide: kein Tracking, Grund für UserDefaults „CA92.1“ (nur eigene Einstellungen). Mein Wetter gibt zusätzlich „ungefährer Standort, nicht mit der Person verknüpft, nur für die App-Funktion“ an (Abruf bei Bright Sky). Mein Leben gibt keine Daten weiter.
- Neue Tests: Rundung des Standorts (auch für negative Koordinaten), Freigabe-Texte und Systemeinstellungs-Adressen.

## 5. Startzeit
Gemessen mit `XCTApplicationLaunchMetric`, fünf Starts, iPhone 18 Pro Max-Simulator, Debug-Bau:
- Mein Leben: im Mittel 2,42 s (Schwankung 1,0 %)
- Mein Wetter: im Mittel 2,44 s (Schwankung 0,3 %)

Im Simulator mit Debug-Bau und Testhilfe gemessen; auf einem echten iPhone mit fertigem Bau deutlich schneller. Dient als Vergleichswert für spätere Änderungen (Test `testStartzeit`, nur iPhone).

## 6. Testabdeckung
Mit allen Tests auf dem iPhone-Simulator (Anteil ausgeführter Code-Zeilen):
- Mein Leben (App): 83,9 %
- Mein Wetter (App): 91,7 %
- Pakete (nur eigene Tests, ohne die App-Tests): LifeTime 98,6 %, LifeBackup 42,9 %, LifeConnect 55,5 %, LifeNotify 34,4 %, LifeDesign 19,3 %, LifeSettings 1,8 %.
- Die niedrigen Werte der Pakete sind Ansichten (über die Oberflächen-Tests der Apps geprüft) und Anbindungen an Apple-Dienste (Kalender, Standort, Ortssuche, Mitteilungen), die sich nur am Gerät ehrlich prüfen lassen.

## 7. Oberflächen-Tests auf dem Mac
Neuer Versuch (D085): Bei Oberflächen-Tests steht das Fenster jetzt immer 1000 × 720 mittig auf dem Hauptbildschirm (nachgemessen). Die Tests sehen trotzdem nur die Menüleiste, nicht das Fenster. Die Ursache liegt im Zusammenspiel von macOS 27 und der Teststeuerung, nicht in den Apps. Bleibt offen (TASKS.md).
