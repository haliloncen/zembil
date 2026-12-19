#!/bin/zsh
# The four "smart paths" pictures in one language, off screen: smart-pictures (demopkg) over its English sample project
# in a made-up home folder; nothing is shown, opened or clicked for real (ctl's commands are the demo's own).
# usage: paths.zsh LANG LOCALE OUTDIR      (D: demopkg's build products, CTL: tools/ctl's binary, HOMEDIR: an empty folder)
set -u
L=$1; LOC=$2; OUT=$3
D=${D:?D: demopkg/.build/out/Products/Debug}; CTL=${CTL:?CTL: the ctl binary}; H=${HOMEDIR:?HOMEDIR: an empty folder}
mkdir -p $OUT $H/projects/catalog
LOG=$OUT/smart-$L.log
wait_log() { local i; for i in $(seq ${3:-100}); do grep -q -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done; echo "timeout '$2'" >&2; return 1; }
HOME=$H CFFIXED_USER_HOME=$H $D/smart-pictures --theme dark --size 1000x560 --files $H/projects/catalog -AppleLanguages "($L)" -AppleLocale $LOC > $LOG 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null' EXIT
wait_log $LOG ready || exit 3
shot() { $CTL smart render $OUT/$1.png; wait_log $LOG "wrote $OUT/$1.png" 200 || true; [[ -s $OUT/$1.png ]] || { echo "no $1" >&2; exit 5 } }
$CTL smart cmd 11; sleep 0.8; shot $L-marks
$CTL smart press close; $CTL smart cmd 3; sleep 1.5; shot $L-card
$CTL smart press close; $CTL smart cmd 7; sleep 1.2; shot $L-folder
$CTL smart press close; $CTL smart list; sleep 1.0; shot $L-list
$CTL smart quit; sleep 0.5
kill $PID 2>/dev/null
exit 0
