# Abnahmeprotokoll – Mein Wetter 2.0, Etappe W8: KI-Wetterassistent

- Datum: 15.12.2026
- Grundlage: Konzept Mein Wetter 2.0 (D089), Bereich 10; Antworten K1 (online) und K2; Entscheidungen D028, D097
- Quellen: Anthropic (Claude) und OpenAI (ChatGPT), vorgegeben von Harald am 15.12.2026
- Status: **abgenommen** (Entscheidung A von Harald, 15.12.2026; Änderung nach Haralds Rückmeldung vom 15.12.2026 eingearbeitet, D098)

## Umfang
- Wetter-Assistent im Bereich „Wetter“ (Funkeln-Symbol): Ort und Dienst wählen, Frage stellen, Vorschau mit allem, was gesendet wird, erst nach „Senden“ geht es hinaus.
- Auswahl Claude (Opus 5.5) oder ChatGPT (GPT-6.2 Sol). Zugangsschlüssel je Dienst im Schlüsselbund des Geräts.
- Verbrauchsanzeige für den Monat, auf allen Geräten gleich, Limit 10 Euro für beide Dienste und alle Geräte zusammen, Warnung bei 50, 80 und 90 %, Sperre am Limit.
- Neues gemeinsames Paket LifeAI.

## Prüfungen (tatsächlich ausgeführt)
- Nach der Änderung (D098): `./Scripts/pruefen.sh` erneut 20 von 20 grün, LifeAI mit 3 weiteren Tests (14). Im iPhone-Simulator ergeben zwei simulierte Geräte-Einträge in Apples Ablage eine Summe (`W8_Gesamtverbrauch.png`).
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
- Der Abgleich zwischen zwei echten Geräten ist nicht geprüft; dafür müssen das Team in Xcode gesetzt und die Geräte bei iCloud angemeldet sein.
- Die Mac-Version zählt bis dahin nur sich selbst und zeigt das an.
- Ist ein Gerät offline, kennt es neue Fragen der anderen noch nicht. Das Limit kann dann kurz überschritten werden.

## Entscheidung
A abnehmen · B ändern · C mehr Infos · D unterbrechen · E zurück zum letzten freigegebenen Stand
