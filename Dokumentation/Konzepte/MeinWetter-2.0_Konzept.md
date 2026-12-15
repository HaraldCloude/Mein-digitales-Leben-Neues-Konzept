# Konzept „Mein Wetter 2.0“

- Stand: 14.12.2026, abgenommen (Entscheidung A). Etappe W1 umgesetzt, zur Abnahme.
- Auftrag des Auftraggebers: Mein Wetter soll zwölf Funktionsbereiche umfassen (Nachricht vom 14.12.2026).
- Vorgaben („1a, 2a, 3a, 4a“, D089):
  - zuerst das Konzept, danach Bau in Etappen mit je eigener Abnahme;
  - kostenlose Quellen ohne Konto, jede neue Quelle einzeln freigeben;
  - der KI-Assistent kommt als letzte Etappe;
  - Mein Wetter 2.0 kommt vor Mein Garten.
- Grundsätze bleiben: Local First, keine Cloud, kein Tracking, Koordinaten nur auf etwa 1 km gerundet (D044), jede Abfrage nach außen steht in PRIVACY.md.

Markierungen: **[vorhanden]** gibt es schon in 1.0 · **[neu]** · **[Frage]** braucht deine Entscheidung · **[geprüft]** Quelle im Netz nachgelesen am 14.12.2026 · **[Annahme]** noch nicht geprüft.

## 1. Überblick: zwölf Bereiche

| Nr. | Bereich | Stand 1.0 | Datenquelle | Neue Abfrage nach außen | Aufwand |
|---|---|---|---|---|---|
| 1 | Wetterdashboard und Standortverwaltung | teilweise | wie bisher | nein | klein |
| 2 | Aktuelles Wetter und Vorhersagen | vorhanden | Bright Sky (DWD) | nein | klein |
| 3 | Wetterkarten und Modellvergleich | neu | Bright Sky Radar, DWD-Karten, Open-Meteo | ja | groß |
| 4 | Wetterwarnungen | vorhanden | Bright Sky (DWD) | nein | klein |
| 5 | Gartenwetter und Bewässerung | neu | Vorhersage, dazu Verdunstung von Open-Meteo | ja (Verdunstung) | mittel |
| 6 | Reisewetter und Routenwetter | neu | Vorhersage, Route über Apple Karten | ja (Apple) | mittel bis groß |
| 7 | Sportwetter und Trainingszeitfenster | neu | Vorhersage | nein | mittel |
| 8 | Astronomie und Umwelt | neu | eigene Berechnung, DWD-Pollenflug, Open-Meteo Luftqualität | ja | mittel |
| 9 | Wetterarchiv und Statistik | neu | eigene Aufzeichnung, Bright Sky Messwerte | nein | mittel |
| 10 | KI-Wetterassistent | neu | KI direkt auf dem Gerät oder ein Online-Dienst | je nach Wahl | groß |
| 11 | Datensicherung und Export | teilweise | lokal | nein | klein |
| 12 | App-übergreifende Schnittstellen | Kern vorhanden | LifeConnect, Kurzbefehle | nein | mittel |

## 2. Die Bereiche im Einzelnen

### 1 Wetterdashboard und Standortverwaltung
- **[vorhanden]** Orte anlegen, sortieren und löschen; Wohnort; aktueller Standort; Sicherung.
- **[neu]** Startseite als Übersicht aus Kacheln:
  - Jetzt mit Regen in der nächsten Stunde;
  - Warnungen;
  - Garten heute;
  - bestes Trainingsfenster;
  - Sonne und Mond;
  - Pollen.
- **[neu]** Welche Kacheln du siehst und in welcher Reihenfolge, legst du selbst fest. Die gewählten Kacheln bleiben gespeichert.
- **[neu]** Je Ort ein Symbol oder eine Rolle, etwa Zuhause, Garten oder Ferienhaus. Die Rolle steuert, was angezeigt wird: beim Garten-Ort zum Beispiel Gartenwetter.

### 2 Aktuelles Wetter und Vorhersagen
- **[vorhanden]** Jetzt, stündlich, 7 Tage.
- **[neu]** Mehr Werte aus Bright Sky, ohne neue Quelle:
  - Böen, Windrichtung;
  - Luftfeuchte und Taupunkt;
  - Luftdruck mit Tendenz;
  - Sicht, Wolken, Sonnenstunden.
- **[neu]** Diagramme mit Swift Charts für Temperatur, Regen und Wind im Verlauf.
- **[neu]** „Gefühlte Temperatur“ wird nach einer anerkannten Formel aus Wind und Feuchte berechnet.

### 3 Wetterkarten und Modellvergleich
- **Niederschlagsradar** **[geprüft]**:
  - Bright Sky bietet `/radar` mit DWD-Radardaten: Raster 1 km, alle 5 Minuten, Abfrage um eine Koordinate.
  - Die App zeichnet daraus selbst eine Karte, die abspielbar ist, über Apple Karten (MapKit).
  - Quelle: https://github.com/jdemaeyer/brightsky/issues/144
- **Weitere Karten** **[geprüft, Nutzungsbedingungen noch zu lesen]**:
  - Der DWD stellt Kartenebenen als WMS-Dienst bereit (https://maps.dwd.de/geoserver/dwd/wms), zum Beispiel Warngebiete.
  - Bedingungen gelesen am 14.12.2026 (https://www.dwd.de/copyright, https://www.dwd.de/DE/service/rechtliche_hinweise/vorlagen_quellenangabe.html): frei zugängliche Geodaten und Geodatendienste des DWD unter CC BY 4.0 mit Quellenvermerk „Quelle: Deutscher Wetterdienst“ direkt bei der Information; bei bildlicher Darstellung von Rasterdaten „Datenbasis: Deutscher Wetterdienst, Rasterdaten bildlich wiedergegeben“. Keine Einschränkung auf nicht-kommerzielle Nutzung genannt. Eigene Bedingungen oder Abrufgrenzen für maps.dwd.de nicht gefunden.
- **Modellvergleich** **[geprüft]**:
  - Open-Meteo liefert Vorhersagen verschiedener Wettermodelle, darunter ICON vom DWD und GFS aus den USA, nebeneinander.
  - Die freie Nutzung ist nur nicht-kommerziell erlaubt (unter 10.000 Abrufe am Tag) und verlangt eine Quellenangabe. Die Daten stehen unter CC BY 4.0. Quelle: https://open-meteo.com/en/terms
  - Für eine private App ohne Werbung und ohne Abo passt das.
  - **[Annahme]** Welche Modelle genau abrufbar sind, etwa ECMWF, prüfe ich vor dem Bau.
- Anzeige: Temperatur- und Regenkurven der Modelle übereinander. Je weiter die Kurven auseinanderliegen, desto unsicherer ist die Vorhersage.

### 4 Wetterwarnungen
- **[vorhanden]** Amtliche DWD-Warnungen, schwerste zuerst, Mitteilungen.
- **[neu]** Warnungen auf der Karte, als Warngebiete aus dem DWD-Kartendienst.
- **[neu]** Verlauf der Warnungen der letzten Tage, lokal gespeichert.
- **[neu]** Eigene Schwellen, zum Beispiel Mitteilung bei Frost unter −2 °C für den Garten-Ort. Diese Mitteilungen beruhen auf der Vorhersage und sind keine amtliche Warnung. Das wird deutlich gekennzeichnet.

### 5 Gartenwetter und Bewässerung
- **[neu]** Tageskarte „Garten heute“:
  - Frostgefahr in der Nacht;
  - Regenmenge;
  - Wind;
  - Bodenfrost (Annahme: aus Temperatur und Taupunkt geschätzt).
- **[neu]** Bewässerungs-Empfehlung als einfache Wasserbilanz: Regen der letzten 3 Tage und Regen der nächsten 2 Tage gegen die Verdunstung.
  - Die Verdunstung, fachlich ET₀, liefert Bright Sky nicht. Open-Meteo bietet sie an **[Annahme, vor dem Bau prüfen]**.
- **[neu]** Später nutzt Mein Garten diese Werte über LifeConnect: Mein Wetter stellt bereit, Mein Garten zeigt an (D089, 4a).
- **[Frage G1]** Reicht eine allgemeine Empfehlung („heute gießen: ja, etwa 10 l/m²“), oder soll sie nach Beet, Pflanze oder Boden unterscheiden? Das Zweite gehört eher in Mein Garten.

### 6 Reisewetter und Routenwetter
- **[neu] Reisewetter:**
  - Für einen Reiseort und einen Zeitraum zeigt die App die Vorhersage, so weit sie reicht.
  - Danach kommen Durchschnittswerte aus dem Archiv (Bereich 9) bzw. Klimawerte.
  - Orte außerhalb Deutschlands brauchen eine weltweite Quelle, Open-Meteo (O19).
- **[neu] Routenwetter:**
  - Start, Ziel und Abfahrtszeit eingeben.
  - Apple Karten berechnet die Route, ohne Konto.
  - Die App zeigt das Wetter an Punkten entlang der Strecke zur jeweils erwarteten Ankunftszeit.
  - Start und Ziel gehen dabei an Apple.
- Später übernimmt Meine Reisen die Reiseziele über LifeConnect.
- **[Frage R1]** Nur Auto, oder auch Fahrrad und zu Fuß?

### 7 Sportwetter und Trainingszeitfenster
- **[neu]** Für eine gewählte Sportart sucht die App die besten Stunden der nächsten Tage. Kriterien sind Regen, Wind, Temperatur, UV und Dunkelheit.
- **[neu]** Je Sportart gibt es Grenzwerte, die du ändern kannst, zum Beispiel Radfahren mit Wind höchstens 30 km/h.
- Später nutzt Mein Sport dieselben Fenster.
- **[Frage S1]** Welche Sportarten brauchst du?

### 8 Astronomie und Umwelt
- **[neu] Sonne und Mond:**
  - Auf- und Untergang, Dämmerung, Tageslänge, Mondphase.
  - Wird auf dem Gerät berechnet, ohne Abfrage nach außen.
- **[neu] Pollenflug** **[geprüft]**:
  - Pollenflug-Gefahrenindex des DWD für heute, morgen und übermorgen, nach Region, für 8 Pollenarten.
  - Die Datei gilt für ganz Deutschland, deshalb geht keine Koordinate nach außen.
  - Quelle: https://opendata.dwd.de/climate_environment/health/alerts/s31fg.json
- **[neu] Luftqualität** **[geprüft]**:
  - Open-Meteo (Daten von CAMS/Copernicus) für Feinstaub, Ozon und Stickstoffdioxid, dazu Pollen für Europa, 5 Tage im Voraus.
  - Verlangt eine Quellenangabe. Quelle: https://open-meteo.com/en/docs/air-quality-api
- **[neu]** UV-Index: **[Annahme]** über Open-Meteo, Quelle vor dem Bau prüfen.

### 9 Wetterarchiv und Statistik
- **[neu] Eigenes Archiv:**
  - Die App speichert täglich die gemessenen Tageswerte deiner Orte lokal: Höchst- und Tiefstwert, Regen, Sonne.
  - Kein Abgleich, nur auf dem Gerät.
- **[neu] Vergangenheit nachladen:**
  - Bright Sky liefert auch Messwerte der DWD-Stationen für vergangene Tage.
  - Damit füllt sich das Archiv auch rückwirkend, wie weit zurück, prüfe ich **[Annahme]**.
- **[neu] Statistik:**
  - Monats- und Jahresübersicht, Vergleich mit dem Vorjahr.
  - Frosttage, Sommertage, Regensumme, längste Trockenphase.

### 10 KI-Wetterassistent
- **[neu]** Fragen in normaler Sprache, zum Beispiel: „Kann ich morgen Rasen mähen?“, „Wann regnet es am Wochenende in Musterstadt?“
- Der Assistent antwortet nur aus den Daten, die die App schon hat. Er erfindet keine Werte.
- Zwei Wege:
  - **KI direkt auf dem Gerät:** Apple Intelligence mit dem Framework „Foundation Models“ **[Annahme, vor dem Bau prüfen]**. Kostenlos, ohne Zugangsschlüssel, keine Daten verlassen das Gerät. Braucht ein Gerät mit Apple Intelligence.
  - **Online-Dienst** wie Claude: Er braucht einen Zugangsschlüssel und kostet je Anfrage, und die Frage samt Wetterdaten geht an den Anbieter. Nach den Vorgaben ist das nur nach Bestätigung im Einzelfall erlaubt.
- **[Frage K1]** Welcher Weg? Empfehlung: KI auf dem Gerät. Das wird als letzte Etappe entschieden.

### 11 Datensicherung und Export
- **[vorhanden]** Verschlüsselte Sicherung der Orte mit Passwort.
- **[neu]** Die Sicherung umfasst dann auch die neuen Einstellungen: Kacheln, Sportarten, Schwellen und das Archiv.
- **[neu]** Export:
  - Archiv und Statistik als CSV-Datei, für Numbers und Excel;
  - Orte als JSON;
  - über „Teilen“ in die Dateien-App oder per AirDrop.
  - Der Export ist unverschlüsselt. Die App weist darauf hin.

### 12 App-übergreifende Schnittstellen
- **[vorhanden]** LifeConnect-Kern: Mein Wetter stellt Wetter und Warnungen bereit. Mein Leben liest sie, sobald das bezahlte Konto da ist (App Groups, O16).
- **[neu]** Neue Inhalte in der Austauschablage:
  - Gartenwetter für Mein Garten;
  - Trainingsfenster für Mein Sport;
  - Reisewetter für Meine Reisen.
- **[neu]** Kurzbefehle und Siri (App Intents), zum Beispiel „Wie wird das Wetter morgen?“ oder „Muss ich heute gießen?“. Das geht auch mit dem kostenlosen Konto **[umgesetzt in W7, 15.12.2026; braucht keine App-Gruppe]**.
- **[neu]** Widgets für den Home-Bildschirm. Sie brauchen für gemeinsame Daten ebenfalls App Groups, also das bezahlte Konto. Bis dahin kommen sie zurückgestellt auf die Liste.

## 3. Datenschutz: neue Wege nach außen

| Quelle | Was geht hinaus | Wofür | Freigabe |
|---|---|---|---|
| Bright Sky Radar | gerundete Koordinate | Radarkarte | einzeln freigeben |
| DWD-Kartendienst | Kartenausschnitt, keine Koordinate des Nutzers | Warnkarte | einzeln freigeben |
| DWD-Pollenflug | nichts Persönliches (Datei für ganz Deutschland) | Pollen | einzeln freigeben |
| Open-Meteo | gerundete Koordinate | Modelle, Luftqualität, Verdunstung, Orte im Ausland | einzeln freigeben |
| Apple Karten | Start und Ziel einer Route | Routenwetter | einzeln freigeben |
| KI-Online-Dienst (Anthropic oder OpenAI) | Frage, Ortsname und Wetterdaten | Wetter-Assistent | freigegeben 15.12.2026; Bestätigung je Anfrage |

Jede Quelle lässt sich in den Einstellungen abschalten. Ist sie aus, fehlt nur der zugehörige Bereich, alles andere läuft weiter.

## 4. Vorschlag für die Etappen

Jede Etappe endet mit Prüfskript, Tests, Dokumentation und deiner Abnahme (A–E).

| Etappe | Inhalt | Neue Quelle |
|---|---|---|
| W1 | Dashboard mit Kacheln, mehr Werte, Diagramme (Bereiche 1, 2) | keine |
| W2 | Sonne und Mond, Pollen, Luftqualität und UV (Bereich 8) | DWD-Pollen, Open-Meteo |
| W3 | Gartenwetter, Sportfenster, eigene Schwellen (Bereiche 5, 7, Teil von 4) | Open-Meteo (Verdunstung) |
| W4 | Archiv und Statistik, Export (Bereiche 9, 11) | keine |
| W5 | Radar- und Warnkarte, Modellvergleich (Bereiche 3, 4) | Bright Sky Radar, DWD-Karten |
| W6 | Reise- und Routenwetter, Orte weltweit (Bereich 6, O19) | Apple Karten |
| W7 | Kurzbefehle, LifeConnect-Inhalte, Widgets sobald möglich (Bereich 12) | keine |
| W8 | KI-Wetterassistent (Bereich 10) | je nach K1 |

Die Reihenfolge geht vom Einfachen und Nützlichen zum Aufwendigen. Die Karten (W5) kommen erst später, weil sie am meisten Arbeit machen.

## 5. Antworten des Auftraggebers (14.12.2026)

| Nr. | Frage | Antwort | Folge |
|---|---|---|---|
| G1 | Gießempfehlung allgemein oder je Beet? | **je Beet** | Mein Wetter braucht Angaben je Beet, siehe G2 |
| R1 | Routenwetter für welche Verkehrsmittel? | **Auto, Fahrrad, Wandern** | Apple Karten: Auto, Fahrrad und zu Fuß **[geprüft und umgesetzt in W6, 14.12.2026]** |
| S1 | Welche Sportarten? | **Radfahren, Wandern** | zwei Sportarten mit eigenen Grenzwerten |
| K1 | KI auf dem Gerät oder online? | **online** | Dienst, Zugangsschlüssel und Kosten vor W8 klären (K2); jede Anfrage nur nach Bestätigung |
| E1 | Etappenplan W1–W8 so recht? | **ja** | |
| Q1 | Quellen je Etappe freigeben? | **ja** (gelesen als: je Etappe) | |

## 6. Neue offene Fragen

| Nr. | Frage | Vorschlag | Bis |
|---|---|---|---|
| G2 | Woher kennt Mein Wetter die Beete, solange es Mein Garten noch nicht gibt? | **Antwort 14.12.2026: b** – vorerst eine allgemeine Gießempfehlung je Garten-Ort; Beete kommen mit Mein Garten | W3 |
| K2 | Welcher KI-Dienst, wer legt den Zugangsschlüssel an, welches Kostenlimit? | **Antwort 15.12.2026:** Auswahl zwischen Claude und ChatGPT; Limit 10 Euro im Monat; Verbrauchsanzeige; Warnung bei 50, 80 und 90 %. Den Schlüssel legst du selbst an, er liegt nur im Schlüsselbund des Geräts (D097) | W8 |
