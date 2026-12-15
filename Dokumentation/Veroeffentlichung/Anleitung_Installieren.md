# Mein Leben und Mein Wetter auf das eigene iPhone und den Mac bringen

Stand 15.12.2026, mit bezahltem Apple-Entwicklerkonto. Das Team ist in den Projekten schon eingetragen.

## Einmalig vorbereiten
1. **Apple-ID in Xcode:** Xcode öffnen → Menü „Xcode“ → „Einstellungen …“ → „Accounts“ → „+“ → „Apple-ID“. Anmelden musst du dich selbst.
2. **iPhone:** per Kabel mit dem Mac verbinden, entsperren und „Diesem Computer vertrauen“ bestätigen.
3. **Entwicklermodus auf dem iPhone:** Einstellungen → Datenschutz & Sicherheit → ganz unten „Entwicklermodus“ einschalten, iPhone startet neu, danach „Einschalten“ bestätigen. (Der Punkt erscheint erst, nachdem das iPhone einmal mit Xcode verbunden war.)

## Je App (zuerst Mein Wetter, dann Mein Leben)
4. In Xcode alle offenen Projektfenster schließen. Wichtig: Sind Mein Leben und Mein Wetter als zwei einzelne Projekte gleichzeitig offen, meldet Xcode „Missing package product“.
5. Im Finder `MeinDigitalesLeben.xcworkspace` im Projektordner doppelt anklicken. Darin sind alle Apps zusammen.
6. Oben in der Mitte links die App wählen (zuerst „MeinWetter“), rechts daneben dein echtes iPhone. Geräte unter „iOS Simulators“ sind nur nachgebildet. Dann auf den Startknopf ▶ klicken (oder ⌘R).
7. Beim ersten Mal auf dem iPhone: Einstellungen → Allgemein → VPN & Geräteverwaltung → deine Apple-ID antippen → „Vertrauen“. Dann die App erneut starten.

## Mac
- Wie oben, aber in Schritt 6 als Ziel „Mein Mac“ wählen. Die App startet direkt. Zum Behalten: in Xcode Menü „Product“ → „Show Build Folder in Finder“ → `Products/Debug/MeinWetter.app` in den Ordner „Programme“ ziehen.

## Hinweise
- Deine Daten bleiben beim Neu-Aufspielen erhalten, solange du die App nicht löschst.
- Bei Problemen: Bildschirmfoto der Fehlermeldung an Claude.
