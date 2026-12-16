#!/bin/bash
# Legt das leere Grundgerüst einer App an (Phase P8).
#
# Aufruf im Projektordner:
#   ./Scripts/app-anlegen.sh <Ordner> <Name> <Kennung> "<Anzeigename>"
# Beispiel:
#   ./Scripts/app-anlegen.sh A10-MeinWetter MeinWetter meinwetter "Mein Wetter"
#
# Ergebnis in Apps/<Ordner>/:
#   <Name>.xcodeproj      Xcode-Projekt im neuen lesbaren Format (enthält project.xcproj)
#   <Name>/App/           Start der App (zeigt im Grundgerüst nur den Namen)
#   <Name>Tests/          Logik-Tests (Swift Testing)
#   <Name>UITests/        Oberflächen-Tests (XCTest)
#
# Einstellungen laut ARCHITECTURE.md: ein Ziel für iPhone, iPad und Mac,
# Mindestversion 26, Swift 6 mit strenger Prüfung, App-Kennung
# io.github.haraldcloude.<kennung> (O22).
#
# Das Skript nutzt nur das mit Xcode gelieferte Werkzeug „xcodeproj“,
# installiert nichts und bricht ab, wenn der App-Ordner schon ein Projekt enthält.

set -euo pipefail

if [ $# -ne 4 ]; then
    echo "Aufruf: $0 <Ordner> <Name> <Kennung> \"<Anzeigename>\"" >&2
    exit 1
fi

ORDNER="$1"; NAME="$2"; KENNUNG="$3"; ANZEIGENAME="$4"
PRAEFIX="io.github.haraldcloude"
MINDESTVERSION="26.0"

cd "$(dirname "$0")/.."
ZIEL="Apps/$ORDNER"
PROJEKT="$NAME.xcodeproj"

mkdir -p "$ZIEL"
cd "$ZIEL"
if [ -e "$PROJEKT" ]; then
    echo "Abbruch: $ZIEL/$PROJEKT gibt es schon. Es wird nichts überschrieben." >&2
    exit 1
fi

xp() { xcrun xcodeproj "$@" --project "$PROJEKT" >/dev/null; }
# setze <Schlüssel> <Wert> [--target …] [--config …]
# Optionen stehen vor „--“, damit Werte wie „-Onone“ oder „-“ nicht als Option gelten.
setze() {
    local schluessel="$1" wert="$2"; shift 2
    xcrun xcodeproj setting set --project "$PROJEKT" "$@" -- "$schluessel" "$wert" >/dev/null
}
# setze_liste <Schlüssel> [--target …] -- <Wert> <Wert> …   (für Einstellungen mit mehreren Werten)
setze_liste() {
    local schluessel="$1"; shift
    local optionen=()
    while [ "$1" != "--" ]; do optionen+=("$1"); shift; done
    shift
    xcrun xcodeproj setting set-multi --project "$PROJEKT" "${optionen[@]}" -- "$schluessel" "$@" >/dev/null
}

# ---------- Programmcode des Grundgerüsts ----------
mkdir -p "$NAME/App" "${NAME}Tests" "${NAME}UITests"

cat > "$NAME/App/${NAME}App.swift" <<EOF
// $ANZEIGENAME – Grundgerüst aus Phase P8.
// Die App zeigt nur ihren Namen. Funktionen folgen ab P9.

import SwiftUI

@main
struct ${NAME}App: App {
    var body: some Scene {
        WindowGroup {
            StartAnsicht()
        }
    }
}
EOF

cat > "$NAME/App/StartAnsicht.swift" <<EOF
// $ANZEIGENAME – Startansicht des Grundgerüsts (Phase P8).

import SwiftUI

/// Enthält die Angaben, die das Grundgerüst anzeigt.
enum AppInfo {
    /// Name der App, so wie er auf dem Bildschirm steht.
    static let anzeigename = "$ANZEIGENAME"
}

/// Zeigt im Grundgerüst nur den Namen der App.
struct StartAnsicht: View {
    var body: some View {
        Text(AppInfo.anzeigename)
            .font(.largeTitle)
            .accessibilityIdentifier("app-name")
            .padding()
    }
}

#Preview {
    StartAnsicht()
}
EOF

cat > "${NAME}Tests/${NAME}Tests.swift" <<EOF
// Logik-Tests für $ANZEIGENAME (Swift Testing) – Grundgerüst aus Phase P8.

import Testing
@testable import $NAME

@Test func anzeigenameStimmt() {
    #expect(AppInfo.anzeigename == "$ANZEIGENAME")
}
EOF

cat > "${NAME}UITests/${NAME}UITests.swift" <<EOF
// Oberflächen-Tests für $ANZEIGENAME (XCTest) – Grundgerüst aus Phase P8.

import XCTest

final class ${NAME}UITests: XCTestCase {
    @MainActor
    func testStartansichtZeigtAppNamen() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["app-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["app-name"].label, "$ANZEIGENAME")
    }
}
EOF

# ---------- Projekt und Ziele ----------
xcrun xcodeproj init "$PROJEKT" >/dev/null
# Entwicklungssprache Deutsch (Wochentage, Uhrzeiten und Systemtexte auf Deutsch)
sed -i '' 's/"development": "en",/"development": "de",/' "$PROJEKT/project.xcproj"
xp target add "$NAME" --product-type application
xp target add "${NAME}Tests" --product-type unit-test-bundle
xp target add "${NAME}UITests" --product-type ui-test-bundle
xp target add-dependency "${NAME}Tests" "$NAME"
xp target add-dependency "${NAME}UITests" "$NAME"

for gruppe in "$NAME" "${NAME}Tests" "${NAME}UITests"; do
    # Übliche Bauschritte, wie Xcode sie beim Anlegen eines Ziels erzeugt
    xp target phase add --target "$gruppe" sources
    xp target phase add --target "$gruppe" frameworks
    xp target phase add --target "$gruppe" resources
    xp group add "$gruppe" --filesystem-path "$gruppe"
    xp group include --group "$gruppe" --target "$gruppe"
done

# ---------- Einstellungen für alle Ziele (Projektebene) ----------
setze SDKROOT auto
setze SUPPORTED_PLATFORMS "iphoneos iphonesimulator macosx"
setze SUPPORTS_MACCATALYST NO
setze SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD NO
setze TARGETED_DEVICE_FAMILY "1,2"
setze IPHONEOS_DEPLOYMENT_TARGET "$MINDESTVERSION"
setze MACOSX_DEPLOYMENT_TARGET "$MINDESTVERSION"
setze SWIFT_VERSION 6.0
setze SWIFT_STRICT_CONCURRENCY complete
setze SWIFT_TREAT_WARNINGS_AS_ERRORS NO
setze ALWAYS_SEARCH_USER_PATHS NO
setze CODE_SIGN_STYLE Automatic
# Ohne bezahltes Entwicklerkonto: lokal signieren („Sign to Run Locally“, O16)
setze "CODE_SIGN_IDENTITY[sdk=macosx*]" "-"
setze MARKETING_VERSION 0.1
setze CURRENT_PROJECT_VERSION 1
setze ENABLE_USER_SCRIPT_SANDBOXING YES
setze DEBUG_INFORMATION_FORMAT dwarf --config Debug
setze SWIFT_OPTIMIZATION_LEVEL "-Onone" --config Debug
setze SWIFT_ACTIVE_COMPILATION_CONDITIONS DEBUG --config Debug
setze ONLY_ACTIVE_ARCH YES --config Debug
setze ENABLE_TESTABILITY YES --config Debug
setze SWIFT_COMPILATION_MODE wholemodule --config Release

# ---------- App ----------
setze PRODUCT_BUNDLE_IDENTIFIER "$PRAEFIX.$KENNUNG" --target "$NAME"
setze INFOPLIST_KEY_CFBundleDisplayName "$ANZEIGENAME" --target "$NAME"
setze INFOPLIST_KEY_UIApplicationSceneManifest_Generation YES --target "$NAME"
setze INFOPLIST_KEY_UILaunchScreen_Generation YES --target "$NAME"
setze INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight" --target "$NAME"
setze INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight" --target "$NAME"
setze INFOPLIST_KEY_LSApplicationCategoryType "public.app-category.lifestyle" --target "$NAME"
setze ENABLE_APP_SANDBOX YES --target "$NAME"
setze ENABLE_HARDENED_RUNTIME YES --target "$NAME"
setze ENABLE_PREVIEWS YES --target "$NAME"
# Der Mac braucht das für „Sichern unter …“ und „Öffnen …“ (Sicherung, Import); nur vom Nutzer gewählte Dateien.
setze ENABLE_USER_SELECTED_FILES readwrite --target "$NAME"
setze_liste "LD_RUNPATH_SEARCH_PATHS[sdk=macosx*]" --target "$NAME" -- "\$(inherited)" "@executable_path/../Frameworks"
setze_liste LD_RUNPATH_SEARCH_PATHS --target "$NAME" -- "\$(inherited)" "@executable_path/Frameworks"

# ---------- Logik-Tests ----------
setze PRODUCT_BUNDLE_IDENTIFIER "$PRAEFIX.$KENNUNG.tests" --target "${NAME}Tests"
setze TEST_HOST "\$(BUILT_PRODUCTS_DIR)/$NAME.app/\$(BUNDLE_EXECUTABLE_FOLDER_PATH)/$NAME" --target "${NAME}Tests"
setze BUNDLE_LOADER "\$(TEST_HOST)" --target "${NAME}Tests"

# ---------- Oberflächen-Tests ----------
setze PRODUCT_BUNDLE_IDENTIFIER "$PRAEFIX.$KENNUNG.uitests" --target "${NAME}UITests"
setze TEST_TARGET_NAME "$NAME" --target "${NAME}UITests"

# ---------- Gemeinsames Schema (Bauen, Starten, beide Test-Arten) ----------
# Das Schema liegt in xcshareddata und wird mit Git geteilt, damit Prüfskript,
# GitHub-Prüfung und Xcode dieselben Tests ausführen.
kennung_von() { # Ziel-Kennung aus project.xcproj lesen
    python3 -c '
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"\"name\": \"" + re.escape(sys.argv[2]) + r"\",\s*\"id\": \"([0-9A-F]{24})\"", text)
print(m.group(1) if m else sys.exit("Ziel nicht gefunden: " + sys.argv[2]))
' "$PROJEKT/project.xcproj" "$1"
}
ID_APP="$(kennung_von "$NAME")"
ID_TESTS="$(kennung_von "${NAME}Tests")"
ID_UITESTS="$(kennung_von "${NAME}UITests")"

ref() { # BlueprintIdentifier BuildableName BlueprintName
    cat <<XML
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "$1"
               BuildableName = "$2"
               BlueprintName = "$3"
               ReferencedContainer = "container:$PROJEKT">
            </BuildableReference>
XML
}

mkdir -p "$PROJEKT/xcshareddata/xcschemes"
cat > "$PROJEKT/xcshareddata/xcschemes/$NAME.xcscheme" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "2720"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
$(ref "$ID_APP" "$NAME.app" "$NAME")
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO"
            parallelizable = "YES">
$(ref "$ID_TESTS" "${NAME}Tests.xctest" "${NAME}Tests")
         </TestableReference>
         <TestableReference
            skipped = "NO">
$(ref "$ID_UITESTS" "${NAME}UITests.xctest" "${NAME}UITests")
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
$(ref "$ID_APP" "$NAME.app" "$NAME")
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
$(ref "$ID_APP" "$NAME.app" "$NAME")
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
XML

echo "Angelegt: $ZIEL/$PROJEKT (Kennung $PRAEFIX.$KENNUNG)"
