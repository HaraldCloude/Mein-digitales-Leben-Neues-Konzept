# Sicherheitskonzept

## Grundregeln
- Keine Zugangsdaten, API-Schlüssel oder Zertifikate im Repository.
- Zugangsdaten der Apps werden im Apple Keychain gespeichert.
- Lokale Datenbanken und persönliche App-Daten werden nicht versioniert (siehe `.gitignore`).
- Das GitHub-Repository ist privat.
- Keine Force-Pushes, keine destruktiven Git-Befehle.
- Externe Abhängigkeiten nur nach Begründung und Freigabe.

Details zur Absicherung der einzelnen Apps werden in den Projektphasen ergänzt.
