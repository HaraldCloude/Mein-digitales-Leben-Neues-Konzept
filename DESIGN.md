# Designsystem – Phase P4

Stand: 13.12.2026 · Status: abgenommen am 13.12.2026

Grundlage sind REQUIREMENTS.md (P1), APP_KATALOG.md (P2), NAVIGATION.md (P3), die Projektvorgaben (Apple Human Interface Guidelines, SF Symbols, Hell- und Dunkelmodus, Dynamic Type, VoiceOver, Barrierefreiheit) und das P4-Interview mit dem Auftraggeber am 13.12.2026. Ziel ist ein einheitliches Aussehen aller 16 Apps (Abnahmekriterium K2). Umgesetzt wird das Designsystem später im Paket `LifeDesign`.

Kennzeichnung: **[bestätigt]** = vom Auftraggeber gesagt oder ausgewählt. **[Vorschlag]** = von Claude vorgeschlagen, mit der Abnahme am 13.12.2026 bestätigt. **[Vorgabe]** = folgt aus CLAUDE.md bzw. den Projektanweisungen.

Zum Anschauen gibt es eine klickbare Gegenüberstellung: [`Dokumentation/Designsystem/Prototyp/P04_Designvarianten.html`](Dokumentation/Designsystem/Prototyp/P04_Designvarianten.html) (im Browser öffnen, kein App-Code, nur Beispieldaten). Die gewählten Varianten sind dort voreingestellt.

## 1. Grundsätze

| Nr. | Grundsatz | Status |
|---|---|---|
| G1 | Apple-Standard: Systemfarben, native Flächen und Bedienelemente, so wie Apples eigene Apps. Kein eigener Hintergrund, keine Farbverläufe. | [bestätigt] |
| G2 | Alle Apps haben denselben Aufbau. Jede App hat eine eigene **Erkennungsfarbe**. | [bestätigt] |
| G3 | Hell- und Dunkelmodus folgen automatisch der Einstellung von iPhone, iPad und Mac. Keine eigene Auswahl in den Apps. | [bestätigt] |
| G4 | Schrift ist die Apple-Systemschrift SF Pro und passt sich der eingestellten Textgröße an (Dynamic Type). | [bestätigt] |
| G5 | Inhalte stehen in abgerundeten **Karten** auf leicht grauem Hintergrund. | [bestätigt] |
| G6 | App-Symbole: weißes SF Symbol auf Fläche in der Erkennungsfarbe. Keine eigenen Grafiken. | [bestätigt] |
| G7 | Keine Werbung, keine Werbeflächen. | [bestätigt in P1] |

## 2. Farben

### 2.1 Erkennungsfarben der Apps [bestätigt]

Alle Farben sind Apple-Systemfarben. Sie passen sich Hell- und Dunkelmodus und der Einstellung „Erhöhter Kontrast“ automatisch an.

| App | Farbe | SwiftUI-Name |
|---|---|---|
| A01 Mein Leben | Indigo | `Color.indigo` |
| A02 Mein Garten | Grün | `Color.green` |
| A03 Meine Gesundheit | Rot | `Color.red` |
| A04 Mein Sport | Mint | `Color.mint` |
| A05 Meine Küche | Orange | `Color.orange` |
| A06 Mein Einkauf | Gelb | `Color.yellow` |
| A07 Meine Finanzen | Türkis | `Color.teal` |
| A08 Meine Reisen | Cyan | `Color.cyan` |
| A09 Meine Freizeit | Lila | `Color.purple` |
| A10 Mein Wetter | Blau | `Color.blue` |
| A11 Mein Wissen | Graulila | `#8075A3` (aus dem Modulkonzept) |
| A12 Meine Nachrichten | Rosa | `Color.pink` |
| A13 Mein Zuhause | Braun | `Color.brown` |
| A14 Meine Fotos | Oliv | `#7A7A2E` |
| A15 Meine Technik | Grau | `Color.gray` |
| A16 Meine Projekte | Dunkelblau | `#3F5F8F` |

Wofür die Erkennungsfarbe benutzt wird [Vorschlag]: ausgewählter Bereich in Tab-Leiste und Seitenleiste, Überschriften der Karten, Schaltflächen und Links, Fläche des App-Symbols.

### 2.2 Grundfarben [Vorschlag, Apple-Standard]

| Zweck | Systemfarbe (SwiftUI) |
|---|---|
| Hintergrund des Bildschirms | gruppierter Hintergrund (`systemGroupedBackground`) |
| Karte | Kartenfläche (`secondarySystemGroupedBackground`) |
| Haupttext | `primary` |
| Nebentext (Uhrzeit, App-Name, Stand) | `secondary` |
| Trennlinien | `separator` |

### 2.3 Hinweisfarben [Vorschlag]

| Zweck | Farbe | Zusätzlich immer |
|---|---|---|
| Warnung (z. B. DWD-Unwetter, Frost) | Orange | Warndreieck-Symbol und Text |
| Fehler (z. B. Daten konnten nicht geladen werden) | Rot | Symbol und Text |
| Erledigt | Grün | Häkchen-Symbol |

Farbe ist nie der einzige Hinweis, es gibt immer auch Symbol und Text (Barrierefreiheit, Abschnitt 6).

### 2.4 Farben auf „Heute“ in Mein Leben

- Jede Kachel trägt die Farbe der zuständigen App, z. B. die Wetter-Kachel Blau. [bestätigt]
- Einträge in Aufgaben und Nachrichten tragen die Farbe der App, die sie gemeldet hat, z. B. eine Garten-Aufgabe Grün. [bestätigt]
- Kacheln, die mehrere Apps sammeln (Termine, Tägliche Aufgaben, Nachrichten), haben die Überschrift in Indigo (Mein Leben); die einzelnen Einträge zeigen Farbe und Namen ihrer App. [Vorschlag]

## 3. Schrift [bestätigt: SF Pro mit Dynamic Type]

Es werden nur die Apple-Textstile benutzt, keine festen Schriftgrößen. So wächst jede Schrift mit der eingestellten Textgröße mit. [Vorschlag zur Zuordnung]

| Verwendung | Textstil (SwiftUI) |
|---|---|
| Titel des Bereichs (z. B. „Heute“, „Wetter“) | `.largeTitle`, fett |
| Überschrift einer Karte | `.subheadline`, halbfett, in Erkennungsfarbe |
| Normaler Text, Listeneinträge | `.body` |
| Nebentext (Uhrzeit, App-Name, „Stand: …“) | `.subheadline` in `secondary` |
| Große Zahl (z. B. Temperatur) | `.system(.largeTitle, design: .default)`, leicht, skaliert mit |
| Kleinste Angaben (z. B. Stundenwerte) | `.caption` |

## 4. Abstände und Formen [Vorschlag]

Es werden die Standardabstände von SwiftUI benutzt. Feste Werte nur dort, wo das Designsystem sie vorgibt:

| Element | Wert |
|---|---|
| Ecken der Karten | 16 Punkt Radius, „kontinuierliche“ Apple-Rundung |
| Innenabstand der Karten | 16 Punkt (Standard `padding()`) |
| Abstand zwischen Karten | 12 Punkt |
| App-Symbol | Fläche mit Apple-typisch abgerundeten Ecken, Symbol weiß, etwa 55 % der Fläche |
| Mindestgröße zum Antippen | 44 × 44 Punkt (Apple-Richtlinie) |

## 5. Symbole [bestätigt: SF Symbols]

### 5.1 App-Symbole [bestätigt]

| App | Symbol | SF-Symbol-Name |
|---|---|---|
| A01 Mein Leben | Haus | `house.fill` |
| A02 Mein Garten | Blatt | `leaf.fill` |
| A03 Meine Gesundheit | Herz | `heart.fill` |
| A04 Mein Sport | Läufer | `figure.run` |
| A05 Meine Küche | Messer und Gabel | `fork.knife` |
| A06 Mein Einkauf | Einkaufswagen | `cart.fill` |
| A07 Meine Finanzen | Euro-Zeichen | `eurosign.circle.fill` |
| A08 Meine Reisen | Flugzeug | `airplane` |
| A09 Meine Freizeit | Eintrittskarte | `ticket.fill` |
| A10 Mein Wetter | Wolke mit Sonne | `cloud.sun.fill` |
| A11 Mein Wissen | Buch | `book.fill` |
| A12 Meine Nachrichten | Zeitung | `newspaper.fill` |
| A13 Mein Zuhause | Sofa | `sofa.fill` |
| A14 Meine Fotos | Kamera | `camera.fill` |
| A15 Meine Technik | Bildschirm | `desktopcomputer` |
| A16 Meine Projekte | Klemmbrett | `list.clipboard.fill` |

Die App-Symbole erscheinen auf „Heute“, im Bereich „Apps“ und als Symbol der App auf dem Home-Bildschirm (dort im selben Stil, siehe O14). [Vorschlag für Home-Bildschirm]

### 5.2 Weitere Symbole [Vorschlag]

Kachel- und Bereichssymbole kommen ebenfalls aus SF Symbols, z. B. Termine `calendar`, Aufgaben `checklist`, Nachrichten `newspaper`, Warnungen `exclamationmark.triangle.fill`, Orte `mappin.and.ellipse`, Einstellungen `gear`, Apps `square.grid.2x2`. Wettersymbole nutzen SF Symbols in festen Farben: Wolken grau, Sonne gelb, Niederschlag blau (geändert in P9, D056: die mehrfarbigen Varianten zeichnen Wolken weiß).

## 6. Barrierefreiheit [Vorgabe]

| Thema | Regel |
|---|---|
| Textgröße | Alle Bildschirme funktionieren bis zur größten Textgröße (auch Bedienungshilfen-Größen). Bei großen Texten stehen Angaben untereinander statt nebeneinander. |
| VoiceOver | Jedes Bedienelement und jede Karte hat eine deutsche Beschriftung, z. B. „Wetter, Musterstadt, 4 Grad, Frostwarnung“. Reine Schmuck-Symbole werden übersprungen. |
| Kontrast | Nur Systemfarben, die bei „Erhöhter Kontrast“ automatisch kräftiger werden. Text in Erkennungsfarbe nur, wo der Kontrast reicht; sonst Haupttextfarbe. [Vorschlag] |
| Farbe | Nie die einzige Information (Abschnitt 2.3). |
| Bewegung | Bei „Bewegung reduzieren“ keine Animationen außer Überblendungen. |
| Mac | Alles per Tastatur und Maus bedienbar, sichtbarer Fokus. |

## 7. Komponenten [Vorschlag]

Diese Bausteine werden einmal im Paket `LifeDesign` gebaut und von allen Apps benutzt. Name in Klammern = geplanter Name im Code.

| Baustein | Aussehen und Zweck |
|---|---|
| Karte (`LifeCard`) | Abgerundete Fläche mit Überschrift (Symbol + Text in Erkennungsfarbe) und Inhalt. Ganze Karte antippbar, wenn sie etwas öffnet. |
| App-Symbol (`LifeAppIcon`) | Weißes SF Symbol auf Fläche in Erkennungsfarbe, Name darunter. Blass mit Hinweis „noch nicht verfügbar“, wenn die App noch nicht gebaut ist (NAVIGATION.md 2.3). |
| Zeile (`LifeRow`) | Text links, Nebentext rechts (z. B. „Zahnarzt … 10:30“), optional Farbpunkt der meldenden App. |
| Hinweis (`LifeNotice`) | Warnung, Fehler oder Erledigt nach Abschnitt 2.3, mit Symbol und Text. |
| Stand-Anzeige (`LifeStaleLabel`) | „Stand: 9:41“, wenn ohne Internet ältere Daten gezeigt werden (NAVIGATION.md 1). |
| Leer-Anzeige (`LifeEmptyState`) | Symbol und kurzer Text, z. B. „Heute keine Termine“ (Apple `ContentUnavailableView`). |
| App-Thema (`LifeTheme`) | Legt pro App die Erkennungsfarbe und das App-Symbol fest; die App setzt sie einmal beim Start. |

Tab-Leiste, Seitenleiste, Listen, Schalter und Auswahlfelder sind Apple-Bedienelemente und werden nicht nachgebaut. [Vorgabe: native Bedienelemente]

## 8. Mein Leben „Heute“: App-Symbole (O9 gelöst)

Unten auf „Heute“ stehen **alle verfügbaren Apps** (anfangs nur Mein Wetter). [bestätigt] Nicht gebaute Apps erscheinen dort nicht, sondern nur blass im Bereich „Apps“. [Vorschlag]

## 9. iPhone, iPad und Mac

Alle Geräte nutzen dieselben Farben, Schriften, Symbole und Bausteine. Unterschiede gibt es nur in der Anordnung (NAVIGATION.md): auf iPad und Mac mehrere Karten nebeneinander, sobald Platz ist. [Vorschlag]

## 10. Offene Punkte

| Nr. | Punkt | Phase |
|---|---|---|
| O13 | **Vorschlag mit GD1 (D111), zur Abnahme:** Erkennungsfarben und Symbole für A11–A16 (Farben werden knapp: Apple hat 13 Systemfarben) | mit den Aufgaben von A11–A16 |
| O14 | **Gelöst in P12 für Mein Leben und Mein Wetter (D081);** weitere Apps mit ihrem Bau | P12 |
| O15 | **Gelöst in P13 (D084):** gemessen, Schrift in Erkennungsfarbe automatisch lesbar; „Erhöhter Kontrast“ am Gerät noch ansehen | P13 |
