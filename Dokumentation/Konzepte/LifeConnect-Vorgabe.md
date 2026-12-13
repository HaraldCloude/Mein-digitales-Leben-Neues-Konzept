# LifeConnect – Vorgabe des Auftraggebers (13.12.2026)

Wortgetreu übernommen aus der Nachricht des Auftraggebers im P1-Interview. Grundlage für P6 (Gemeinsame Pakete).
Die Anmerkungen am Ende stammen von Claude.

---

**LifeConnect** ist die gemeinsame Schnittstellen- und Verbindungskomponente des Projekts „Mein digitales Leben“.

Sie soll dafür sorgen, dass die zwölf Apps untereinander Informationen austauschen und externe Apple-Dienste nutzen können, ohne dass jede App eigene Schnittstellen programmieren muss.

## 1. Aufgaben von LifeConnect

| Funktionsbereich   | Aufgabe                                       |
| ------------------ | --------------------------------------------- |
| App-Verbindungen   | Datenaustausch zwischen den zwölf Apps        |
| Apple Kalender     | Termine übernehmen und erstellen              |
| Apple Erinnerungen | Aufgaben übernehmen und erstellen             |
| Apple Health       | Freigegebene Gesundheitsdaten abrufen         |
| Apple Karten       | Standorte und Routen übergeben                |
| Apple Fotos        | Fotos auswählen und übernehmen                |
| Obsidian           | Wissensdokumente importieren und exportieren  |
| Externe Dienste    | Einheitliche Schnittstellen zu Datenanbietern |
| Berechtigungen     | Datenzugriffe kontrollieren                   |
| Fehlerbehandlung   | Verbindungsprobleme erkennen                  |

## 2. Aufbau von LifeConnect

Apps: Mein Garten, Mein Sport, Meine Gesundheit, Meine Reisen, Mein Wetter, Meine Küche, Mein Einkauf, Meine Finanzen, Mein Wissen, Meine Freizeit, Meine Nachrichten, Mein Leben

**LifeConnect** – Gemeinsame Schnittstellen und Datenaustausch
- Kern: Datenübertragung, Berechtigungen, Schnittstellen, App-Navigation, Datenformate, Verbindungsstatus
- Anbindungen: Kalender, Erinnerungen, Health, Karten, Fotos, Obsidian, DWD, Komoot, weitere Dienste

## 3. Praktische Anwendungsbeispiele

| Datenquelle    | Ziel-App         | Übertragene Informationen |
| -------------- | ---------------- | ------------------------- |
| Mein Garten    | Mein Leben       | Heutige Gartenarbeiten    |
| Mein Garten    | Meine Küche      | Geerntetes Gemüse         |
| Mein Wetter    | Mein Garten      | Frostwarnungen            |
| Mein Wetter    | Meine Reisen     | Reisewetter               |
| Meine Küche    | Mein Einkauf     | Fehlende Zutaten          |
| Mein Sport     | Meine Gesundheit | Trainingsdaten            |
| Meine Reisen   | Mein Leben       | Reisetermine              |
| Meine Freizeit | Mein Leben       | Veranstaltungen           |
| Mein Einkauf   | Meine Finanzen   | Einkaufsausgaben          |
| Mein Wissen    | Mein Garten      | Pflanzensteckbriefe       |

## 4. Beispiel: Gemüseernte

- **Mein Garten:** Ernte: 2,5 kg Tomaten
- **LifeConnect:** Prüft und übergibt freigegebene Erntedaten
- **Meine Küche:** Tomaten zum Vorrat hinzufügen
- **Mein Einkauf:** Einkaufsliste bei Bedarf anpassen

## 5. Abgrenzung zu den anderen Life-Paketen

| Paket           | Zuständigkeit                        |
| --------------- | ------------------------------------ |
| LifeDesign      | Gemeinsames Erscheinungsbild         |
| **LifeConnect** | Schnittstellen und Datenaustausch    |
| LifeAI          | Künstliche Intelligenz               |
| LifeBackup      | Datensicherung und Wiederherstellung |
| LifeNotify      | Benachrichtigungen                   |
| LifeSettings    | Einstellungen                        |
| LifeTime        | Zeitverwaltung und Timer             |

## 6. Technische Umsetzung

LifeConnect soll als eigenständiges Swift Package entwickelt werden.

Für den lokalen Datenaustausch zwischen den Apps kommen beispielsweise Apple App Groups infrage. Damit können mehrere Apps desselben Entwicklungsteams auf einen gemeinsamen lokalen Speicherbereich zugreifen.

Dabei gelten weiterhin die Projektgrundsätze:
- Lokale Datenhaltung.
- Keine automatische Cloud-Synchronisation.
- Keine persönlichen Nutzerdaten auf GitHub.
- Kontrollierte Datenfreigaben.
- Eigenständige Nutzbarkeit jeder App.

**LifeConnect ist keine eigenständige sichtbare App, sondern eine technische Grundlage aller sechzehn Apps.** Die genaue technische Umsetzung, die Zuordnung der externen Schnittstellen und die geräteübergreifende Datenübertragung zwischen iPhone, iPad und MacBook müssen noch festgelegt werden. Die oben dargestellten Datenflüsse sind Anwendungsbeispiele.

---

## Anmerkungen von Claude (zu klären)
1. Erledigt (13.12.): Harald bestätigt, LifeConnect gilt für alle 16 Apps.
2. „Keine automatische Cloud-Synchronisation“ und Haralds Wunsch „gleiche Daten auf iPhone, iPad und Mac“: Weg des Abgleichs in P5 festlegen. Erledigt (13.12.): private iCloud, anfangs ausgeschaltet, je App einschaltbar (D024). Die Austauschablage zwischen den Apps selbst bleibt lokal (DATA_MODEL.md).
