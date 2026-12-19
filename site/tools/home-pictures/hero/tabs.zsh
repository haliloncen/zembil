#!/bin/zsh
# One tabs-pictures session (demopkg) on screen under the screen lock: the strip with its dials and the first tab's
# resources card over an English page. usage: tabs.zsh LANG LOCALE OUT.png
#   J: a scratch folder (raw/), D: demopkg's build products, CTL: tools/ctl's binary, LOCK: the shared screen lock folder
set -u
L=$1; LOC=$2; OUT=$3
J=${J:?J: a scratch folder (raw/ inside)}
D=${D:?D: demopkg/.build/out/Products/Debug}
CTL=${CTL:?CTL: the ctl binary}
LOCK=${LOCK:?LOCK: the shared screen lock folder}
LOG=$J/raw/tabs-$L.log
mkdir -p $J/raw
wait_log() { local i; for i in $(seq ${3:-100}); do grep -q -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done; echo "timeout '$2'" >&2; return 1; }
$D/tabs-pictures --size ${SIZE:-760x460} -AppleLanguages "($L)" -AppleLocale $LOC > $LOG 2>&1 &
PID=$!
got=0   # 1 only while this run holds the lock: never give back a lock another run holds
trap 'kill $PID 2>/dev/null; (( got )) && rmdir $LOCK 2>/dev/null' EXIT
wait_log $LOG RECT || exit 3
$CTL tabs run "close 4; close 3; title 1 cargo build; status 1 none; status 2 none; scene 0 busy; scene 1 heavy; scene 2 split"
sleep 0.8
for i in $(seq 120); do mkdir $LOCK 2>/dev/null && { got=1; break }; sleep 0.5; done
(( got )) || { echo "no screen lock after 60 s" >&2; exit 4 }
$CTL tabs run "card 0; show"; sleep ${SETTLE:-3}
$CTL tabs state; sleep 0.4
rect=$(grep -o 'RECT [0-9,-]*' $LOG | tail -1 | cut -d' ' -f2)
rc=1
[[ -n $rect ]] && { screencapture -x -R $rect $OUT; rc=$? }
$CTL tabs hide; sleep 0.3
rmdir $LOCK; got=0
$CTL tabs quit; sleep 0.6
kill $PID 2>/dev/null
echo "rect=$rect rc=$rc"
exit $rc
