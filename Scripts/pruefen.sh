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

# 2. Apps: jedes App-Projekt prüfen
#    - Mac: Logik-Tests
#    - iPhone-Simulator: Logik-Tests und Oberflächen-Tests
#    - iPad-Simulator: Logik-Tests und Oberflächen-Tests (seit P12; festlegen mit PRUEF_IPAD=<Geräte-ID>)
#    - Oberflächen-Tests auf dem Mac nur mit „--mac-oberflaeche“: Sie brauchen beim
#      ersten Mal eine Erlaubnis in den Systemeinstellungen (Bedienungshilfen/
#      Automation), die nur der Mensch am Mac geben kann.
#    Der Simulator lässt sich mit PRUEF_SIMULATOR=<Geräte-ID> festlegen. Sonst nimmt
#    das Skript das erste verfügbare iPhone mit der neuesten iOS-Version.
waehle_simulator() { # Gerätetyp: iPhone oder iPad
    local art="${1:-iPhone}"
    if [ "$art" = "iPhone" ] && [ -n "${PRUEF_SIMULATOR:-}" ]; then echo "$PRUEF_SIMULATOR"; return; fi
    if [ "$art" = "iPad" ] && [ -n "${PRUEF_IPAD:-}" ]; then echo "$PRUEF_IPAD"; return; fi
    xcrun simctl list devices available --json | ART="$art" python3 -c '
import os
import json, re, sys
geraete = json.load(sys.stdin)["devices"]
def version(laufzeit):
    m = re.search(r"iOS-(\d+)-(\d+)", laufzeit)
    return (int(m.group(1)), int(m.group(2))) if m else None
laufzeiten = sorted((l for l in geraete if version(l)), key=version, reverse=True)
for l in laufzeiten:
    for g in geraete[l]:
        if g["name"].startswith(os.environ["ART"]):
            print(g["udid"]); sys.exit(0)
sys.exit(1)
'
}

MAC_OBERFLAECHE=0
[ "${1:-}" = "--mac-oberflaeche" ] && MAC_OBERFLAECHE=1

SIMULATOR=""
IPAD=""
for projekt in "$WURZEL"/Apps/*/*.xcodeproj; do
    [ -e "$projekt" ] || continue
    name="$(basename "${projekt%.*}")"
    if [ -z "$SIMULATOR" ]; then
        SIMULATOR="$(waehle_simulator)" || { echo "Kein iPhone-Simulator gefunden."; FEHLER=1; break; }
        melde "iPhone-Simulator: $(xcrun simctl list devices | grep "$SIMULATOR" | sed 's/^ *//')"
        IPAD="$(waehle_simulator iPad)" || IPAD=""
        [ -n "$IPAD" ] && melde "iPad-Simulator: $(xcrun simctl list devices | grep "$IPAD" | sed 's/^ *//')"
    fi
    if [ "$MAC_OBERFLAECHE" -eq 1 ]; then
        schritt "App $name: alle Tests (Mac)" \
            xcodebuild test -project "$projekt" -scheme "$name" -destination 'platform=macOS,arch=arm64' \
                -derivedDataPath "$WURZEL/build/xcode/$name"
    else
        schritt "App $name: Logik-Tests (Mac)" \
            xcodebuild test -project "$projekt" -scheme "$name" -destination 'platform=macOS,arch=arm64' \
                -only-testing:"${name}Tests" \
                -derivedDataPath "$WURZEL/build/xcode/$name" CODE_SIGNING_ALLOWED=NO
    fi
    schritt "App $name: alle Tests (iPhone-Simulator)" \
        xcodebuild test -project "$projekt" -scheme "$name" -destination "platform=iOS Simulator,id=$SIMULATOR" \
            -derivedDataPath "$WURZEL/build/xcode/$name"
    # iPad (Phase P12): alle Tests, dazu die Tastenkürzel und die Ansicht in zwei Spalten.
    if [ -n "$IPAD" ]; then
        schritt "App $name: alle Tests (iPad-Simulator)" \
            xcodebuild test -project "$projekt" -scheme "$name" -destination "platform=iOS Simulator,id=$IPAD" \
                -derivedDataPath "$WURZEL/build/xcode/$name"
    else
        echo "    Kein iPad-Simulator gefunden."; ZUSAMMENFASSUNG+=("FEHLER  App $name: kein iPad-Simulator"); FEHLER=1
    fi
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
