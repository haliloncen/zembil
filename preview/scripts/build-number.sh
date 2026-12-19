#!/bin/zsh
# Prints the next build number (CFBundleVersion): the UTC minute as YYYYMMDDHHMM. Sparkle offers a build only when its
# number is greater than the running one's, so a number is never smaller than or equal to one given before it: when two
# builds fall in the same minute (or the clock went back), the second is the previous one plus one.
# Usage: scripts/build-number.sh [PREVIOUS ...]   (BUILD_NOW=YYYYMMDDHHMM stands in for the clock, for tests)
set -euo pipefail
now=${BUILD_NOW:-$(date -u +%Y%m%d%H%M)}
[[ $now =~ '^[0-9]{12}$' ]] || { echo "build-number: not a YYYYMMDDHHMM: $now" >&2; exit 1; }
next=$now
for previous in "$@"; do
  # Old builds were numbered 1, 2, 3…; anything that is not a plain number is ignored.
  [[ $previous =~ '^[0-9]{1,18}$' ]] || continue
  (( previous >= next )) && next=$(( previous + 1 ))
done
echo $next
