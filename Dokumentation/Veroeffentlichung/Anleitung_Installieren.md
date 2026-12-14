# Mein Leben und Mein Wetter auf das eigene iPhone und den Mac bringen

Ohne bezahltes Apple-Entwicklerkonto geht das über Xcode mit deiner Apple-ID („Persönliches Team“). Die Apps laufen dann 7 Tage; danach einfach wieder Schritt 4 bis 6.

## Einmalig vorbereiten
1. **Apple-ID in Xcode:** Xcode öffnen → Menü „Xcode“ → „Einstellungen …“ → „Accounts“ → „+“ → „Apple-ID“. Anmelden musst du dich selbst.
2. **iPhone:** per Kabel mit dem Mac verbinden, entsperren und „Diesem Computer vertrauen“ bestätigen.
3. **Entwicklermodus auf dem iPhone:** Einstellungen → Datenschutz & Sicherheit → ganz unten „Entwicklermodus“ einschalten, iPhone startet neu, danach „Einschalten“ bestätigen. (Der Punkt erscheint erst, nachdem das iPhone einmal mit Xcode verbunden war.)

## Je App (zuerst Mein Wetter, dann Mein Leben)
4. Im Finder `Apps/A10-MeinWetter/MeinWetter.xcodeproj` (bzw. `Apps/A01-MeinLeben/MeinLeben.xcodeproj`) doppelt anklicken.
5. Links oben auf das blaue Projekt-Symbol → unter „Targets“ die App wählen → Reiter „Signing & Capabilities“ → bei „Team“ dein Persönliches Team wählen (Name mit „(Personal Team)“).
6. Oben in der Mitte als Ziel dein iPhone wählen und auf den Startknopf ▶ klicken (oder ⌘R).
7. Beim ersten Mal auf dem iPhone: Einstellungen → Allgemein → VPN & Geräteverwaltung → deine Apple-ID antippen → „Vertrauen“. Dann die App erneut starten.

## Mac
- Wie oben, aber in Schritt 6 als Ziel „Mein Mac“ wählen. Die App startet direkt. Zum Behalten: in Xcode Menü „Product“ → „Show Build Folder in Finder“ → `Products/Debug/MeinWetter.app` in den Ordner „Programme“ ziehen.

## Hinweise
- Mit dem kostenlosen Konto sind höchstens 3 eigene Apps gleichzeitig auf dem iPhone möglich.
- Deine Daten bleiben beim Neu-Aufspielen erhalten, solange du die App nicht löschst.
- Bei Problemen: Bildschirmfoto der Fehlermeldung an Claude.
