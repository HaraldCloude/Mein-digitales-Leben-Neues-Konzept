# Konzept „Mein Garten“ (A02)

- Stand: 15.12.2026, **abgenommen** mit den Antworten 1a, 2a, 3a, 4a, 5a (D101). Etappen MG1 bis MG4 sind gebaut. Ab MG4 gilt `MeinGarten_Umsetzungsplan.md` (D107); bei Abweichungen geht er vor.
- Auftrag: „Weiter mit MeinGarten“ (15.12.2026), Beginn der Phase P15.

Markierungen: **[festgelegt]** steht schon in den abgenommenen Dokumenten · **[Vorschlag]** von Claude, gilt erst mit deiner Abnahme · **[Frage]** braucht deine Entscheidung (Abschnitt 8).

## 1. Was die App kann

| Aufgabe | Status |
|---|---|
| Pflanzen und Beete verwalten | [festgelegt, APP_KATALOG.md] |
| Gartenarbeiten mit Erinnerung, z. B. gießen | [festgelegt, APP_KATALOG.md] |
| Ernte erfassen | [festgelegt, APP_KATALOG.md] |
| Frostwarnung und Gießempfehlung von Mein Wetter zeigen | Frost [festgelegt], Gießempfehlung steht seit D096 bereit |
| Heutige Gartenarbeiten an Mein Leben melden | [festgelegt, D012] |
| Geerntetes an Meine Küche melden | [festgelegt]; wird gebaut, sobald es Meine Küche gibt |
| Pflanzensteckbriefe aus Mein Wissen | später, A11 ist noch nicht festgelegt |

Nachträglich gewünscht (15.12.2026): Pflanzen per Foto bestimmen, siehe Abschnitt 9.

Nicht geplant: Gartenplan zum Zeichnen, weitere KI-Funktionen, Einkauf von Saatgut.

## 2. Bereiche

Fünf Bereiche, auf dem iPhone unten als Leiste, auf iPad und Mac in der Seitenleiste. **[Vorschlag]**

| Bereich | Inhalt |
|---|---|
| **Arbeiten** (Start) | Oben Wetterhinweis aus Mein Wetter (gießen, Frost). Darunter Überfällig, Heute, Demnächst. Abhaken mit einem Tipp, Rückgängig möglich. |
| **Beete** | Liste der Beete mit Größe und Lage. Im Beet: seine Pflanzen und Arbeiten. |
| **Pflanzen** | Alle Pflanzen mit Suche. Bei der Pflanze: Angaben, Arbeiten, Ernten. |
| **Ernte** | Ernte eintragen; Summe je Pflanze und Jahr. |
| **Einstellungen** | Mitteilungen, Uhrzeit der Erinnerung, Sicherung, Daten löschen (wie in den anderen Apps). |

Farbe Grün, Symbol Blatt. [festgelegt, DESIGN.md] App-Adresse `meingarten://`. [festgelegt, ARCHITECTURE.md]

## 3. Daten

Alle Felder sind Vorschläge. Nur Name und Titel sind Pflicht, alles andere ist freiwillig.

| Datenart | Felder |
|---|---|
| **Beet** | Name, Art (Beet, Hochbeet, Gewächshaus, Topf/Kübel, Rasen, Sonstiges), Größe in m², Lage (Sonne, Halbschatten, Schatten), Notiz |
| **Pflanze** | Name, Sorte, Beet, Anzahl, gepflanzt am, Status (aktiv, abgeerntet, entfernt), frostempfindlich ja/nein, Notiz |
| **Gartenarbeit** | Titel, Art (gießen, düngen, schneiden, säen, pflanzen, jäten, Sonstiges), für welches Beet oder welche Pflanze, fällig am, Wiederholung, Erinnerung ja/nein |
| **Erledigt** | welche Arbeit, wann (für den Verlauf) |
| **Ernte** | Pflanze, Datum, Menge, Einheit (kg, g, Stück, Bund), Notiz |

- Wird ein Beet gelöscht, bleiben seine Pflanzen ohne Beet erhalten. Vor jedem Löschen fragt die App nach.
- Wird eine Pflanze gelöscht, bleiben ihre Ernten mit dem Namen erhalten.

## 4. Wiederholungen und Erinnerungen

- Auswahl: einmalig, alle x Tage, alle x Wochen, jede Woche an bestimmten Tagen, jedes Jahr. **[Vorschlag]**
- „Alle 3 Tage“ zählt ab dem Tag, an dem du abgehakt hast. Feste Wochentage und jährliche Arbeiten bleiben an ihrem Datum. **[Vorschlag]**
- Höchstens eine Mitteilung am Tag mit allen fälligen Arbeiten, Uhrzeit einstellbar, anfangs 8 Uhr. **[Vorschlag]**
- Die Mitteilungen werden auf dem Gerät vorgeplant und kommen auch, wenn die App geschlossen ist.
- Bisher können die gemeinsamen Pakete Mitteilungen nur sofort zeigen und keine Wiederholungen rechnen. Beides wird in LifeNotify und LifeTime ergänzt, sodass es auch spätere Apps nutzen können.

## 5. Zusammenspiel mit den anderen Apps

**Mein Wetter → Mein Garten**
- Mein Wetter legt für Orte mit der Rolle „Garten“ die Gießempfehlung (Liter je m²) und Frost ab. Mein Garten liest nur.
- Grenze: Die Angabe wird nur erneuert, wenn Mein Wetter geöffnet wird oder im Hintergrund lädt, und gilt an diesem Tag (D105). Mein Garten zeigt deshalb immer den Stand an und sagt, wenn nichts Aktuelles da ist.
- Frostempfindliche Pflanzen werden bei Frost in der App hervorgehoben. Die Frost-Mitteilung selbst kommt weiter nur von Mein Wetter, damit du nicht doppelt gewarnt wirst.

**Mein Garten → Mein Leben**
- Mein Garten meldet die heute fälligen und überfälligen Arbeiten. Abgehakt wird in Mein Garten. [festgelegt, D018]
- Mein Leben zeigt in „Tägliche Aufgaben“ bisher nur einen festen Text. Das Anzeigen wird dort ergänzt; ein Tipp öffnet Mein Garten.

## 6. Datenschutz

- Mein Garten ruft nichts aus dem Internet ab. Es gibt keine neue Datenquelle.
- Die Daten bleiben auf dem Gerät. Ausnahme ist nur der iCloud-Abgleich, falls du ihn in Frage 5 wählst und selbst einschaltest.
- Sicherung verschlüsselt mit Passwort, wie in den anderen Apps. [festgelegt]
- Getestet wird nur mit Testdaten.

## 7. Etappen

Nach jeder Etappe: Prüfskript, Bilder, deine Abnahme (A–E).

| Etappe | Inhalt |
|---|---|
| **MG1** | App anlegen, Bereiche, Beete und Pflanzen anlegen, ändern, löschen; Einstellungen mit Sicherung von Anfang an |
| **MG2** | Gartenarbeiten mit Wiederholung, Abhaken, Verlauf und Erinnerung |
| **MG3** | Wetterhinweis aus Mein Wetter; Arbeiten in Mein Leben anzeigen |
| **MG4** | Ernte mit Jahresübersicht; Fotos und Pflanzenliste, falls gewählt |
| **MG5** | iCloud-Abgleich, falls gewählt; iPad und Mac, große Schrift, Bedienungshilfen, Prüfbericht |

## 8. Fragen an dich

Empfohlen ist jeweils **a**.

1. **Pflanzen eintragen:** a) Du gibst sie selbst ein und bekommst dazu eine kleine mitgelieferte Liste gängiger Gartenpflanzen mit Aussaat- und Erntemonaten. Die Quelle der Monate lege ich dir vor dem Einbau vor. b) Nur selbst eingeben.
2. **Gärten:** a) Ein Garten mit beliebig vielen Beeten. b) Mehrere Gärten, z. B. Zuhause und Ferienhaus, jeweils mit eigenem Garten-Ort aus Mein Wetter.
3. **Fotos von Pflanzen:** a) Ja, verkleinert und nur in der App gespeichert; die Sicherungsdatei wird dadurch größer. b) Keine Fotos.
4. **Gießen nach Wetter:** a) Die App zeigt die Empfehlung bei der Gießarbeit, du entscheidest selbst. b) Bei genug Regen verschiebt die App das Gießen von allein.
5. **Mehrere Geräte:** a) Abgleich über deine private iCloud, anfangs ausgeschaltet, gebaut in MG5. b) Kein Abgleich; jedes Gerät hat seinen eigenen Stand.

## 9. Nachtrag: Pflanzen per Foto bestimmen

Wunsch des Auftraggebers vom 15.12.2026 („pflanzenbestimmung mit ki (plantsnap)“). Dienst und Etappe sind abgenommen (D107), der Ablauf ist am 16.12.2026 freigegeben (D118) und in MG6 gebaut. Noch nicht gebaut: den Namen in eine schon vorhandene Pflanze übernehmen.

**Ablauf**
- Im Bereich Pflanzen: Foto aufnehmen oder auswählen. Die App zeigt das verkleinerte Foto und den Empfänger und sendet erst nach Bestätigung (wie D028).
- Standort und andere Zusatzangaben werden vorher aus dem Foto entfernt.
- Ergebnis: einige Vorschläge mit Wahrscheinlichkeit. Ein Tipp übernimmt den Namen in eine neue oder vorhandene Pflanze. Die Person entscheidet, die App trägt nichts von allein ein.
- Hinweis in der App: Das Ergebnis kann falsch sein und taugt nicht, um Essbares von Giftigem zu unterscheiden.
- Der Zugangsschlüssel liegt im Apple-Schlüsselbund. Ohne Schlüssel oder Internet bleibt alles andere nutzbar.

**Dienste** (Webseiten der Anbieter, Stand 15.12.2026)

| Dienst | Für eigene Apps nutzbar | Kosten | Fotos |
|---|---|---|---|
| PlantSnap | Auf der Webseite ist keine Schnittstelle für andere Apps zu finden | keine Angabe | nicht geprüft (Datenschutztext war nicht lesbar) |
| **Pl@ntNet** (empfohlen) | Ja, mit kostenlosem Konto und Schlüssel | Kostenlos bis 500 Bestimmungen am Tag | Laut Anbieter nicht gespeichert und nicht zum Training genutzt; Datum und Uhrzeit der Anfragen werden gespeichert |
| Plant.id (Kindwise) | Ja, rät aber davon ab, den Dienst direkt aus einer App aufzurufen | 100 Bestimmungen zum Testen frei, danach etwa 5 Cent je Bestimmung | Werden gespeichert, Dauer nicht geprüft |

Geprüft am 16.12.2026: Pl@ntNet bietet Deutsch als Sprache an. Zu Telefon-Apps sagt die Anleitung nichts Ausdrückliches; Einzelheiten in `ARCHITECTURE.md` 5.7.

**Einordnung:** eigene Etappe MG6 nach dem Umsetzungsplan zum Modulkonzept M02 (`MeinGarten_Umsetzungsplan.md`, D107), mit Pl@ntNet.

Quellen: https://my.plantnet.org/pricing, https://my.plantnet.org/doc/faq, https://my.plantnet.org/terms_of_use, https://www.plantsnap.com, https://www.kindwise.com/faq, https://kindwise.com/pricing
