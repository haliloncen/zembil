#!/bin/zsh
# Signs Zembil.app inside out, each piece with the hardened runtime: Sparkle's helper tool and app, the framework, then
# Zembil itself (docs/v2/updates.md). bundle.sh signs every build with it; release.sh signs a prebuilt app again with it
# (--app), so that no nested piece keeps an older signature. Afterwards every piece must carry the identity asked for
# and the runtime flag, and `codesign --verify --strict --deep` must pass.
#
# Zembil itself gets bundle/Zembil.entitlements: under the hardened runtime, what a command run in its terminal asks of
# macOS is asked in Zembil's name (TCC holds the terminal responsible), and without these entitlements macOS refuses
# Apple Events (osascript, error -1743), the microphone and the camera without asking. Info.plist carries the matching
# NS…UsageDescription texts. Sparkle's pieces get no entitlements.
#
# Usage: scripts/sign-app.sh <Zembil.app> <identity> [--timestamp]
#   identity     a codesign identity ("Apple Development", "Developer ID Application: …"), a certificate's SHA-1 (40 hex
#                digits; release.sh signs with it, as codesign reads a non-ASCII name wrongly without a UTF-8 text
#                encoding) or "-" (ad hoc)
#   --timestamp  a secure timestamp from Apple (needs the network; notarization requires it)
set -euo pipefail

app=${1:-} identity=${2:-}
[[ -n $app && -d $app && -n $identity ]] || { echo "Usage: sign-app.sh <Zembil.app> <identity> [--timestamp]" >&2; exit 2; }
app=${app%/}
timestamp=(--timestamp=none)
case ${3:-} in
  --timestamp) timestamp=(--timestamp) ;;
  "") ;;
  *) echo "sign-app: unknown option $3" >&2; exit 2 ;;
esac

sparkle="$app/Contents/Frameworks/Sparkle.framework"
[[ -d $sparkle ]] || { echo "sign-app: no Sparkle.framework in $app/Contents/Frameworks" >&2; exit 1; }
entitlements=${0:A:h:h}/bundle/Zembil.entitlements
plutil -lint -s "$entitlements" || { echo "sign-app: no valid $entitlements" >&2; exit 1; }
# Inside out: what a piece contains is signed before the piece.
pieces=("$sparkle/Versions/B/Autoupdate" "$sparkle/Versions/B/Updater.app" "$sparkle" "$app")
for piece in "${pieces[@]}"; do
  [[ -e $piece ]] || { echo "sign-app: missing $piece" >&2; exit 1; }
  own=()
  [[ $piece == "$app" ]] && own=(--entitlements "$entitlements")
  codesign --force --options runtime "${timestamp[@]}" "${own[@]}" --sign "$identity" "$piece"
done
# A piece's entitlements as a normalised plist, empty when it has none.
entitlementsOf() { codesign --display --entitlements - --xml "$1" 2>/dev/null | plutil -convert xml1 -o - - 2>/dev/null || true; }

# The SHA-1 of the certificate a piece is signed with (its leaf, the first one codesign extracts), in capitals.
certs=$(mktemp -d "${TMPDIR:-/tmp}/sign-app.XXXXXX")
trap 'rm -rf "${certs:?}"' EXIT
leafHash() {
  rm -f -- "$certs"/cert*(N)
  codesign --display --extract-certificates="$certs/cert" "$1" 2>/dev/null || true
  [[ -s $certs/cert0 ]] && shasum -a 1 "$certs/cert0" | awk '{ print toupper($1) }'
}

# Every piece: the identity asked for (a certificate's common name begins with it, or the certificate has that SHA-1;
# "-" is ad hoc) and the runtime flag.
for piece in "${pieces[@]}"; do
  details=$(codesign --display --verbose=2 "$piece" 2>&1)
  if [[ $identity == - ]]; then
    [[ $details == *"Signature=adhoc"* ]] || { echo "sign-app: $piece is not signed ad hoc" >&2; exit 1; }
  elif [[ $identity =~ '^[0-9A-Fa-f]{40}$' ]]; then
    leaf=$(leafHash "$piece" || true)
    [[ $leaf == "${(U)identity}" ]] || { echo "sign-app: $piece is signed by the certificate '${leaf:-none}', not '${(U)identity}'" >&2; exit 1; }
  else
    authority=$(print -r -- "$details" | sed -n 's/^Authority=//p' | head -1)
    [[ $authority == "$identity"* ]] || { echo "sign-app: $piece is signed by '${authority:-nobody}', not '$identity'" >&2; exit 1; }
  fi
  [[ $(print -r -- "$details" | sed -n 's/^CodeDirectory .*flags=\(0x[0-9a-f]*\)(\(.*\)).*/\2/p') == *runtime* ]] ||
    { echo "sign-app: $piece lacks the hardened runtime" >&2; exit 1; }
  if [[ $piece == "$app" ]]; then
    [[ $(entitlementsOf "$piece") == "$(plutil -convert xml1 -o - "$entitlements")" ]] ||
      { echo "sign-app: $piece does not carry exactly the entitlements of ${entitlements:t}" >&2; exit 1; }
  else
    [[ -z $(entitlementsOf "$piece") ]] || { echo "sign-app: $piece carries entitlements; Sparkle's pieces get none" >&2; exit 1; }
  fi
done
codesign --verify --strict --deep "$app"
