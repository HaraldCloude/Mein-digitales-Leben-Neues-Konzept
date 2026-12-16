# Sicherheitskonzept

## Grundregeln
- Keine Zugangsdaten, API-Schlüssel oder Zertifikate im Repository.
- Zugangsdaten der Apps werden im Apple Keychain gespeichert.
- Lokale Datenbanken und persönliche App-Daten werden nicht versioniert (siehe `.gitignore`).
- Das GitHub-Repository soll privat sein. Geprüft am 15.12.2026: Es ist öffentlich sichtbar. Umstellen kann es nur der Auftraggeber; bis dahin kommen keine persönlichen Vorgaben hinein.
- Keine Force-Pushes, keine destruktiven Git-Befehle.
- Externe Abhängigkeiten nur nach Begründung und Freigabe.

Details zur Absicherung der einzelnen Apps werden in den Projektphasen ergänzt.

## Ergänzungen aus Phase P5 (13.12.2026, abgenommen am 13.12.2026)

Kennzeichnung wie in DATA_MODEL.md: **[bestätigt]** = vom Auftraggeber entschieden, **[Vorschlag]** = mit der Abnahme am 13.12.2026 bestätigt.

### Zugangsschlüssel
- API-Schlüssel für Anthropic oder OpenAI werden in der App eingegeben und im Apple-Schlüsselbund gespeichert. [bestätigt, 8a]
- Ebenso der Schlüssel für Pl@ntNet in Mein Garten. [bestätigt, D118]
- Sie bleiben **nur auf diesem Gerät** (nicht im iCloud-Schlüsselbund, nicht in Sicherungen) und müssen auf jedem Gerät einmal eingegeben werden. [Vorschlag]
- Sie erscheinen nie im Programmcode, in Protokollen oder auf GitHub. [Projektregel]

### Gespeicherte Daten auf dem Gerät
- Die Daten liegen im geschützten Bereich der App und werden vom Betriebssystem verschlüsselt, solange das Gerät gesperrt ist (Apple-Datenschutzklassen). [Vorschlag; Stufe in P7 vorgeschlagen: Apple-Standard „geschützt bis zur ersten Entsperrung“, damit die Hintergrundaktualisierung funktioniert (ARCHITECTURE.md 3)]
- Ein Gerätecode bzw. ein Mac-Anmeldepasswort ist Voraussetzung für diesen Schutz. [Hinweis]

### Sicherungsdateien
- Verschlüsselung mit einem Passwort, das die Person beim Sichern festlegt (Apple-Bordmittel, z. B. CryptoKit, keine Fremdbibliothek). [bestätigt 7a; Verfahren Vorschlag]
- Das Passwort wird nirgends gespeichert. Geht es verloren, ist die Sicherung nicht wiederherstellbar. Die App weist beim Sichern darauf hin. [bestätigt, 7a]
- Beim Wiederherstellen wird die Datei vor dem Ersetzen der Daten vollständig geprüft; eine beschädigte oder falsche Datei ändert nichts. [Vorschlag]

### Verbindungen ins Internet
- Nur verschlüsselt (HTTPS). [Vorschlag, Apple-Standard]
- Nur zu den in PRIVACY.md Abschnitt 1 genannten Empfängern. [Vorschlag]

### iCloud
- Nur die private Datenbank der Person, keine öffentliche oder geteilte Datenbank. [bestätigt 1a, D010]
- Empfehlung an die Person: „Erweiterter Datenschutz“ für iCloud einschalten (Ende-zu-Ende-Verschlüsselung). [Vorschlag]

### Voraussetzung
- iCloud-Abgleich und Austauschablage (App Groups) brauchen ein kostenpflichtiges Apple-Entwicklerkonto (O16, DATA_MODEL.md).

## Sperre der Apps (Etappe GD1)

- Jede App lässt sich in ihren Einstellungen sperren, anfangs aus. Die Prüfung macht allein das Gerät (Face ID, Touch ID, ersatzweise Gerätecode, am Mac auch das Anmeldepasswort). Die App erfährt nur das Ergebnis und speichert nur, ob die Sperre an ist.
- iPhone und iPad: Die App sperrt beim Verlassen und verdeckt ihren Inhalt in der App-Übersicht, auch offene Eingabefenster.
- Mac: Die App sperrt beim Start und wenn sie in den Hintergrund geht. Der Inhalt wird ersetzt; offene Eingabefenster schließen dabei.
- Nicht gesperrt: Mitteilungen, Widgets, Kurzbefehle und die Austauschablage, aus der Mein Leben liest.
- Die Sperre schützt die Ansicht, sie verschlüsselt die Daten nicht zusätzlich. Ohne Gerätecode gibt es keine Sperre.
