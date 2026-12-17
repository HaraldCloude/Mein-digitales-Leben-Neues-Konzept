# Pflanzenbibliothek von Mein Garten: Quellen und Regeln

Stand: 17.12.2026 (Etappen MG5, MG8 und MG11, D117, D121, D125). Quellen freigegeben durch den Auftraggeber am 16.12.2026.

Die App bringt 124 Steckbriefe mit (`Apps/A02-MeinGarten/MeinGarten/Ressourcen/Pflanzenbibliothek.json`): 35 Gemüse, 15 Kräuter, 10 Obst, 53 Stauden, Farne und Gräser, 11 Gehölze. Dazu kommt die amtliche Giftliste (`Giftliste.json`, 55 Einträge).

## Quellen

| Angabe | Quelle | Lizenz |
|---|---|---|
| Höhe, Blütezeit, Lebensdauer, Blütenfarbe, Laub | Artikel der deutschen Wikipedia, einzeln gelesen. Titel und Fassung stehen bei jeder Pflanze, der Link in der App öffnet genau diese Fassung | CC BY-SA 4.0 |
| Kennungen, Familie | Wikidata | CC0 |
| Heute akzeptierter Name, Familie | WCVP, Royal Botanic Gardens, Kew (abgefragt über GBIF) | CC BY 4.0 |
| Licht, Wasser | EIVE 1.0, Dengler u. a. 2023, <https://zenodo.org/records/7534792>; vereinfacht, siehe unten | CC BY 4.0 |
| Giftigkeit | Liste besonders giftiger Pflanzen des Bundesinstituts für Risikobewertung, BAnz AT 02.07.2021 B4 | Amtliche Bekanntmachung; dass sie frei nutzbar ist (§ 5 UrhG), ist eine Einschätzung von Claude, keine Rechtsberatung |

## Regeln
- Steht ein Wert nicht in der Quelle, bleibt er leer und erscheint als „unbekannt“. Nichts ist geschätzt.
- **Pflanzabstand, Stück je m², Geselligkeit, Lebensbereich, Winterbild, Boden, Schnitt und Winterhärte** haben in den mitgelieferten Steckbriefen keine freigegebene Quelle. Wer sie kennt, trägt sie selbst ein. Anbauzeiten: siehe „Anbaudaten“.
- **Blütenfarbe** (MG11): die im Artikel für die Art genannten Farben, zugeordnet zu zehn Grundfarben (z. B. „purpurrosa“ zu rosa und purpur). Farben von Sorten können abweichen. **Laub** nur, wenn der Artikel immergrün, wintergrün oder sommergrün nennt. Beides hat Claude aus den Artikeln gelesen.
- **Höhe „in der Blüte“:** Die Angabe gilt für die blühende Pflanze, nicht für das Gemüse zur Erntezeit.
- **Licht und Wasser** beschreiben den Standort in der Natur. Verwendet werden nur Werte aus mindestens drei Quellen von EIVE. Eigene Vereinfachung von Claude: Licht unter 4 schattig, unter 6,5 halbschattig, sonst sonnig; Feuchte unter 3,5 eher trocken, bis 5,5 mäßig feucht, darüber feucht.
- **Giftigkeit** kommt nie aus dem Internet-Nachschlagen. Verglichen wird der botanische Name; nennt die Liste eine ganze Gattung, gilt sie für jede Art. Steht eine Pflanze nicht auf der Liste, sagt die App das und nie „ungiftig“.
- **Namen:** Sechs Pflanzen führt Kew heute unter anderem Namen (Feldsalat, Rettich, Erbse, Herbst-Anemone, Straußenfarn, Lampenputzergras). Bei Sorten und Unterarten (z. B. Kohl, Möhre) gibt es keine Aussage von Kew.

## Vollständigkeit (von 124)
Höhe 105, Blütezeit 87, Lebensdauer 111, Licht 84, Wasser 83, Blütenfarbe 60, Laub 26. Nur Stauden, Farne und Gräser (53): Höhe 49, Blütezeit 41, Licht und Wasser je 36, Blütenfarbe 39, Laub 15.

## Eigene Steckbriefe
1. **Nachschlagen:** Nur nach einem Tipp geht der Pflanzenname an Wikipedia und Wikidata. Die App zeigt Vorschläge mit der Textstelle.
2. **Text einer Gärtnerei einfügen:** Der Nutzer kopiert die Beschreibung selbst. Die App ruft keine Shop-Seiten ab und speichert nur die gewählten Werte und den Link. Diese Werte bleiben auf dem Gerät und kommen nie in das Repository.
3. **Dateien** (Markdown, Text, PDF mit lesbarem Text; mehrere auf einmal): Beschriftete Zeilen erkennt die App am sichersten. Fehlen sie, sucht sie in den Sätzen und sagt das dazu. Eingescannte PDF-Dateien enthalten keinen lesbaren Text. Vorschau vor dem Sichern; Vorhandenes ändert sich nur auf ausdrückliche Wahl.

```
# Kapuzinerkresse
- Botanischer Name: Tropaeolum majus
- Höhe: 30 bis 300 cm
- Blütezeit: Juli bis Oktober
- Pflanzabstand: 25 cm
- Aussaat: April bis Mai
```

Mögliche Beschriftungen: Botanischer Name, Weitere Namen, Familie, Gruppe (Gemüse, Kräuter, Obst, Stauden und Farne, Gehölze), Lebensdauer, Höhe, Blütezeit, Licht, Wasser, Pflanzabstand, Vorziehen, Aussaat, Auspflanzen, Ernte, Boden, Schnitt, Winterhärte, Anbaupause, Blütenfarbe, Laub, Stück je m², Geselligkeit, Lebensbereich, Winterbild, Gute Nachbarn, Schlechte Nachbarn, Notiz, Quelle, Link.

### Pflanzennotizen aus Obsidian (MG8)
Erkannt an `type: pflanze` oder `botanisch` in den Eigenschaften zwischen den Zeilen `---`.
- Eigenschaften: `aliases`, `botanisch`, `familie`, `gruppe`, `wuchs`, `hoehe_cm`, `licht` (die erste Angabe), `boden` (gilt als Feuchte), `bluete` (Monatszahlen), `winterhart`, `tags`, `bezugsquelle`.
- Abschnitte: Aussaatzeit (Vorkultur, Direktsaat), Pflanzzeit, Blütezeit, Erntezeit, Standort, Pflege, Quellen. „Nicht üblich“ ergibt keinen Zeitraum, Jahreszeiten werden nicht in Monate übersetzt, „Mitte Mai“ wird zu „Mai“.
- Der ganze Text bleibt lesbar in der Notiz. `status` wird nicht übernommen, die Vorschau nennt ihn.

### Wie zuverlässig ist die Texterkennung?
Gemessen am 16.12.2026 an den damals 100 Artikeln, verglichen mit den von Hand geprüften Werten: Höhe 81, Blütezeit 86 und Lebensdauer 88 von 100 gleich. Falsche Vorschläge kommen vor (Höhe 10, Blütezeit 3, Lebensdauer 2 von 100). Deshalb steht bei jedem Vorschlag die Textstelle, und übernommen wird nur nach Bestätigung.

## Geprüft und nicht verwendet
Bayerische Landesanstalt (Zustimmung nötig), Gartenakademie Rheinland-Pfalz (urheberrechtlich geschützt), BZfE und BZL (keine Bearbeitung erlaubt), FloraVeg (keine Lizenz genannt), OpenFarm (abgeschaltet).

## Anbaudaten (MG8)
Datei: `Apps/A02-MeinGarten/MeinGarten/Ressourcen/Anbaudaten.json`. Titel und Fassung jeder Quelle stehen darin; die App verlinkt genau diese Fassung.

- **Zeiten** für 27 Gemüse- und Kräuterarten, einzeln aus den Artikeln gelesen: Vorziehen 8, Aussaat 17, Pflanzung 5, Ernte 18 Arten. 21 von 35 Gemüsearten haben eine Zeit für Aussaat, Vorziehen oder Pflanzung. Keine Zeit z. B. bei Möhre, Gartenbohne, Knoblauch, Kopfkohl und Brokkoli.
- **Anbaupause** für 6 Arten: Möhre, Erbse, Sellerie, Dill, Gartenkürbis und Zucchini, Riesenkürbis.
- **Nachbarn:** 396 Paare, 288 nur gut, 79 nur schlecht, 29 uneinig. Sammelbegriffe der englischen Liste (z. B. Kohl, Zwiebelgewächse, Nachtschattengewächse) gelten für die einzelnen Arten; diese Zuordnung stammt von Claude.
- Nennt eine Quelle nur den Beginn („ab März“), steht die Art im Kalender nur in diesem Monat.
- Feldsalat: Wikibooks und Wikipedia widersprechen sich, verwendet wird Wikipedia.

## Quellensuche für MG8 (freigegeben am 16.12.2026, D121)

| Angabe | Vorschlag | Lizenz | Reichweite |
|---|---|---|---|
| Aussaat, Pflanzung, Ernte | Deutsche Wikipedia, Artikel einzeln gelesen | CC BY-SA 4.0 | Aussaat bei etwa 17 von 35 Gemüsearten. Keine Monate z. B. bei Tomate, Paprika, Gurke, Möhre |
| Anbaupause | Deutsche Wikipedia und „Handbuch Gemüsebau“ (Wikibooks) | CC BY-SA 4.0 | Zahlen z. B. bei Möhre (3 Jahre), Sellerie, Kürbis, Dill (4), Erbse (6 bis 8) |
| Pflanzenfamilie | Schon vorhanden (Wikidata, WCVP) | CC0, CC BY 4.0 | Alle 35 |
| Mischkultur | Englische Wikipedia, „List of companion plants“, dazu einzelne deutsche Artikel | CC BY-SA 4.0 | Viele Paare; laut Artikel meist Überlieferung, wenig wissenschaftlich geprüft |

Geprüft und nicht vorgeschlagen:
- **CropGraph** (Daten laut Datei CC BY 4.0): für Nordamerika. Mit deutschen Frostterminen gerechnet ergeben sich unpassende Zeiten, z. B. Rosenkohl ab Juni statt April bis Mai. Anbaupausen kürzer als in den deutschen Quellen (Erbse 2 statt 6 bis 8 Jahre).
- **Plant Variety Database** (CC BY 4.0): Termine nach amerikanischen Klimazonen, Tomaten z. B. ab April ins Freie.
- **Growstuff, Permapeople** (CC BY-SA): Growstuff mischt Nord- und Südhalbkugel; Permapeople nicht inhaltlich geprüft.
- **DLR Rheinland-Pfalz, Bayerische Gartenakademie, BZfE:** inhaltlich am besten geeignet, aber ohne offene Lizenz oder ohne Erlaubnis zur Bearbeitung. Nur mit schriftlicher Zustimmung.
