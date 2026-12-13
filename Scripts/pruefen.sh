#!/bin/bash
# Prüfskript „Mein digitales Leben“ (Phase P8)
#
# Baut alle Pakete und Apps und startet alle automatischen Tests.
# Aufruf im Projektordner:   ./Scripts/pruefen.sh
#
# Das Skript arbeitet nur innerhalb des Projektordners, installiert nichts,
# braucht keine Zugangsdaten und ändert keine Systemeinstellungen.
# Zwischenergebnisse landen in ./build/ (wird von Git ignoriert).

set -u
set -o pipefail

cd "$(dirname "$0")/.." || exit 1
WURZEL="$(pwd)"
ERGEBNISSE="$WURZEL/build/pruefung"
mkdir -p "$ERGEBNISSE"

FEHLER=0
ZUSAMMENFASSUNG=()

melde() { echo; echo "==> $*"; }

schritt() { # Beschreibung, Befehl ...
    local beschreibung="$1"; shift
    local protokoll="$ERGEBNISSE/$(echo "$beschreibung" | tr ' /:' '___').log"
    melde "$beschreibung"
    if "$@" >"$protokoll" 2>&1; then
        echo "    OK"
        ZUSAMMENFASSUNG+=("OK      $beschreibung")
    else
        echo "    FEHLER – letzte Zeilen aus $protokoll:"
        tail -n 30 "$protokoll" | sed 's/^/    /'
        ZUSAMMENFASSUNG+=("FEHLER  $beschreibung")
        FEHLER=1
    fi
}

melde "Umgebung"
sw_vers 2>/dev/null | sed 's/^/    /'
xcodebuild -version 2>/dev/null | sed 's/^/    /'
swift --version 2>/dev/null | head -n 1 | sed 's/^/    /'
git --version | sed 's/^/    /'

# 1. Pakete: auf dem Mac bauen und testen, zusätzlich für den iPhone-Simulator bauen
for paket in "$WURZEL"/Packages/*/; do
    [ -f "$paket/Package.swift" ] || continue
    name="$(basename "$paket")"
    schritt "Paket $name: Tests (Mac)" swift test --package-path "$paket" --scratch-path "$WURZEL/build/spm/$name"
    schritt "Paket $name: Build (iPhone-Simulator)" \
        bash -c "cd '$paket' && xcodebuild build -quiet -scheme '$name' -destination 'generic/platform=iOS Simulator' -derivedDataPath '$WURZEL/build/xcode/$name'"
done

# 2. Apps: jedes App-Projekt bauen und testen (Mac), zusätzlich für den iPhone-Simulator bauen
for projekt in "$WURZEL"/Apps/*/*.xcproj "$WURZEL"/Apps/*/*.xcodeproj; do
    [ -e "$projekt" ] || continue
    name="$(basename "${projekt%.*}")"
    schritt "App $name: Tests (Mac)" \
        xcodebuild test -quiet -project "$projekt" -scheme "$name" -destination 'platform=macOS' \
            -derivedDataPath "$WURZEL/build/xcode/$name" CODE_SIGNING_ALLOWED=NO
    schritt "App $name: Build (iPhone-Simulator)" \
        xcodebuild build -quiet -project "$projekt" -scheme "$name" -destination 'generic/platform=iOS Simulator' \
            -derivedDataPath "$WURZEL/build/xcode/$name"
done

melde "Zusammenfassung"
for zeile in "${ZUSAMMENFASSUNG[@]}"; do echo "    $zeile"; done
echo
if [ "$FEHLER" -eq 0 ]; then
    echo "ALLES GRÜN: Alle Builds und Tests ohne Fehler."
else
    echo "ES GIBT FEHLER: Details stehen oben und in $ERGEBNISSE."
fi
exit "$FEHLER"
