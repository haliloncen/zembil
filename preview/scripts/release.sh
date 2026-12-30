#!/bin/zsh
# Makes a release of Zembil, locally, and uploads nothing (docs/v2/updates.md): a release build signed with Developer ID,
# notarized and stapled; the DMG; the update archive signed for Sparkle; the appcast with this release on top; the
# Homebrew cask. Everything lands in dist/<version>/. On GitHub, release.yml runs it and publishes the result (docs/ci.md);
# by hand, the last lines are the owner's own steps (checksums, GitHub release, website, tap), printed, never run.
#
# Usage: scripts/release.sh <version> [options]
#   --dry-run            no Apple: no notarization, no stapling, no timestamp; signed ad hoc ("-"), the commands that
#                        need Apple or the network printed instead. Signs the update only with --ed-key-file.
#   --notes FILE         the release notes (default docs/release-notes/<version>.md, Markdown)
#   --appcast FILE       the published appcast.xml to add this release to (default: a new one with this release)
#   --ed-key-file FILE   sign the update with this private EdDSA key file (default: the login keychain's, --account)
#   --account NAME       the keychain account of the update key (default zembil)
#   --identity NAME      the codesign identity (default: the first "Developer ID Application:" in the keychain); a full
#                        name is signed by its certificate's SHA-1, a 40-digit SHA-1 is used as it is
#   --app PATH           package this release build instead of building one (CHANNEL=release, this version); it is
#                        signed again inside out (scripts/sign-app.sh): Developer ID, or ad hoc in a dry run
#   --out DIR            where it goes (default dist/<version>, dist/<version>-dry-run for a dry run)
#   --keep N             releases kept in the appcast (default 10)
# Environment: TAP (default haliloncen/tap), GITHUB_REPO (default haliloncen/zembil), NOTARY_PROFILE (default zembil),
#   SPARKLE_BIN (default preview/.build/artifacts/sparkle/Sparkle/bin); for CI (docs/ci.md): NOTARY_KEY, NOTARY_KEY_ID,
#   NOTARY_ISSUER (an App Store Connect API key instead of the keychain profile), NOTARY_TIMEOUT (scripts/ci/notarize.sh),
#   DMG_LAYOUT=plain (no Finder layout)
set -euo pipefail
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}

root=${0:A:h:h}
repo=${root:h}
# The Homebrew tap, in this one place: "user/name" is the repository github.com/user/homebrew-name.
TAP=${TAP:-haliloncen/tap}
GITHUB_REPO=${GITHUB_REPO:-haliloncen/zembil}
export NOTARY_PROFILE=${NOTARY_PROFILE:-zembil}
sparkleBin=${SPARKLE_BIN:-$root/.build/artifacts/sparkle/Sparkle/bin}
siteFeed=https://zembil.halil.works/appcast.xml
tapRepo="${TAP%%/*}/homebrew-${TAP#*/}"

version="" dryRun=0 notes="" appcast="" keyFile="" account=zembil identity="" prebuilt="" out="" keep=10
while (( $# )); do
  case $1 in
    --dry-run) dryRun=1; shift ;;
    --notes) notes=$2; shift 2 ;;
    --appcast) appcast=$2; shift 2 ;;
    --ed-key-file) keyFile=$2; shift 2 ;;
    --account) account=$2; shift 2 ;;
    --identity) identity=$2; shift 2 ;;
    --app) prebuilt=${2%/}; shift 2 ;;
    --out) out=$2; shift 2 ;;
    --keep) keep=$2; shift 2 ;;
    -h|--help) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "release: unknown option $1" >&2; exit 2 ;;
    *) [[ -z $version ]] || { echo "release: one version" >&2; exit 2; }; version=$1; shift ;;
  esac
done
[[ $version =~ '^[0-9]+\.[0-9]+(\.[0-9]+)?$' ]] || { echo "Usage: release.sh <version, e.g. 1.0.0> [--dry-run] [options]" >&2; exit 2; }
notes=${notes:-$repo/docs/release-notes/$version.md}
[[ -f $notes ]] || { echo "release: no release notes: $notes" >&2; exit 1; }
[[ -z $appcast || -f $appcast ]] || { echo "release: no appcast at $appcast" >&2; exit 1; }
# Checked before the long build: on a fresh checkout SwiftPM has not fetched Sparkle's tools yet.
[[ -x $sparkleBin/sign_update ]] || { echo "release: no sign_update in $sparkleBin (in preview/: swift package --force-resolved-versions resolve, or swift build once)" >&2; exit 1; }
if (( dryRun )); then out=${out:-$repo/dist/$version-dry-run}; else out=${out:-$repo/dist/$version}; fi
out=${out:A}

step() { print -P "%B==> $*%b"; }
# Notarization: scripts/ci/notarize.sh sends the file, reads Apple's answer (not only notarytool's exit code), prints
# Apple's log on a refusal, and staples. Credentials: the keychain profile, or the API key of NOTARY_KEY (CI).
if [[ -n ${NOTARY_KEY:-} ]]; then notaryShown=(--key "$NOTARY_KEY" --key-id "<NOTARY_KEY_ID>"); else notaryShown=(--keychain-profile "$NOTARY_PROFILE"); fi
notarize() {  # notarize <file to send> <item to staple>
  if (( dryRun )); then
    outward xcrun notarytool submit "$1" "${notaryShown[@]}" --wait
    outward xcrun stapler staple "$2"
  else
    "$root/scripts/ci/notarize.sh" "$1" --staple "$2"
  fi
}
# What needs Apple or the network: run in a real release, printed in a dry run.
outward() {
  if (( dryRun )); then echo "   (dry run, not run) ${(q-)@}"; else "$@"; fi
}

# A dry run may be repeated: its folder is replaced. A real release never overwrites one.
if [[ -e $out ]]; then
  if (( dryRun )) && [[ ${out:t} == *-dry-run || -f $out/.zembil-release ]]; then
    rm -rf "${out:?}"
  else
    echo "release: $out exists; move it away first" >&2
    exit 1
  fi
fi
mkdir -p "$out"
touch "$out/.zembil-release"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/zembil-release.XXXXXX")
trap 'rm -rf "${tmp:?}"' EXIT

step "Identity"
found=$(security find-identity -v -p codesigning | sed -n 's/^ *[0-9]*) [0-9A-F]\{40\} "\(Developer ID Application: .*\)"$/\1/p' | head -1)
if (( dryRun )); then
  echo "   Developer ID in the keychain: ${found:-none}; a dry run signs ad hoc"
  identity="-"
  timestamp=0
else
  identity=${identity:-$found}
  [[ -n $identity ]] || { echo "release: no \"Developer ID Application:\" identity in the keychain (Xcode → Settings → Accounts → Manage Certificates)" >&2; exit 1; }
  # codesign reads a name in its arguments as Mac Roman unless the user's CoreFoundation text encoding is UTF-8, which a
  # CI runner (and `env -i`) does not have: the "Ö" in the Developer ID certificate's name became "√ñ" and matched no
  # certificate (the first v1.0.0 run). So codesign gets the certificate's SHA-1, which it takes as is ("forty
  # hexadecimal digits", man codesign), and sign-app.sh checks every piece against that hash.
  name=$identity certSha=""
  if [[ ! $identity =~ '^[0-9A-Fa-f]{40}$' ]]; then
    certSha=$(security find-identity -v -p codesigning | awk -v want="$identity" '{ h = $2; sub(/^ *[0-9]+\) [0-9A-F]+ "/, ""); sub(/"$/, ""); if ($0 == want) { print h; exit } }')
    if [[ -n $certSha ]]; then
      identity=$certSha
    elif [[ -n ${identity//[ -~]/} ]]; then
      echo "release: no identity named \"$identity\" in the keychain; give its SHA-1 (security find-identity -v -p codesigning)" >&2
      exit 1
    fi
  fi
  echo "   $name${certSha:+ (SHA-1 $certSha)}"
  timestamp=1
fi

step "Build"
app="$out/Zembil.app"
if [[ -n $prebuilt ]]; then
  ditto "$prebuilt" "$app"
else
  CHANNEL=release MARKETING_VERSION=$version SIGN_IDENTITY=$identity SIGN_TIMESTAMP=$timestamp OUT=$out "$root/scripts/bundle.sh"
fi
info="$app/Contents/Info.plist"
read_key() { /usr/libexec/PlistBuddy -c "Print :$1" "$info" 2>/dev/null || true; }
build=$(read_key CFBundleVersion) commit=$(read_key ZembilCommit) bundleID=$(read_key CFBundleIdentifier)
minSystem=$(read_key LSMinimumSystemVersion) publicKey=$(read_key SUPublicEDKey)
[[ $(read_key CFBundleShortVersionString) == $version ]] || { echo "release: the app's version is $(read_key CFBundleShortVersionString), not $version" >&2; exit 1; }
[[ $(read_key ZembilUpdateChannel) == release && $(read_key SUFeedURL) == $siteFeed ]] || { echo "release: not a release-channel build (CHANNEL=release)" >&2; exit 1; }
# The development builds' identifier before 1.0.0: a release under it would be another app than the one users have.
case $bundleID in
  ""|works.halil.terminal.preview) echo "release: the app's bundle identifier is ${bundleID:-missing}; releases are works.halil.zembil (bundle/Info.plist)" >&2; exit 1 ;;
esac
[[ $build =~ '^[0-9]+$' ]] || { echo "release: CFBundleVersion is not a build number: $build" >&2; exit 1; }
[[ -n $minSystem ]] || { echo "release: the app has no LSMinimumSystemVersion" >&2; exit 1; }
[[ -n $publicKey ]] || { echo "release: the app has no SUPublicEDKey; it would accept no update" >&2; exit 1; }
# The appcast's minimumSystemVersion and the cask's depends_on both come from the package.
brewMacOS=$(python3 "$root/scripts/appcast.py" brew-macos "$minSystem")
if [[ $commit == *-dirty ]]; then
  (( dryRun )) && echo "   note: built from uncommitted changes ($commit); a real release refuses that" || { echo "release: uncommitted changes ($commit); commit first" >&2; exit 1; }
fi
if [[ -n $prebuilt ]]; then
  # Every piece again, inside out (Sparkle's helper tool and app, the framework, Zembil): a nested piece that kept its
  # Apple Development signature without a timestamp would fail notarization. Ad hoc in a dry run.
  if (( timestamp )); then
    "$root/scripts/sign-app.sh" "$app" "$identity" --timestamp
  else
    "$root/scripts/sign-app.sh" "$app" "$identity"
  fi
fi
codesign --verify --strict --deep "$app"
echo "   Zembil $version ($build), $commit, macOS $minSystem or later"

step "Notarize the app"
ditto -c -k --keepParent "$app" "$tmp/Zembil-notarize.zip"
notarize "$tmp/Zembil-notarize.zip" "$app"
(( dryRun )) || spctl --assess --type execute --verbose=2 "$app"

step "Update archive"
archive="$out/Zembil-$version.zip"
ditto -c -k --keepParent "$app" "$archive"
length=$(stat -f %z "$archive")

step "DMG"
dmg="$out/Zembil-$version.dmg"
stage="$tmp/dmg"
mkdir -p "$stage/.background"
ditto "$app" "$stage/Zembil.app"
ln -s /Applications "$stage/Applications"
art=0
if swift "$root/packaging/dmg/background.swift" "$stage/.background/background.tiff" > /dev/null 2>&1; then art=1; else rm -rf "$stage/.background"; echo "   no background art (plain window)"; fi
if (( dryRun )); then
  # No mounting in a dry run: the DMG has the app, the Applications link and the art, but not Finder's window layout.
  hdiutil create -quiet -volname Zembil -srcfolder "$stage" -fs HFS+ -format ULFO "$dmg"
  echo "   (dry run) Finder's window layout is applied only in a real release"
else
  hdiutil create -quiet -volname Zembil -srcfolder "$stage" -fs HFS+ -format UDRW "$tmp/rw.dmg"
  device=$(hdiutil attach -readwrite -noverify -noautoopen "$tmp/rw.dmg" | awk '/\/Volumes\// { print $1; exit }')
  # Best effort: Finder lays out the window (it may ask once for permission to be controlled); a plain window otherwise.
  # At most two minutes: a Finder that waits for a permission nobody can give (a CI runner) must not hold the release.
  if (( art )) && [[ ${DMG_LAYOUT:-finder} != plain ]]; then
    perl -e 'alarm shift; exec @ARGV' 120 osascript "$root/packaging/dmg/layout.applescript" Zembil ||
      echo "   Finder did not lay out the window; the DMG stays plain"
  fi
  sync
  hdiutil detach -quiet "$device" || hdiutil detach -quiet -force "$device"
  hdiutil convert -quiet "$tmp/rw.dmg" -format ULFO -o "$dmg"
fi
if (( dryRun )); then
  codesign --force --timestamp=none --sign - "$dmg"
else
  codesign --force --timestamp --sign "$identity" "$dmg"
fi
notarize "$dmg" "$dmg"
sha=$(shasum -a 256 "$dmg" | awk '{ print $1 }')
echo "   $dmg ($sha)"

step "Sign the update"
signature=""
if [[ -n $keyFile ]]; then
  keyArgs=(--ed-key-file "$keyFile")
elif (( dryRun )); then
  keyArgs=()
  echo "   (dry run, not run) $sparkleBin/sign_update --account $account -p $archive"
  echo "   a dry run signs only with --ed-key-file (a test key); no appcast item without a signature"
else
  keyArgs=(--account "$account")
fi
if (( ${#keyArgs} )); then
  signature=$("$sparkleBin/sign_update" "${keyArgs[@]}" -p "$archive")
  "$sparkleBin/sign_update" "${keyArgs[@]}" --verify "$archive" "$signature" > /dev/null
  # Installed copies check it with the app's own key: a signature made with another key is caught now.
  if ! why=$(swift "$root/scripts/ed25519-verify.swift" "$publicKey" "$archive" "$signature" 2>&1 > /dev/null); then
    if (( dryRun )); then
      echo "   (dry run) the test key is not the app's SUPublicEDKey; a real release refuses that"
    else
      echo "release: the signing key is not the one the app carries (SUPublicEDKey $publicKey): $why" >&2
      exit 1
    fi
  else
    echo "   signed and verified against the app's SUPublicEDKey"
  fi
fi

step "Appcast"
feed="$out/appcast.xml"
python3 "$root/scripts/appcast.py" markdown "$notes" > "$out/release-notes.html"
if [[ -n $signature ]]; then
  [[ -n $appcast ]] && cp "$appcast" "$feed"
  if [[ -n $appcast ]]; then
    newest=($(python3 "$root/scripts/appcast.py" newest "$feed"))
    if (( ${#newest} )) && (( build <= newest[1] )); then
      echo "release: build $build is not newer than the appcast's newest ($newest[1])" >&2
      exit 1
    fi
  fi
  python3 "$root/scripts/appcast.py" add "$feed" --version "$version" --build "$build" \
    --url "https://github.com/$GITHUB_REPO/releases/download/v$version/Zembil-$version.zip" --length "$length" \
    --signature "$signature" --notes-markdown "$notes" --full-notes-link "https://github.com/$GITHUB_REPO/releases/tag/v$version" \
    --commit "$commit" --keep "$keep" --min-system "$minSystem" --feed-link "$siteFeed" --title Zembil > /dev/null
  echo "   $feed"
else
  echo "   skipped (no signature)"
fi

step "Homebrew cask"
# The template's own notes ("# (template) …") stay out of the cask.
sed -e '/^# (template)/d' -e "s|@VERSION@|$version|g" -e "s|@SHA256@|$sha|g" -e "s|@REPO@|$GITHUB_REPO|g" \
  -e "s|@BUNDLE_ID@|$bundleID|g" -e "s|@MACOS@|$brewMacOS|g" "$root/packaging/homebrew/zembil.rb" > "$out/zembil.rb"
if grep -q "@[A-Z0-9_]*@" "$out/zembil.rb"; then echo "release: a placeholder is left in zembil.rb" >&2; exit 1; fi
echo "   $out/zembil.rb (tap $TAP → github.com/$tapRepo, Casks/zembil.rb)"

rm -f "$out/.zembil-release"
(( dryRun )) && touch "$out/.zembil-release"
print
print -P "%BZembil $version ($build) is ready in $out. Nothing was uploaded.%b"
(( dryRun )) && echo "This was a dry run: signed ad hoc, not notarized. Run it again without --dry-run for the real thing."
sums="$out/SHA256SUMS.txt"
cat <<STEPS

The usual way is GitHub: push the tag v$version and approve the build in release.yml (docs/ci.md, "Cutting a release"); it
builds, checks and publishes all of this itself. By hand, only when CI cannot, the owner's steps in this order (each
needs the owner's go; the website takes /appcast.xml from the GitHub release marked Latest, so the release must carry
appcast.xml and SHA256SUMS.txt, or every later website and release run stops):
  1. Check the folder and write the checksums:
       $root/scripts/ci/verify-release.sh "$out" --version $version --repo $GITHUB_REPO
  2. GitHub release with all four files, published and marked Latest (the appcast and the cask point at its files):
       gh release create v$version "$dmg" "$archive" "$feed" "$sums" --repo $GITHUB_REPO --title "Zembil $version" \\
         --notes-file "$notes" --latest
  3. Website: gh workflow run pages.yml --ref main --repo $GITHUB_REPO
       (it serves that release's appcast.xml at $siteFeed; never commit an appcast.xml to the site; installed copies
       see the update on their next daily check)
  4. Homebrew tap $TAP (github.com/$tapRepo):
       cp "$out/zembil.rb" <tap checkout>/Casks/zembil.rb && git -C <tap checkout> add Casks/zembil.rb \\
         && git -C <tap checkout> commit -m "zembil $version" && git -C <tap checkout> push
  5. Check: brew update && brew install --cask $TAP/zembil   (or: brew upgrade --cask --greedy zembil)
STEPS
