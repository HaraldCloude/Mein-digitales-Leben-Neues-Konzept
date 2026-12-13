# Anforderungen – Phase P1 Anforderungsanalyse

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage ist das Interview mit dem Auftraggeber am 13.12.2026. Es steht nur, was der Auftraggeber gesagt oder ausdrücklich bestätigt hat. Was noch offen ist, steht unter „Offene Punkte“. Details je App gehören in Phase P2 (App-Katalog).

## 1. Ziele

- **Z1** Einheitliche Bedienoberfläche für alle Apps.
- **Z2** „Mein Leben“ (A01) ist die **zentrale App**. Von dort aus werden alle anderen Apps **geöffnet**. Einträge werden in der jeweiligen App selbst angelegt und geändert, nicht in „Mein Leben“.
- **Z3** „Mein Leben“ **zeigt die relevanten Daten aller Apps** an.

Anlass: Heute nutzt der Auftraggeber verschiedene andere Apps und Obsidian. Es stört, dass es keine einheitliche Bedienoberfläche gibt.

## 2. Zielgruppe

- Der Auftraggeber und seine Familie.
- Jedes Familienmitglied hat **nur eigene Daten**. Es werden keine Daten zwischen Familienmitgliedern geteilt.
- Ob die Apps veröffentlicht werden (App Store), ist **offen**.

## 3. Geräte

- iPhone, iPad und Mac sind gleich wichtig. **Alle Apps sollen auf allen drei Geräten funktionieren.**
- Die **eigenen Daten** einer Person sollen auf iPhone, iPad und Mac **gleich** sein (Abgleich zwischen den eigenen Geräten gewünscht). Der technische Weg ist offen und wird in P5 entschieden (siehe Offene Punkte).

## 4. Nutzungsszenarien

- **S1 Überblick:** Der Auftraggeber öffnet „Mein Leben“ **mehrmals am Tag** und sieht zuerst: **Wetter, Termine, tägliche Aufgaben, Nachrichten**.
- **S2 App öffnen:** Aus „Mein Leben“ wird die passende App geöffnet, um dort etwas einzutragen oder zu ändern.
- **S3 Erinnerung:** Die Apps erinnern per **Mitteilung** auf dem Gerät, z. B. „gießen“.
- **S4 Ohne Internet:** **Wo es ohne Internet geht, soll es auch ohne Internet funktionieren.**
- **S5 Datenübernahme:** Vorhandene Daten aus Obsidian und anderen Apps sollen **teilweise übernommen** werden. Welche, wird je App in P2/P5 geklärt.
- **S6 Datenaustausch zwischen Apps:** Apps geben Informationen untereinander weiter, z. B. Mein Wetter → Mein Garten: Frostwarnungen (Beispiele siehe LifeConnect-Vorgabe).

## 5. Funktionskatalog (Gesamtprojekt)

Gemeinsame Funktionen, umgesetzt als gemeinsame Pakete. Zuständigkeiten laut Auftraggeber:

| Paket | Zuständigkeit |
|---|---|
| LifeDesign | Gemeinsames Erscheinungsbild |
| LifeConnect | Schnittstellen und Datenaustausch zwischen allen 16 Apps sowie zu Apple-Diensten (Kalender, Erinnerungen, Health, Karten, Fotos), Obsidian und externen Diensten (z. B. DWD, Komoot); Berechtigungen; Fehlerbehandlung |
| LifeAI | Zugriff auf KI-Funktionen von Anthropic und/oder OpenAI |
| LifeBackup | Datensicherung und Wiederherstellung |
| LifeNotify | Benachrichtigungen |
| LifeSettings | Einstellungen |
| LifeTime | Zeitverwaltung und Timer |

Die ausführliche LifeConnect-Vorgabe des Auftraggebers steht in `Dokumentation/Konzepte/LifeConnect-Vorgabe.md`. Die genaue Ausgestaltung der Pakete folgt in P6.

## 6. Ausschlüsse

- **Keine Werbung.**

Weiterhin gelten die Projektregeln aus CLAUDE.md (Local First, kein Tracking, kein iCloud und keine Datenweitergabe an KI-Dienste ohne Freigabe).

## 7. Prioritäten und Reihenfolge

1. **„Mein Leben“ (A01) und „Mein Wetter“ (A10)** werden als Erstes gebaut. Sie sind die erste Referenzimplementierung (Entscheidung des Auftraggebers am 13.12.2026, ersetzt „Mein Garten zuerst“).
2. Danach folgt **„Mein Garten“ (A02)**.
3. Die Reihenfolge der übrigen Apps wird in P2 festgelegt.

## 8. Abnahmekriterien (Gesamtprojekt)

Vom Auftraggeber bestätigt:

- **K1** Ich öffne „Mein Leben“ und sehe auf einen Blick meine wichtigsten Daten (Wetter, Termine, tägliche Aufgaben, Nachrichten).
- **K2** Alle Apps sehen gleich aus und bedienen sich gleich.
- **K3** Meine Daten sind auf iPhone, iPad und Mac gleich.
- **K4** Es gibt keine Werbung.

## 9. Offene Punkte (für spätere Phasen)

| Nr. | Punkt | Phase |
|---|---|---|
| O1 | **Gelöst in P5 (D024): private iCloud, anfangs aus.** Weg des Datenabgleichs zwischen den eigenen Geräten (z. B. iCloud, lokales WLAN, Export/Import). Projektregel: iCloud nur mit ausdrücklicher Freigabe; LifeConnect-Vorgabe: „keine automatische Cloud-Synchronisation“. | P5 |
| O2 | Welche Daten aus Obsidian und anderen Apps übernommen werden | P2/P5 |
| O3 | **Gelöst in P5 (D028): nur nach Bestätigung im Einzelfall.** Datenschutz bei LifeAI: welche Daten an Anthropic/OpenAI gehen dürfen; Schlüssel im Apple-Schlüsselbund | P5/P6 |
| O4 | Woher die Termine kommen (z. B. Apple Kalender über LifeConnect) und welche App die „täglichen Aufgaben“ liefert | P2 |
| O5 | Veröffentlichung im App Store ja oder nein | später |
