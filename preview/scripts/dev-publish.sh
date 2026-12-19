#!/bin/zsh
# Puts a development build of Zembil in the local development feed, as a release goes to the website: the running
# development copy finds it (at once when this script pings it or when it starts, else with "Check for Updates…"),
# downloads it in the background and installs it when Zembil quits; "Restart Now" on the island installs it at once.
# This replaces guncelle.sh, which stays as the fallback (docs/v2/updates.md).
#
# Usage: scripts/dev-publish.sh [options] <Zembil.app>        (a development build: CHANNEL=development bundle.sh)
#   --feed-dir DIR       the feed's folder (default ~/Library/Application Support/Zembil/DevChannel, what development
#                        builds read; another folder is for tests and is never pinged)
#   --ed-key-file FILE   sign with this private EdDSA key file instead of the login keychain's
#   --account NAME       the keychain account of the key (default zembil)
#   --keep N             builds kept in the feed (default 5)
#   --replace            put this build in place of the feed's item with the same build number (a copy already on that
#                        number never takes it: make a new build instead, bundle.sh numbers it)
#   --no-ping            do not tell the running copy to look now
#   --sparkle-bin DIR    Sparkle's tools (default: SwiftPM's artifact, preview/.build/artifacts/sparkle/Sparkle/bin)
# The archive's signature is checked against the app's own SUPublicEDKey: a build signed with another key would be
# refused by the copy that downloads it. Next to the feed: Zembil-<build>.zip and notes-<build>.html (the island's
# Release Notes); both go when the build leaves the feed.
set -euo pipefail
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}

root=${0:A:h:h}
feedDir="$HOME/Library/Application Support/Zembil/DevChannel"
customFeed=0 keyFile="" account=zembil keep=5 ping=1 replace=0
sparkleBin="$root/.build/artifacts/sparkle/Sparkle/bin"
app=""
while (( $# )); do
  case $1 in
    --feed-dir) feedDir=$2; customFeed=1; shift 2 ;;
    --ed-key-file) keyFile=$2; shift 2 ;;
    --account) account=$2; shift 2 ;;
    --keep) keep=$2; shift 2 ;;
    --replace) replace=1; shift ;;
    --no-ping) ping=0; shift ;;
    --sparkle-bin) sparkleBin=$2; shift 2 ;;
    -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "dev-publish: unknown option $1" >&2; exit 2 ;;
    *) [[ -z $app ]] || { echo "dev-publish: one app at a time" >&2; exit 2; }; app=${1%/}; shift ;;
  esac
done
[[ -n $app && -d $app ]] || { echo "Usage: dev-publish.sh [options] <Zembil.app>" >&2; exit 2; }
[[ -x $sparkleBin/sign_update ]] || { echo "dev-publish: no sign_update in $sparkleBin (run swift build once)" >&2; exit 1; }
[[ $keep =~ '^[1-9][0-9]*$' ]] || { echo "dev-publish: --keep must be a positive number" >&2; exit 2; }

info="$app/Contents/Info.plist"
read_key() { /usr/libexec/PlistBuddy -c "Print :$1" "$info" 2>/dev/null || true; }
build=$(read_key CFBundleVersion) version=$(read_key CFBundleShortVersionString)
channel=$(read_key ZembilUpdateChannel) commit=$(read_key ZembilCommit)
minSystem=$(read_key LSMinimumSystemVersion) publicKey=$(read_key SUPublicEDKey)
[[ $build =~ '^[0-9]+$' ]] || { echo "dev-publish: CFBundleVersion is not a build number: $build" >&2; exit 1; }
# A build of another channel would leave the development channel once installed.
[[ $channel == development ]] || { echo "dev-publish: $app is not a development build (channel: ${channel:-none}); CHANNEL=development scripts/bundle.sh" >&2; exit 1; }
[[ -n $minSystem ]] || { echo "dev-publish: $app has no LSMinimumSystemVersion" >&2; exit 1; }
[[ -n $publicKey ]] || { echo "dev-publish: $app has no SUPublicEDKey; it would accept no update" >&2; exit 1; }
codesign --verify --strict --deep "$app"

mkdir -p "$feedDir"
feed="$feedDir/appcast.xml"
newest=($(python3 "$root/scripts/appcast.py" newest "$feed"))
if (( ${#newest} )); then
  if (( build < newest[1] )); then
    echo "dev-publish: build $build is older than the feed's newest ($newest[1]); Sparkle would never offer it." >&2
    exit 1
  fi
  if (( build == newest[1] )); then
    if (( !replace )); then
      echo "dev-publish: build $build is already in the feed. A copy on it would never take this one; make a new build (bundle.sh numbers it), or --replace." >&2
      exit 1
    fi
    echo "dev-publish: build $build is already in the feed; it is replaced (--replace)."
  fi
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/zembil-dev-publish.XXXXXX")
trap 'rm -rf "${tmp:?}"' EXIT

# The notes: what changed since the feed's newest build (its commit), else the last few commits.
lines="$tmp/notes.txt"
: > "$lines"
here=${commit%-dirty}
if [[ -n $here ]] && git -C "$root" cat-file -e "$here^{commit}" 2>/dev/null; then
  since=${newest[2]:--}
  since=${since%-dirty}
  if [[ $since != - ]] && git -C "$root" cat-file -e "$since^{commit}" 2>/dev/null && [[ $since != $here ]]; then
    git -C "$root" log --no-merges --format=%s -n 30 "$since..$here" >> "$lines"
  elif [[ $since != $here ]]; then
    git -C "$root" log --no-merges --format=%s -n 5 "$here" >> "$lines"
  fi
fi
[[ $commit == *-dirty ]] && echo "Uncommitted changes on top of ${here:-?}" >> "$lines"
[[ -s $lines ]] || echo "Build $build" >> "$lines"
python3 "$root/scripts/appcast.py" gitnotes "$lines" > "$tmp/notes.html"

name="Zembil-$build.zip"
ditto -c -k --keepParent "$app" "$tmp/$name"
if [[ -n $keyFile ]]; then
  keyArgs=(--ed-key-file "$keyFile")
else
  keyArgs=(--account "$account")
fi
signature=$("$sparkleBin/sign_update" "${keyArgs[@]}" -p "$tmp/$name")
"$sparkleBin/sign_update" "${keyArgs[@]}" --verify "$tmp/$name" "$signature" > /dev/null
# The app's own key decides what it installs: a signature made with another key is caught here, not by Sparkle later.
if ! why=$(swift "$root/scripts/ed25519-verify.swift" "$publicKey" "$tmp/$name" "$signature" 2>&1 > /dev/null); then
  echo "dev-publish: the signing key is not the one $app carries (SUPublicEDKey $publicKey); its copies would refuse this build. $why" >&2
  exit 1
fi
length=$(stat -f %z "$tmp/$name")

# The island's Release Notes pill opens this page (DevChannelNotes in UpdateKit).
notesPage="notes-$build.html"
python3 "$root/scripts/appcast.py" page --title "Zembil $version ($build)" --meta "Development build, commit ${commit:--}" \
  "$tmp/notes.html" > "$tmp/$notesPage"
mv -f "$tmp/$name" "$feedDir/$name"
mv -f "$tmp/$notesPage" "$feedDir/$notesPage"
# The enclosure is a bare file name: Sparkle reads it next to the feed, on whatever port the app serves it.
python3 "$root/scripts/appcast.py" add "$feed" --version "$version" --build "$build" --url "$name" --length "$length" \
  --signature "$signature" --notes-html "$tmp/notes.html" --commit "${commit:--}" --keep "$keep" --min-system "$minSystem" \
  --feed-link "http://127.0.0.1/appcast.xml" --title Zembil > "$tmp/removed.txt"
while read -r word old; do
  if [[ $word == removed && $old =~ '^Zembil-([0-9]+)\.zip$' ]]; then
    rm -f "$feedDir/$old" "$feedDir/notes-$match[1].html"
  fi
done < "$tmp/removed.txt"

echo "dev-publish: Zembil $version ($build) is in $feed"
if (( ping && !customFeed )); then
  # A development copy that is running looks now (AppController+Updates listens for this Darwin notification).
  notifyutil -p works.halil.zembil.devchannel.published
  echo "dev-publish: told the running development copy to look now"
fi
