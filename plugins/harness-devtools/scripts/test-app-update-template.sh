#!/usr/bin/env bash
# The update-prompt template updates a real sandboxed app, and leaves it alone when an update must be refused (#122).
# It makes a project with app-tools, adds the template with the current release of Sparkle, builds the versions, and
# serves them from this Mac. The app presses its own buttons and has no window; no key is stored in the keychain.
# Needs Xcode, XcodeGen, the network, and about three minutes. KEEP=1 keeps the working folder.
#
# spectra-scenario: app-templates / Update of a sandboxed app / updates that are refused
# spectra-scenario: app-templates / Work before the restart / one second of work
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); PLUGIN=$(dirname "$HERE"); TEMPLATE="$PLUGIN/templates/app/update-prompt"
T=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/app-update.XXXXXX")" && pwd -P); F=0; SERVER=; STREAM=
LOG=org.example.harness-devtools.update-template
# A new identifier each time: macOS asks the user before an app with another signature may use the folder of the last one.
ID=$LOG.run$$
finish() {
  [ -z "$SERVER" ] || kill "$SERVER" 2>/dev/null; [ -z "$STREAM" ] || kill "$STREAM" 2>/dev/null
  rm -rf "$HOME/Library/Containers/${ID:?}" "$HOME/Library/Containers/${ID:?}.other"
  if [ -n "${KEEP:-}" ]; then echo "kept: $T"; else rm -rf "$T"; fi
}
trap finish EXIT
ok() { if [ "$2" = 0 ]; then echo "  ✓ $1"; else echo "  ✗ $1"; [ -z "${3:-}" ] || printf '%s\n' "$3" | tail -25 | sed 's/^/      /'; F=$((F+1)); fi; }
stop() { echo "app update template: $1"; exit 1; }

VERSION=$(gh api repos/sparkle-project/Sparkle/releases/latest --jq .tag_name) || stop "the version of Sparkle could not be looked up"
echo "  Sparkle $VERSION"

# --- Keys, in files of this test only
cat > "$T/key.swift" <<'S'
import CryptoKit
import Foundation
let key = Curve25519.Signing.PrivateKey()
try Data(key.rawRepresentation.base64EncodedString().utf8).write(to: URL(filePath: CommandLine.arguments[1]))
print(key.publicKey.rawRepresentation.base64EncodedString())
S
PUBLIC=$(xcrun swift "$T/key.swift" "$T/right.key") && xcrun swift "$T/key.swift" "$T/other.key" >/dev/null || stop "no keys"

# --- The project: what app-create makes, and the template as its README says
app_tools() { xcrun swift run -c release --package-path "$PLUGIN/app-tools" --scratch-path "$HOME/Library/Caches/harness-devtools/app-tools" app-tools "$@"; }
app_tools new-project --templates "$PLUGIN/templates/app" --output "$T/app" --name Demo --bundle-id "$ID" --platforms iOS,macOS >/dev/null 2>"$T/new.log" \
  || stop "no project: $(tail -3 "$T/new.log")"
cd "$T/app" || exit 1
cp "$TEMPLATE"/*.swift Demo/ && cp "$TEMPLATE/Update-Info.plist" "$TEMPLATE/Update.entitlements" . || stop "the template is not complete"
sed -e "s|{{NAME}}|Demo|g" -e "s|{{SPARKLE_VERSION}}|$VERSION|" -e "s|{{FEED_URL}}|https://example.org/appcast.xml|" -e "s|{{PUBLIC_KEY}}|$PUBLIC|" \
  "$TEMPLATE/update-prompt.yml.template" > update-prompt.yml || stop "the template is not complete"
printf 'include:\n  - update-prompt.yml\n' >> project.yml
# Only this test: the feed comes from this Mac without TLS, and the app has no icon in the Dock.
/usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" -c "Add :LSUIElement bool true" Update-Info.plist
cat > Demo/DemoApp.swift <<'S'
import SwiftUI
#if os(macOS)
import OSLog
import Sparkle

nonisolated func say(_ text: String) {
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    Logger(subsystem: "org.example.harness-devtools.update-template", category: "test")
        .notice("[build \(build, privacy: .public)] \(text, privacy: .public)")
}

@MainActor func finishWork() async {
    say("work started")
    try? await Task.sleep(for: .seconds(1))
    say("work ended")
}

final class Delegate: NSObject, NSApplicationDelegate {
    private var updater: AppUpdater?

    func applicationDidFinishLaunching(_ notification: Notification) {
        say("launched")
        guard CommandLine.arguments.contains("-check") else {
            return DispatchQueue.main.asyncAfter(deadline: .now() + 1) { NSApp.terminate(nil) }
        }
        let updater = AppUpdater(finishWork: finishWork, userDriver: Clicker())
        self.updater = updater
        say("can check: \(updater.canCheck)")
        updater.check()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { say("can check while checking: \(updater.canCheck)") }
    }
}

@main struct DemoApp: App {
    @NSApplicationDelegateAdaptor private var delegate: Delegate
    var body: some Scene { Settings { ContentView() } }
}

/// The way of the README. Only compiled.
struct AsInTheReadme: App {
    @State private var updater = AppUpdater(finishWork: finishWork)
    var body: some Scene {
        WindowGroup { ContentView() }
            .commands { CommandGroup(after: .appInfo) { CheckForUpdatesButton(updater: updater) } }
    }
}

/// Agrees to everything.
final class Clicker: NSObject, SPUUserDriver {
    private func end(_ text: String, _ acknowledge: () -> Void) { say(text); acknowledge(); NSApp.terminate(nil) }
    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) { end("asked for permission to check") {} }
    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {}
    func showUpdateFound(with item: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void) { say("found \(item.versionString)"); reply(.install) }
    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {}
    func showUpdateNotFoundWithError(_ error: any Error, acknowledgement: @escaping () -> Void) { end("nothing newer", acknowledgement) }
    func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) { end("refused: \(error as NSError)", acknowledgement) }
    func showDownloadInitiated(cancellation: @escaping () -> Void) {}
    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {}
    func showDownloadDidReceiveData(ofLength length: UInt64) {}
    func showDownloadDidStartExtractingUpdate() {}
    func showExtractionReceivedProgress(_ progress: Double) {}
    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) { say("ready"); reply(.install) }
    func showInstallingUpdate(withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void) {}
    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) { acknowledgement() }
    func dismissUpdateInstallation() {}
}
#else
@main struct DemoApp: App { var body: some Scene { WindowGroup { ContentView() } } }
#endif
S
xcodegen generate -q || stop "XcodeGen refused the project"

# Xcode looks in the keychain for a password of github.com before it downloads a package, and waits for an answer.
build() {   # build <folder> <build number> <bundle id>
  xcodebuild build -quiet -packageAuthorizationProvider netrc -project Demo.xcodeproj -scheme Demo -configuration Release -destination 'generic/platform=macOS' \
    -derivedDataPath "$T/derived" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= ENABLE_HARDENED_RUNTIME=NO \
    CURRENT_PROJECT_VERSION="$2" PRODUCT_BUNDLE_IDENTIFIER="$3" 2>&1 && mkdir -p "$T/$1" && ditto "$T/derived/Build/Products/Release/Demo.app" "$T/$1/Demo.app"
}
out=$(build two 2 "$ID"); rc=$?; ok "a sandboxed app builds with the template" $rc "$out"; [ $rc = 0 ] || exit 1
! grep -E '(AppUpdater|CheckForUpdatesButton)\.swift.*warning:' <<<"$out" >/dev/null; ok "without a warning from the template" $? "$out"
codesign -d --entitlements - --xml "$T/two/Demo.app" 2>/dev/null | grep -q 'com.apple.security.app-sandbox'; ok "it has the sandbox" $?
out=$(xcodebuild build -quiet -packageAuthorizationProvider netrc -project Demo.xcodeproj -scheme Demo -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$T/derived" CODE_SIGNING_ALLOWED=NO 2>&1); ok "the same target builds for iOS" $? "$out"
IOS="$T/derived/Build/Products/Debug-iphonesimulator/Demo.app"
[ -d "$IOS" ] && [ -z "$(find "$IOS" -name '*Sparkle*')" ] && ! plutil -p "$IOS/Info.plist" | grep -q SUFeedURL; ok "and has nothing of the updater there" $?
out=$(build three 3 "$ID" && build one 1 "$ID" && build other 3 "$ID.other"); ok "the other versions build" $? "$out"
[ $F = 0 ] || exit 1
BIN="$T/derived/SourcePackages/artifacts/sparkle/Sparkle/bin"

# --- A server on this Mac, and what the app says
PORT=$(python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
mkdir -p "$T/served" "$T/home"
python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$T/served" >/dev/null 2>&1 & SERVER=$!
/usr/bin/log stream --style compact --predicate "subsystem == \"$LOG\"" > "$T/events.log" 2>/dev/null & STREAM=$!
sleep 2
serve() {   # serve <folder with the app> <key>
  rm -rf "$T/served"/* && ditto -c -k --sequesterRsrc --keepParent "$T/$1/Demo.app" "$T/served/Demo.zip"
  CFFIXED_USER_HOME="$T/home" "$BIN/generate_appcast" --ed-key-file "$T/$2.key" --download-url-prefix "http://127.0.0.1:$PORT/" -o "$T/served/appcast.xml" "$T/served" 2>&1
}
fingerprint() { (cd "$1" && find . -type f -print0 | sort -z | xargs -0 shasum -a 256 | shasum -a 256; codesign -dvvv . 2>&1 | grep '^CDHash='); }
events() { tail -n +"$MARK" "$T/events.log" | sed 's/^.*\[build/[build/'; }
said() { for _ in $(seq 1 "$2"); do events | grep -qF "$1" && return 0; sleep 0.5; done; return 1; }
start() { MARK=$(($(wc -l < "$T/events.log") + 1)); open -g -n "$T/installed/Demo.app" --args "$@"; }
check() { start -check -SUFeedURL "http://127.0.0.1:$PORT/appcast.xml"; }
ended() { for _ in $(seq 1 40); do pgrep -f "$T/installed/Demo.app/Contents/MacOS/Demo" >/dev/null || return 0; sleep 0.5; done; return 1; }
install() { rm -rf "$T/installed" && mkdir "$T/installed" && ditto "$T/$1/Demo.app" "$T/installed/Demo.app"; }

install one; start; said '[build 1] launched' 60; ok "the app opens" $? "$(events)"; [ $F = 0 ] || exit 1; ended

# --- The update
out=$(serve two right); ok "the feed is made" $? "$out"
grep -q 'sparkle:bundleIdentifier' "$T/served/appcast.xml" && grep -q 'edSignature' "$T/served/appcast.xml"; ok "it is signed and names the app" $? "$(cat "$T/served/appcast.xml")"
install one; check
said '[build 2] launched' 120; ok "the app is updated and opened again" $? "$(events)"; ended
said '[build 1] can check: true' 1 && said 'can check while checking: false' 1; ok "the button works, except during a check" $? "$(events)"
[ "$(fingerprint "$T/installed/Demo.app")" = "$(fingerprint "$T/two/Demo.app")" ]; ok "it is the version that was released" $?
[ "$(events | grep -n 'work ended' | cut -d: -f1)" -lt "$(events | grep -n 'build 2] launched' | cut -d: -f1)" ] 2>/dev/null; ok "after it had finished its work" $? "$(events)"

# --- Updates that are refused
refuse() {   # refuse <name> <installed version> <its build> <what the app says>
  install "$2"; before=$(fingerprint "$T/installed/Demo.app"); check
  said "$4" 120; ok "$1: refused" $? "$(events)"; ended
  [ "$(fingerprint "$T/installed/Demo.app")" = "$before" ] && ! events | grep -q 'work started'; ok "$1: the app is unchanged" $? "$(events)"
  start; said "[build $3] launched" 40; ok "$1: and still opens" $? "$(events)"; ended
}
serve two right >/dev/null; sed -i '' 's|<title>0\.1\.0</title>|<title>0.1.9</title>|' "$T/served/appcast.xml"; grep -q '0\.1\.9' "$T/served/appcast.xml" || stop "the feed was not changed"
refuse "a feed changed after signing" one 1 "The update feed is improperly signed"
serve two right >/dev/null; python3 -I -c 'import sys
f = open(sys.argv[1], "r+b"); f.seek(5000); b = f.read(1); f.seek(5000); f.write(bytes([b[0] ^ 1]))' "$T/served/Demo.zip"
refuse "an archive changed after signing" one 1 "The update is improperly signed"
serve two other >/dev/null; [ -f "$T/served/appcast.xml" ] || stop "no feed with the other key"
refuse "another key" one 1 "The update feed is improperly signed"
serve other right >/dev/null; refuse "a feed for another app" one 1 "no sparkle:bundleIdentifier element in the feed matches"
serve one right >/dev/null; refuse "the installed version" one 1 "nothing newer"
serve two right >/dev/null; refuse "an older version" three 3 "nothing newer"
[ $F = 0 ] && echo "app update template: passed"; [ $F = 0 ]
