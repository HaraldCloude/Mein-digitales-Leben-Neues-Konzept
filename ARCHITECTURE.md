# Technische Architektur – Phase P7

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), APP_KATALOG.md (P2), NAVIGATION.md (P3), DESIGN.md (P4), DATA_MODEL.md, PRIVACY.md und SECURITY.md (P5), PACKAGES.md (P6) und das P7-Interview am 13.12.2026.

Kennzeichnung: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt. **[Vorschlag]** = von Claude vorgeschlagen, mit der Abnahme am 13.12.2026 bestätigt.

Dieses Dokument enthält keinen Programmcode. Es legt fest, *wie* die Apps technisch aufgebaut werden. Das Xcode-Projekt wird in P8 angelegt, programmiert wird ab P9. Das Testkonzept steht in TESTPLAN.md.

## 1. Werkzeuge und Versionen

| Punkt | Festlegung | Status |
|---|---|---|
| Entwicklungsumgebung | Xcode 27.2 auf dem MacBook des Auftraggebers. Enthält Swift 6.4 und die Systeme 27.2; läuft nur ab macOS Tahoe 26.6 (laut Apple Release Notes). | [bestätigt D007; Inhalt geprüft 13.12.2026] |
| Sprache und Oberfläche | Swift, SwiftUI, SwiftData, Swift Concurrency (async/await), Swift Package Manager | [bestätigt, Projektregel] |
| Älteste unterstützte Version | iOS 26, iPadOS 26, macOS 26 | [bestätigt, 3a] |
| Mac-Version | Echte Mac-App aus demselben SwiftUI-Code (kein „Mac Catalyst“), mit Menüleiste und Tastenkürzeln (NAVIGATION.md) | [bestätigt, 1a] |
| Projektdatei-Format | Neues lesbares Xcode-Format „.xcproj“ (seit Xcode 27.2). Wird in P8 beim Anlegen eingestellt. | [bestätigt, 8a] |
| Fremde Bibliotheken | Keine. Nur Apple-Bordmittel. Ausnahmen nur nach Begründung und Freigabe. | [bestätigt, Projektregel R4] |
| Sprachmodus | Swift 6 mit strenger Prüfung gleichzeitiger Abläufe: Fehler, die sonst nur selten und zufällig auftreten, meldet Xcode schon beim Bauen. | [Vorschlag] |

## 2. Projektaufbau

### 2.1 Ein Arbeitsbereich für alles [bestätigt, 2a]

Im Hauptverzeichnis liegt ein Xcode-Arbeitsbereich (`MeinDigitalesLeben.xcworkspace`). Er öffnet alle Apps und alle Pakete zusammen. Jede App ist darin ein eigenes kleines Projekt; die Pakete sind als lokale Swift Packages eingebunden.

```
MeinDigitalesLeben.xcworkspace       öffnet alles zusammen
Apps/
  A01-MeinLeben/
    MeinLeben.xcodeproj/             Projekt der App (iPhone, iPad, Mac in einem Ziel)
      project.xcproj                 Projektdatei im lesbaren Format (seit Xcode 27.2)
    MeinLeben/                       Programmcode der App (Aufbau siehe 2.2)
    MeinLebenTests/                  Logik-Tests (Swift Testing)
    MeinLebenUITests/                Oberflächen-Tests (XCTest)
  A10-MeinWetter/                    gleicher Aufbau
  …                                  weitere Apps erst, wenn sie gebaut werden (P15)
Packages/
  LifeDesign/                        je Paket ein eigenes Swift Package (PACKAGES.md R1)
    Package.swift
    Sources/LifeDesign/
    Tests/LifeDesignTests/
  LifeConnect/ … LifeTime/           gleicher Aufbau
Tests/                               app-übergreifende Prüfungen (z. B. Datenformate der Austauschablage)
Scripts/                             Hilfsskripte (z. B. Build und Tests von der Kommandozeile, P8)
```

- Ein Projektziel je App für alle drei Geräte (iPhone, iPad, Mac). Unterschiede werden im Code nur dort behandelt, wo es nötig ist (z. B. Menüleiste nur auf dem Mac). [Vorschlag, folgt aus 1a]
- Ordner und Pakete werden erst angelegt, wenn sie gebraucht werden. In P8 entstehen nur Mein Leben, Mein Wetter und die Pakete aus PACKAGES.md Abschnitt 10. [Vorschlag]
- Die App-Kennungen („Bundle-ID“, z. B. `<Präfix>.meinwetter`) brauchen ein Präfix, meist eine umgekehrte Internetadresse. Festgelegt in P8: `io.github.haraldcloude`, z. B. `io.github.haraldcloude.meinwetter` (O22, D047). [bestätigt, P8 2a]

### 2.2 Aufbau innerhalb einer App: MVVM [Vorschlag]

MVVM heißt: Die **Ansicht** (View) zeigt nur an. Das **ViewModel** bereitet die Daten für die Ansicht auf und nimmt Eingaben entgegen. **Dienste** erledigen die eigentliche Arbeit (Wetter laden, speichern). Die **Daten** liegen in SwiftData.

```
MeinWetter/
  App/            Start der App, Zusammenstecken der Dienste, Sprungziele empfangen
  Bereiche/       je Bereich aus NAVIGATION.md ein Ordner:
    Wetter/         Ansicht + ViewModel
    Orte/
    Warnungen/
    Einstellungen/  nutzt den Grundblock aus LifeSettings
  Modelle/        SwiftData-Modelle (DATA_MODEL.md) mit Versionsnummer
  Dienste/        Geschäftslogik der App, z. B. „Wetter für Ort aktualisieren“
  Ressourcen/     Bilder, Farben, Texte
```

| Schicht | Aufgabe | Darf benutzen |
|---|---|---|
| Ansicht (SwiftUI) | Anzeigen, Bedienung, Barrierefreiheit; Bausteine aus LifeDesign | nur ihr ViewModel |
| ViewModel | Zustand der Ansicht („lädt“, „Stand: …“, Hinweis), Eingaben prüfen | Dienste |
| Dienste | Abläufe und Regeln, z. B. „Warnung nur einmal melden“ | Datenzugriff, Pakete (LifeConnect, LifeNotify …) |
| Datenzugriff | Lesen und Schreiben in SwiftData | SwiftData |
| Pakete | Gemeinsame Bausteine (PACKAGES.md) | nur Pakete gemäß PACKAGES.md Abschnitt 2 |

Regeln:
- ViewModels nutzen Apples Beobachtungsfunktion (`@Observable`), damit die Ansicht sich bei Änderungen selbst erneuert. [Vorschlag]
- Jeder Dienst wird über eine **Schnittstellen-Beschreibung** (Swift-Protokoll) angesprochen. So kann ein Test statt des echten Wetterdienstes einen Testdienst mit Testdaten einsetzen, und Bright Sky lässt sich später austauschen (6a). [Vorschlag]
- Die App steckt beim Start alle Dienste zusammen und reicht sie über die SwiftUI-Umgebung an die Bereiche weiter. Keine Hilfsbibliothek dafür. [Vorschlag]
- Fehler werden in den Diensten in wenige verständliche Fälle übersetzt (z. B. „kein Internet“, „Dienst nicht erreichbar“, „Freigabe fehlt“). Die Ansicht zeigt dann einen Hinweis (`LifeNotice`) und, wo vorhanden, den letzten Stand (PACKAGES.md R3). [Vorschlag]
- Alle Texte sind deutsch und liegen gesammelt in Apples Textkatalog (String Catalog), nicht verstreut im Code. [Vorschlag]

### 2.3 Gleichzeitige Abläufe (Swift Concurrency) [Vorschlag]

- Ansichten und ViewModels laufen auf dem Hauptablauf der Oberfläche (Main Actor). Das ist in Apps die Grundeinstellung von Xcode und verhindert Anzeigefehler.
- Laden aus dem Internet und Lesen von Dateien läuft mit `async/await` im Hintergrund, die Oberfläche bleibt bedienbar.
- Daten, die zwischen Abläufen weitergegeben werden (z. B. eine geladene Vorhersage), sind einfache, unveränderliche Werte. Die strenge Prüfung (Abschnitt 1) stellt das sicher.

## 3. Datenhaltung (Umsetzung von DATA_MODEL.md)

| Punkt | Festlegung | Status |
|---|---|---|
| Zwei Speicher je App | **Eigene Daten** (z. B. Orte, Einstellungen) und **Zwischenspeicher** (z. B. Vorhersagen, Warnungen) liegen in zwei getrennten SwiftData-Speichern. | [Vorschlag, folgt aus G5] |
| iCloud-Abgleich | Nur der Speicher „Eigene Daten“ kann abgeglichen werden. Ist der Schalter aus (Standard), ist der Abgleich technisch abgeschaltet (SwiftData: kein CloudKit). Ob das Umschalten sofort oder erst nach einem Neustart der App wirkt, wird in P10 geprüft; die App sagt es dann deutlich. | [bestätigt D024; Umsetzung Vorschlag] |
| iCloud-taugliche Modelle | Apple verlangt für den Abgleich: keine „Einmaligkeits“-Regeln in der Datenbank, Verweise zwischen Daten optional, Standardwerte. Alle Modelle werden von Anfang an so gebaut (G8). | [Vorschlag, laut Apple-Dokumentation geprüft] |
| Versionen und Migration | Jedes Modell startet als Version 1 mit einem Migrationsplan, damit spätere Änderungen vorhandene Daten übernehmen (G9). | [Vorschlag] |
| Schutz auf dem Gerät | Apple-Standardschutz „geschützt bis zur ersten Entsperrung nach dem Neustart“. So kann Mein Wetter im Hintergrund aktualisieren, die Daten sind trotzdem verschlüsselt, solange das Gerät nach einem Neustart noch nicht entsperrt wurde. (Offen aus SECURITY.md.) | [Vorschlag] |
| Zugangsschlüssel | Apple-Schlüsselbund, nur dieses Gerät (SECURITY.md); in der ersten Version noch nicht gebraucht (LifeAI kommt später). | [bestätigt D028] |

### 3.1 Austauschablage (LifeConnect) [Vorschlag]

- Liegt im gemeinsamen Ordner der App-Gruppe (Apple „App Groups“). Braucht das bezahlte Entwicklerkonto (O16).
- Jede App schreibt **eine eigene Datei** mit ihren Meldungen (Tagesaufgaben, Mitteilungen, Wetter-Kurzinfo) im lesbaren Format JSON, mit Versionsnummer. Mein Leben liest alle Dateien. Eine Datei pro App verhindert, dass sich zwei Apps beim Schreiben stören.
- Bewusst **keine** gemeinsame Datenbank: Mehrere Apps gleichzeitig in einer Datenbank sind fehleranfälliger als einzelne Dateien.
- Mein Leben liest die Dateien beim Öffnen und beim Zurückkehren in die App neu.
- Ist die App-Gruppe nicht verfügbar (kein Konto), zeigen die betroffenen Kacheln den Hinweis aus PACKAGES.md 4.3 (D032).

## 4. Sprungziele: Mein Leben öffnet andere Apps (O12) [bestätigt, 4a]

- Jede App bekommt eine **eigene Adresse** (URL-Schema), z. B. `meinwetter://warnungen` oder `meinleben://heute`. Der Teil hinter `://` nennt den Bereich aus NAVIGATION.md. Funktioniert auch ohne bezahltes Entwicklerkonto.
- Die Adressen der ersten Apps [Vorschlag]:

| App | Adresse | Bereiche |
|---|---|---|
| Mein Leben | `meinleben://` | `heute`, `planen`, `apps`, `einstellungen` |
| Mein Wetter | `meinwetter://` | `wetter`, `orte`, `warnungen`, `einstellungen` |
| weitere Apps | `meingarten://` usw. | werden mit der App festgelegt |

- Mein Leben prüft über diese Adressen, welche Apps installiert sind. Das ergibt die „verfügbaren Apps“ auf „Heute“ (D023). Apple verlangt, dass Mein Leben die abgefragten Adressen vorher in seiner Konfiguration auflistet; das geschieht je neuer App. [Vorschlag]
- Auch das Antippen einer Mitteilung (LifeNotify) und einer Meldung aus der Austauschablage führt über diese Adressen zum richtigen Bereich. [Vorschlag, PACKAGES.md 6]
- Unbekannte oder falsche Adressen öffnen einfach den ersten Bereich der App, nie einen Fehler. [Vorschlag]
- Vor der Festlegung in P8 wird geprüft, dass keine bekannte fremde App dieselbe Adresse verwendet. [Vorschlag]

## 5. Wetterdienst Bright Sky (O18)

### 5.1 Ergebnis der Prüfung (13.12.2026)

| Frage | Ergebnis | Quelle |
|---|---|---|
| Kosten, Bedingungen | Kostenlos, „für alle Zwecke“ frei; für die Daten gelten die Nutzungsbedingungen des DWD. | brightsky.dev |
| Lizenz der Daten | DWD-Daten unter Creative Commons BY 4.0: Quellenangabe nötig. Geplant ist „Daten: Deutscher Wetterdienst, über Bright Sky“ (PACKAGES.md 4.2). | DWD-Nutzungsbedingungen (Stand Mai 2024) |
| Betreiber, Verfügbarkeit | Eine Privatperson betreibt den Dienst in ihrer Freizeit (unterstützt durch Spenden und frühere öffentliche Förderung). Keine Verfügbarkeitsgarantie. | brightsky.dev |
| Abrufgrenze | Keine veröffentlichte Grenze gefunden. Die App ruft trotzdem sparsam ab (5.3). | brightsky.dev, Quellcode auf GitHub |
| Abfragen | Wetter (stündlich, auch Vorhersage), aktuelles Wetter, Warnungen. Warnungen gibt es für Koordinaten, für die Nummer eines Warngebiets (Gemeinde) oder für ganz Deutschland. | Quellcode auf GitHub |
| Einschränkung der Prüfung | Der Dienst selbst war aus der Prüfumgebung nicht erreichbar (Netzsperre der Cloud-Umgebung). Geprüft wurden Webseite und Quellcode. Ein echter Abruf folgt im Prototyp (P9). **Erledigt am 13.12.2026 vom MacBook aus: aktuelles Wetter, Stundenwerte für 8 Tage und Warnungen für Berlin abrufbar. Tageswerte liefert der Dienst nicht, die App berechnet sie (D055).** | – |

### 5.2 Anbindung [Vorschlag, auf Grundlage 5a und 6a]

- Mein Wetter spricht nur mit einer Schnittstelle „Wetteranbieter“ in LifeConnect. Bright Sky ist die einzige Umsetzung. Ein anderer Dienst kann später dazukommen, ohne Mein Wetter umzubauen. Kein zweiter Dienst als automatischer Ersatz. [bestätigt, 6a]
- Fällt Bright Sky aus, zeigt Mein Wetter den letzten Stand mit „Stand: …“ und einen Hinweis (D026). [bestätigt, 6a]
- **Warnungen für gespeicherte Orte:** Beim Anlegen eines Ortes wird einmal sein Warngebiet ermittelt und beim Ort gespeichert. Danach geht für Warnungen nur noch die Nummer des Warngebiets hinaus. [bestätigt, 5a] Dafür bekommt der Ort in DATA_MODEL.md das Feld „Warngebiet“.
- **Warnungen am aktuellen Standort:** Der Standort wird nicht gespeichert (D025), also auch nicht sein Warngebiet. Hier gehen wie bisher die auf etwa 1 km gerundeten Koordinaten hinaus. [Vorschlag, folgt aus D025]
- Die 7-Tage-Werte (Höchst- und Tiefstwert, Wettersymbol des Tages) berechnet die App aus den stündlichen Werten, falls der Dienst sie nicht direkt liefert. Wird im Prototyp geprüft. [Vorschlag]

### 5.3 Wann geladen wird [Vorschlag]

- Beim Öffnen von Mein Wetter, wenn der letzte Stand älter als 30 Minuten ist, und beim Herunterziehen der Liste („Aktualisieren“).
- iPhone und iPad: zusätzlich Apples Hintergrundaktualisierung. Wann sie läuft, entscheidet das System; deshalb keine Zeitgarantie für Warnungs-Mitteilungen (D033).
- Mac: aktualisiert, solange die App geöffnet ist.
- Nie mehr als ein Abruf gleichzeitig je Ort.

### 5.4 Schulferien: OpenHolidays API (Mein Leben, ML3, D114)

| Punkt | Ergebnis (geprüft am 15.12.2026) |
|---|---|
| Adresse | `https://openholidaysapi.org/SchoolHolidays`, ohne Schlüssel und Konto, höchstens drei Jahre je Abruf |
| Gesendet wird | Bundesland und Zeitraum; der Anbieter sieht wie bei jedem Abruf die IP-Adresse |
| Lizenz der Daten | ODbL: Quelle und Link zur Lizenz stehen in der App |
| Genauigkeit | Thüringen 2026/27 und 2027/28 stimmt mit der amtlichen Übersicht der Kultusministerkonferenz überein; keine Gewähr des Anbieters |
| Ausfall | Die App zeigt den letzten Stand mit Datum und einen Hinweis |

### 5.5 Polarlicht: NOAA Space Weather Prediction Center (Mein Wetter, W13, D115)

| Punkt | Ergebnis (geprüft am 15.12.2026) |
|---|---|
| Dateien | `noaa-planetary-k-index-forecast.json` (Kp in Schritten von 3 Stunden, etwa 3 Tage voraus, 7 KB) und `ovation_aurora_latest.json` (Karte je Grad für etwa 30 bis 90 Minuten, 920 KB) von `services.swpc.noaa.gov`, ohne Schlüssel |
| Nutzung | Inhalte des US-Wetterdienstes sind laut dessen Hinweisen gemeinfrei, wenn nicht anders angegeben. Die Seiten des SWPC verweisen darauf, nennen selbst aber keine eigene Lizenz. Quelle nennen, kein Logo, keine Nähe zu NOAA andeuten |
| Aussicht je Nacht | Südrand des Polarlichts nach der Faustregel von NOAA: 66° magnetische Breite bei Kp 0, je Kp-Stufe 2° weiter südlich. Magnetische Breite als Dipol-Näherung, örtlich einige Grad ungenau (z. B. Island) |
| Dunkelheit, Wolken | Sonne mindestens 8° unter dem Horizont (eigene Festlegung); ab 60 % Wolken eine Stufe schlechter, ab 85 % „gering“ (eigene Festlegung) |
| Ausfall | Letzter Stand der Sitzung, sonst ein Hinweis in der Kachel; eine veraltete Karte wird nicht gezeigt |

### 5.6 Pflanzen nachschlagen: Wikipedia und Wikidata (Mein Garten, MG5, D117)

| Punkt | Ergebnis (geprüft am 16.12.2026) |
|---|---|
| Ablauf | Suche in der deutschen Wikipedia (bis 8 Treffer), botanischer Name aus Wikidata (P225), danach der Text des gewählten Artikels mit seiner Fassung. Ohne Schlüssel |
| Auswahl | Gezeigt werden nur Artikel mit botanischem Namen oder genau passendem Titel |
| Erkennung | `Angabenleser` auf dem Gerät, ohne KI; dieselbe Erkennung für eingefügten Text und Markdown |
| Lizenz | Wikipedia CC BY-SA 4.0, Wikidata CC0; Link auf die Fassung steht im Steckbrief |
| Ausfall | Hinweis; alle Angaben lassen sich von Hand eintragen. Wikipedia begrenzt sehr schnelle Abrufe |

### 5.7 Pflanzen per Foto bestimmen: Pl@ntNet (Mein Garten, MG6, D118)

| Punkt | Ergebnis (geprüft am 16.12.2026, Anleitung auf my.plantnet.org) |
|---|---|
| Abruf | `POST https://my-api.plantnet.org/v2/identify/all`, 1 bis 5 JPEG derselben Pflanze, Sprache `de`, 5 Vorschläge. Den Schlüssel nimmt der Dienst nur in der Adresse an; die App schreibt diese Adresse nirgends auf und nutzt eine Sitzung ohne Zwischenspeicher |
| Schlüssel | Eigenes kostenloses Konto des Nutzers, Schlüssel im Apple-Schlüsselbund (`Schluesselfach` in LifeAI). Im Konto muss „expose my API key“ ausgeschaltet bleiben, sonst nimmt der Dienst Anfragen aus Apps nicht an |
| Kosten | Kostenlos bis 500 Bestimmungen am Tag, Rückstellung um Mitternacht Weltzeit. Der vorgegebene Hinweissatz auf Pl@ntNet steht in den Einstellungen unter „Über die App“ |
| Fehler | 401/403 Schlüssel abgelehnt, 404 keine Pflanze erkannt, 429 Tageslimit; jeweils eigene deutsche Meldung, die Fotos bleiben stehen |
| Offen | Die Anleitung sagt nichts Ausdrückliches zu Apps auf dem Telefon. Eine echte Bestimmung ist noch nicht gelaufen, dafür ist ein Schlüssel nötig |

## 6. Plattformen

| Thema | iPhone | iPad | Mac |
|---|---|---|---|
| Navigation | Tab-Leiste | Seitenleiste | Seitenleiste + Menüleiste, Tastenkürzel (D016) |
| Hintergrundaktualisierung | Apple-Hintergrundaufgaben | wie iPhone | nur bei geöffneter App |
| Standort, Kalender, Mitteilungen | System-Freigaben | wie iPhone | System-Freigaben; zusätzlich „App Sandbox“ mit genau den nötigen Berechtigungen (Internet, Standort, Kalender, selbst gewählte Dateien) |

[Vorschlag; Navigation bestätigt D016]

## 7. Protokolle und Fehlermeldungen [Vorschlag]

- Technische Protokolle nur mit Apples eingebautem Protokollsystem, nur auf dem Gerät. Persönliche Daten (Orte, Koordinaten, Termine) werden darin ausgeblendet.
- Keine Absturzberichte oder Analysen an Dritte (PRIVACY.md).

## 8. Entscheidungen dieser Phase

D037–D045 in DECISIONS.md.

## 9. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O12 | **Gelöst in P7: eigene App-Adressen (URL-Schema), D041.** | P7 |
| O18 | **Gelöst in P7: Bright Sky geprüft (5.1), Anbindung festgelegt (D042, D043).** Echter Abruf im Prototyp. | P7 / P9 |
| O16 | Kostenpflichtiges Apple-Entwicklerkonto (App Groups, iCloud). **P8: jetzt nicht kaufen, kostenloses Konto reicht für P8/P9; rechtzeitig vorher erneut fragen (D046).** | spätestens vor der Austauschablage |
| O22 | **Gelöst in P8: Präfix `io.github.haraldcloude` (D047).** Entwickler-Team bleibt leer, bis ein Konto da ist. | P8 |
| O19 | Wetterdienst für Orte im Ausland | vor A08 |
