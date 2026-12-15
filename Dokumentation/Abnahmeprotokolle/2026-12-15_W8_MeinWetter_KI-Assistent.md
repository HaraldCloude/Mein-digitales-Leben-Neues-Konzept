# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W8: KI-Wetterassistent

- Datum: 15.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereich 10; Antworten K1 (online) und K2; Entscheidungen D028, D097
- Quellen: Anthropic (Claude) und OpenAI (ChatGPT), vorgegeben von Harald am 15.12.2026
- Status: **wartet auf Abnahme**

## Umfang
- Wetter-Assistent im Bereich „Wetter“ (Funkeln-Symbol): Ort und Dienst wählen, Frage stellen, Vorschau mit allem, was gesendet wird, erst nach „Senden“ geht es hinaus.
- Auswahl Claude (Opus 5.5) oder ChatGPT (GPT-6.2 Sol). Zugangsschlüssel je Dienst im Schlüsselbund des Geräts.
- Verbrauchsanzeige für den Monat, Limit 10 Euro für beide Dienste zusammen, Warnung bei 50, 80 und 90 %, Sperre am Limit.
- Neues gemeinsames Paket LifeAI.

## Prüfungen (tatsächlich ausgeführt)
- LifeAI: 11 Tests grün (Anfragen, Antworten, Fehler, Kosten, Warnstufen, Sperre, Monatswechsel, Schlüssel).
- Mein Wetter: 3 neue Logik-Tests und 1 neuer Oberflächen-Test grün (Schlüssel eingeben, Vorschau, Senden, Warnung bei 50 %, Antwort), mit erfundener Antwort.
- Im iPhone-Simulator von Hand: Schlüssel im echten Schlüsselbund gespeichert, nach Neustart noch da, wieder entfernt. Frage an Anthropic mit ungültigem Testschlüssel: verständlicher Hinweis, 0 Euro gezählt.
- Mit curl: Anthropic und OpenAI lehnen einen ungültigen Schlüssel mit 401 ab.
- `./Scripts/pruefen.sh`: 20 von 20 Schritten grün (erster Lauf).
- Bildschirmfotos: `Dokumentation/Konzepte/Prototyp/W8_*.png`.

## Hinweise
- Eine echte Antwort von Claude oder ChatGPT wurde noch nicht abgerufen, weil dafür Haralds Schlüssel nötig ist. Das Antwortformat folgt der Dokumentation der Anbieter.
- Der Schlüsselbund wurde auf dem Mac und auf echten Geräten nicht geprüft.
- Die Kosten sind geschätzt (Listenpreise vom 15.12.2026, 1 US-Dollar zählt als 1,20 Euro). Verbindlich ist die Abrechnung des Anbieters.
- Jedes Gerät zählt für sich. Wer iPhone und iPad nutzt, hat das Limit je Gerät.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
