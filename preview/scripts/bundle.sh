#!/bin/zsh
# Builds the release binary and assembles preview/build/Zembil.app with Sparkle in Contents/Frameworks, signed with the
# Apple Development identity and the hardened runtime (docs/v2/updates.md).
# Usage: preview/scripts/bundle.sh
#   CHANNEL=development (default) | release | none   where the build looks for updates: the local dev feed that
#                                                    dev-publish.sh fills, the website's appcast, or nowhere
#   MARKETING_VERSION=1.0.0    CFBundleShortVersionString (default: bundle/Info.plist's)
#   BUILD_NUMBER=…             CFBundleVersion (default: scripts/build-number.sh, UTC YYYYMMDDHHMM, always increasing)
#   DEV_FEED_FOLDER=…          the development feed's folder (default ~/Library/Application Support/Zembil/DevChannel)
#   SIGN_IDENTITY=…            codesign identity (default "Apple Development"; release.sh passes the Developer ID certificate's SHA-1 or "-")
#   SIGN_TIMESTAMP=1           a secure timestamp from Apple (needs the network; notarization requires it)
#   OUT=…                      the folder of Zembil.app (default preview/build)
set -euo pipefail
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}

root=${0:A:h:h}
app="${OUT:-$root/build}/Zembil.app"
identity=${SIGN_IDENTITY:-Apple Development}
channel=${CHANNEL:-development}
releaseFeed=https://zembil.halil.works/appcast.xml
# The last number this checkout gave out; a stamp, so that a build never gets a number below an earlier one.
stamp="$root/build/.build-number"
case $channel in development|release|none) ;; *) echo "CHANNEL must be development, release or none: $channel" >&2; exit 1 ;; esac

cd "$root"
swift build -c release --product TerminalPreview
bin=$(swift build -c release --show-bin-path)

# A running copy keeps its old files; replacing a bundle under a live process breaks its signature.
if pgrep -qf "^$app/Contents/MacOS/Zembil"; then
  echo "Zembil is running from $app. Quit it first (menu: Zembil’den Çık; an agent's copy: 'ctl preview quit')." >&2
  exit 1
fi

previous=()
[[ -f $stamp ]] && previous+=("$(<"$stamp")")
[[ -f "$app/Contents/Info.plist" ]] && previous+=("$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$app/Contents/Info.plist" 2>/dev/null || true)")
build=${BUILD_NUMBER:-$("$root/scripts/build-number.sh" "${previous[@]}")}
[[ $build =~ '^[0-9]{1,18}$' ]] || { echo "BUILD_NUMBER must be a number: $build" >&2; exit 1; }

rm -rf "${app:?}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Licenses" "$app/Contents/Frameworks"
cp "$root/bundle/Info.plist" "$app/Contents/Info.plist"
plist() { /usr/libexec/PlistBuddy -c "$1" "$app/Contents/Info.plist"; }
plist "Set :CFBundleVersion $build"
[[ -n ${MARKETING_VERSION:-} ]] && plist "Set :CFBundleShortVersionString $MARKETING_VERSION"
# Which commit this is (dev-publish.sh writes the changes since the previous build into the feed's notes).
commit=$(git -C "$root" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)
[[ -n $(git -C "$root" status --porcelain 2>/dev/null) ]] && commit+="-dirty"
plist "Add :ZembilCommit string $commit"
case $channel in
  release)
    plist "Add :ZembilUpdateChannel string release"
    plist "Add :SUFeedURL string $releaseFeed" ;;
  development)
    plist "Add :ZembilUpdateChannel string development"
    [[ -n ${DEV_FEED_FOLDER:-} ]] && plist "Add :ZembilDevFeedFolder string ${DEV_FEED_FOLDER:A}"
    # The dev feed is plain HTTP on 127.0.0.1 (UpdateKit's DevFeedServer); release builds read only HTTPS.
    plist "Add :NSAppTransportSecurity dict"
    plist "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" ;;
  none) ;;
esac
cp "$root/Resources/Zembil.icns" "$root/Resources/Assets.car" "$app/Contents/Resources/"
cp "$bin/TerminalPreview" "$app/Contents/MacOS/Zembil"
strip -S -x "$app/Contents/MacOS/Zembil"
# The binary finds Sparkle through @executable_path/../Frameworks (Package.swift); the build folder's own paths go.
for rpath in $(otool -l "$app/Contents/MacOS/Zembil" | awk '/cmd LC_RPATH/ { getline; getline; print $2 }'); do
  [[ $rpath == /* ]] && install_name_tool -delete_rpath "$rpath" "$app/Contents/MacOS/Zembil"
done
# Sparkle, without its XPC services: only sandboxed apps need them (Zembil is not sandboxed).
sparkle="$app/Contents/Frameworks/Sparkle.framework"
ditto "$bin/Sparkle.framework" "$sparkle"
rm -rf "$sparkle/Versions/B/XPCServices" "$sparkle/XPCServices"
# SwiftPM resource bundles: the wrapper looks for them in Contents/Resources first.
for resources in "$bin"/*.bundle(N); do cp -R "$resources" "$app/Contents/Resources/"; done
# Info.plist texts in every shipped language (docs/v2/i18n.md); a broken file would show the English text silently.
for lproj in "$root"/bundle/Localization/*.lproj(N); do
  plutil -lint -s "$lproj/InfoPlist.strings"
  cp -R "$lproj" "$app/Contents/Resources/"
done
# Every licence the app owes in its binary form (NOTICE): Zembil's own LICENSE and NOTICE, the texts About shows, and those
# of the libraries and fonts Ghostty's libghostty is built with. AboutKit's copies equal their package files byte for byte
# (AboutKitTests), so libghostty-spm.txt and themes.txt stand for LICENSE-libghostty-spm and LICENSE-themes.
cp "$root/../LICENSE" "$root/../NOTICE" "$app/Contents/Resources/Licenses/"
cp "$root"/Sources/AboutKit/Licenses/*.txt "$root"/Resources/Licenses/*.txt "$app/Contents/Resources/Licenses/"
# The developer's picture for "Zembil Hakkında", when there is one (docs/v2/about.md); without it the page draws a monogram.
for portrait in "$root"/Resources/developer.*(N); do cp "$portrait" "$app/Contents/Resources/"; done

# Inside out, each with the hardened runtime: Sparkle's helper tool and app, the framework, then Zembil (sign-app.sh,
# which release.sh uses too, checks every piece and runs codesign --verify --strict --deep).
timestamp=()
[[ ${SIGN_TIMESTAMP:-0} == 1 ]] && timestamp=(--timestamp)
"$root/scripts/sign-app.sh" "$app" "$identity" "${timestamp[@]}"
mkdir -p "${stamp:h}"
echo "$build" >| "$stamp"
echo "$app"
