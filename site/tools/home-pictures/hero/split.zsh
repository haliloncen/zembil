#!/bin/zsh
# One split-pictures session (demopkg) on screen under the screen lock: MODE=hero (3 panes) or MODE=drop (2 panes and
# the drop plate). The window is shown only while the lock is held, captured, hidden, and the demo quits.
# usage: split.zsh MODE LANG LOCALE OUT.png
#   J: a scratch folder (plate.png, raw/, fakehome/projects/catalog/), D: demopkg's build products, CTL: tools/ctl's
#   binary, LOCK: the shared screen lock folder (mkdir takes it, rmdir gives it back; held well under a minute)
set -u
MODE=$1; L=$2; LOC=$3; OUT=$4
J=${J:?J: a scratch folder (plate.png, raw/, fakehome/ inside)}
D=${D:?D: demopkg/.build/out/Products/Debug}
CTL=${CTL:?CTL: the ctl binary}
LOCK=${LOCK:?LOCK: the shared screen lock folder}
LOG=$J/raw/split-$MODE-$L.log
export ZEMBIL_SITE_DIR=$J/fakehome/projects/catalog
mkdir -p $J/raw $ZEMBIL_SITE_DIR
wait_log() { local i; for i in $(seq ${3:-100}); do grep -q -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done; echo "timeout '$2'" >&2; return 1; }
$D/split-pictures --zdotdir ${0:A:h}/zdot -AppleLanguages "($L)" -AppleLocale $LOC > $LOG 2>&1 &
PID=$!
got=0   # 1 only while this run holds the lock: never give back a lock another run holds
trap 'kill $PID 2>/dev/null; (( got )) && rmdir $LOCK 2>/dev/null' EXIT
wait_log $LOG ready || exit 3
$CTL split plate $J/plate.png; [[ -n ${PRESET:-} ]] && $CTL split preset $PRESET
$CTL split split root right; sleep 0.4
[[ $MODE == hero ]] && { $CTL split split 2 bottom; sleep 0.4 }
for i in $(seq 120); do mkdir $LOCK 2>/dev/null && { got=1; break }; sleep 0.5; done
(( got )) || { echo "no screen lock after 60 s" >&2; exit 4 }
$CTL split show; sleep 1.6
$CTL split type 1 'git log --oneline\r'; sleep 0.3; $CTL split type 1 'git diff --stat\r'
if [[ $MODE == hero ]]; then
  $CTL split type 2 'tsc --watch\r'
  $CTL split type 3 'pnpm test\r'
else
  $CTL split type 2 'pnpm test\r'
fi
sleep ${SETTLE:-3}
[[ $MODE == drop ]] && { $CTL split drop 2 bottom; sleep 1.0 }
$CTL split size; sleep 0.4
rect=$(grep -o 'capture=[0-9,-]*' $LOG | tail -1 | cut -d= -f2)
rc=1
[[ -n $rect ]] && { screencapture -x -R $rect $OUT; rc=$? }
$CTL split hide; sleep 0.3
rmdir $LOCK; got=0
$CTL split quit; sleep 0.6
kill $PID 2>/dev/null
echo "rect=$rect rc=$rc"
exit $rc
