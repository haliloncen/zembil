#!/bin/zsh
# Q5 cost: WindowServer and panel-spike CPU (top, 1 s samples) with the sheet hidden, idle, looping the drop
# animation, and scrolling the placeholder 2 rows per frame at 120 Hz. usage: cost.sh <tag> <mode> [mode...]
source "${0:A:h}/lib.sh"
TAG=$1; shift
D=$OUT/cost; mkdir -p $D
WS=$(pgrep -x WindowServer); ME=$(cat $OUT/app.pid)
sample() {  # sample <name> <n>: top for CPU plus GPU "Device Utilization %" from ioreg at ~5 Hz in parallel
  ( while :; do ioreg -r -d 1 -w 0 -c IOAccelerator 2>/dev/null | grep -oE '"Device Utilization %"=[0-9]+' | head -1; sleep 0.15; done > $D/$TAG-$1.gpu ) &
  local gp=$!
  top -l $(( $2 + 1 )) -s 1 -pid $WS -pid $ME -stats pid,cpu 2>/dev/null > $D/$TAG-$1.txt
  kill $gp 2>/dev/null; wait $gp 2>/dev/null
}
lock
c screen 0; c preset ust; c anim transform; c opacity 0.8; c fps 80,120,120; c backplate off
sample hidden 5
for M in "$@"; do
  c backdrop $M; c show; sleep 1.2
  sample $M-idle 5
  c loop 8; sleep 0.3
  sample $M-anim 5
  for i in $(seq 10); do sleep 0.3; [[ $(st "d['loopRemaining']") == 0 ]] && break; c state; done
  c show; sleep 0.6; c scroll 1; sleep 0.5
  sample $M-scroll 5
  c scroll 0
  echo "$M held $(held) s"
done
unlock
