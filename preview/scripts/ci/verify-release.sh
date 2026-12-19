#!/bin/bash
# Checks what release.sh left in its folder before anything of it is published (docs/ci.md), and writes SHA256SUMS.txt
# next to it: the app (version, channel, feed, bundle id, signature, entitlements), the DMG and the update archive, the
# appcast's top item against the archive, and the cask against the DMG. A real release also needs Developer ID with a
# timestamp, the hardened runtime, stapled tickets and Gatekeeper's yes for the app and the DMG.
#
# Usage: preview/scripts/ci/verify-release.sh <dist folder> --version V [--bundle-id ID] [--repo OWNER/NAME] [--dry-run]
#   --bundle-id ID   the CFBundleIdentifier the release must carry (default works.halil.zembil, bundle/Info.plist)
#   --repo R         the GitHub repository the appcast and the cask point at (default haliloncen/zembil)
#   --dry-run        the folder comes from `release.sh --dry-run`: ad hoc signatures, no tickets, maybe no appcast
#                    (works locally, without any secret)
set -euo pipefail

dist="" version="" bundleID=works.halil.zembil repo=haliloncen/zembil dryRun=0
while (( $# )); do
  case $1 in
    --version) version=${2:?}; shift 2 ;;
    --bundle-id) bundleID=${2:?}; shift 2 ;;
    --repo) repo=${2:?}; shift 2 ;;
    --dry-run) dryRun=1; shift ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "verify-release: unknown option $1" >&2; exit 2 ;;
    *) [[ -z $dist ]] || { echo "verify-release: one folder" >&2; exit 2; }; dist=${1%/}; shift ;;
  esac
done
[[ -d $dist && -n $version ]] || { echo "Usage: $(basename "$0") <dist folder> --version V [--bundle-id ID] [--repo R] [--dry-run]" >&2; exit 2; }

failures=0
fail() { echo "   FAIL $*" >&2; [[ -n ${GITHUB_ACTIONS:-} ]] && echo "::error title=verify-release::$*"; failures=$((failures + 1)); }
warn() { echo "   warn $*"; [[ -n ${GITHUB_ACTIONS:-} ]] && echo "::warning title=verify-release::$*"; return 0; }
ok() { echo "   ok   $*"; }
# expect <ok text> <failure text> <command …>: a check that counts, without A && B || C.
expect() {
  local good=$1 bad=$2
  shift 2
  if "$@"; then ok "$good"; else fail "$bad"; fi
}
# like <text> <glob>: the text matches the glob (unquoted on purpose: the pattern is a glob).
# shellcheck disable=SC2254
like() { case $1 in $2) return 0 ;; esac; return 1; }

scripts=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
app="$dist/Zembil.app" dmg="$dist/Zembil-$version.dmg" zip="$dist/Zembil-$version.zip"
feed="$dist/appcast.xml" cask="$dist/zembil.rb"
siteFeed=https://zembil.halil.works/appcast.xml

echo "==> Verify $dist (Zembil $version$( ((dryRun)) && echo ", dry run"))"
for f in "$app" "$dmg" "$zip" "$cask"; do [[ -e $f ]] || fail "missing ${f##*/}"; done
(( failures == 0 )) || exit 1

key() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Contents/Info.plist" 2>/dev/null || true; }
build=$(key CFBundleVersion)
expect "version $version (build $build)" "the app's version is $(key CFBundleShortVersionString), not $version" \
  test "$(key CFBundleShortVersionString)" = "$version"
expect "release channel" "not a release-channel build (ZembilUpdateChannel)" test "$(key ZembilUpdateChannel)" = release
expect "feed $siteFeed" "SUFeedURL is not $siteFeed" test "$(key SUFeedURL)" = "$siteFeed"
expect "SUPublicEDKey present" "no SUPublicEDKey" test -n "$(key SUPublicEDKey)"
# Since 1.0.0 every build has the release id (bundle/Info.plist), so a dry run is held to it as well.
actualID=$(key CFBundleIdentifier)
expect "bundle id $actualID" "bundle id is ${actualID:-missing}, not $bundleID" test "$actualID" = "$bundleID"

expect "codesign --verify --strict --deep" "codesign --verify --strict --deep fails for the app" codesign --verify --strict --deep "$app"
details=$(codesign --display --verbose=2 "$app" 2>&1)
expect "hardened runtime" "the app lacks the hardened runtime" like "$details" '*flags=*runtime*'
# What a terminal needs under the hardened runtime (sign-app.sh): exactly bundle/Zembil.entitlements, normalised by plutil.
wantEntitlements=$(plutil -convert xml1 -o - "$scripts/../bundle/Zembil.entitlements" 2>/dev/null || true)
haveEntitlements=$( (codesign --display --entitlements - --xml "$app" 2>/dev/null || true) | plutil -convert xml1 -o - - 2>/dev/null || true)
same() { [[ -n $1 && $1 == "$2" ]]; }
expect "entitlements of bundle/Zembil.entitlements (Apple Events, microphone, camera)" \
  "the app's entitlements are not those of bundle/Zembil.entitlements" same "$wantEntitlements" "$haveEntitlements"
# The binary form carries its licences (bundle.sh): Zembil's LICENSE and NOTICE and every text NOTICE names.
licences="$app/Contents/Resources/Licenses"
expect "licences in the app (LICENSE, NOTICE, $(find "$licences" -type f 2>/dev/null | wc -l | tr -d ' ') files)" \
  "the app lacks Contents/Resources/Licenses/LICENSE, NOTICE or libxev.txt" test -s "$licences/LICENSE" -a -s "$licences/NOTICE" -a -s "$licences/libxev.txt"
if (( dryRun )); then
  if like "$details" '*Signature=adhoc*'; then ok "signed ad hoc (dry run)"; else warn "a dry run is expected to be signed ad hoc"; fi
else
  authority=$(printf '%s\n' "$details" | sed -n 's/^Authority=//p' | head -1)
  expect "$authority" "signed by '${authority:-nobody}', not Developer ID Application" like "$authority" 'Developer ID Application:*'
  expect "secure timestamp" "no secure timestamp (notarization requires one)" like "$details" '*Timestamp=*'
  expect "app ticket stapled" "no stapled ticket on the app" xcrun stapler validate -q "$app"
  expect "DMG ticket stapled" "no stapled ticket on the DMG" xcrun stapler validate -q "$dmg"
  expect "Gatekeeper accepts the app" "spctl rejects the app" spctl --assess --type execute "$app"
  expect "Gatekeeper accepts the DMG" "spctl rejects the DMG" spctl --assess --type open --context context:primary-signature "$dmg"
fi
expect "DMG signature" "the DMG is not signed" codesign --verify "$dmg"
listing=$(unzip -l "$zip")
expect "update archive holds Zembil.app" "${zip##*/} does not hold Zembil.app" like "$listing" '* Zembil.app/Contents/Info.plist*'

length=$(stat -f %z "$zip")
if [[ -f $feed ]]; then
  if python3 -I - "$feed" "$version" "$build" "https://github.com/$repo/releases/download/v$version/Zembil-$version.zip" "$length" <<'PY'
import sys
import xml.etree.ElementTree as ET

path, version, build, url, length = sys.argv[1:]
SP = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
item = ET.parse(path).getroot().find("./channel/item")
enclosure = item.find("enclosure") if item is not None else None
problems = []
if item is None or enclosure is None:
    problems.append("no item with an enclosure")
else:
    for what, got, want in [("version", item.findtext(SP + "shortVersionString"), version),
                            ("build", item.findtext(SP + "version"), build),
                            ("url", enclosure.get("url"), url),
                            ("length", enclosure.get("length"), length)]:
        if got != want:
            problems.append(f"{what} is {got!r}, expected {want!r}")
    if not enclosure.get(SP + "edSignature"):
        problems.append("no sparkle:edSignature")
for p in problems:
    print(f"   appcast: {p}", file=sys.stderr)
sys.exit(1 if problems else 0)
PY
  then ok "appcast top item: $version ($build), signed, url and length match"; else fail "appcast.xml's top item does not match"; fi
elif (( dryRun )); then
  warn "no appcast.xml (a dry run signs the update only with a test key)"
else
  fail "no appcast.xml"
fi

sha=$(shasum -a 256 "$dmg" | awk '{ print $1 }')
expect "cask version $version" "zembil.rb is not version $version" grep -q "^  version \"$version\"$" "$cask"
expect "cask sha256 is the DMG's" "zembil.rb's sha256 is not the DMG's ($sha)" grep -q "^  sha256 \"$sha\"$" "$cask"
expect "cask url in $repo" "zembil.rb does not download from github.com/$repo" grep -q "github.com/$repo/releases/download/" "$cask"
# Homebrew's own form, the symbol of the app's minimum macOS (`depends_on macos: :tahoe`, meaning that one or later).
# The older string form (">= :tahoe") is deprecated in Homebrew and would one day stop `brew install`.
minSystem=$(key LSMinimumSystemVersion)
if brewMacOS=$(python3 "$scripts/appcast.py" brew-macos "$minSystem" 2> /dev/null); then
  expect "cask depends_on macos: $brewMacOS" "zembil.rb lacks the line 'depends_on macos: $brewMacOS' (the app's minimum is macOS $minSystem)" \
    grep -qxF "  depends_on macos: $brewMacOS" "$cask"
else
  fail "Homebrew has no name for the app's LSMinimumSystemVersion '${minSystem:-none}' (scripts/appcast.py brew-macos)"
fi
if command -v ruby > /dev/null; then
  if ruby -c "$cask" > /dev/null 2>&1; then ok "cask is valid Ruby"; else fail "zembil.rb does not parse"; fi
else
  warn "no ruby here; the cask's syntax was not checked"
fi

if (( failures )); then
  echo "verify-release: $failures problem(s)" >&2
  exit 1
fi
(cd "$dist" && shasum -a 256 "Zembil-$version.dmg" "Zembil-$version.zip" > SHA256SUMS.txt)
ok "SHA256SUMS.txt written"
