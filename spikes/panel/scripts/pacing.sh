#!/bin/zsh
# Frame pacing of the drop animation: display link callback intervals for several frame-rate ranges,
# plus an interruption (show, hide after 100 ms, show after 100 ms). usage: pacing.sh <screen>
source "${0:A:h}/lib.sh"
SCREEN=${1:-0}
lock
c screen $SCREEN; c preset ust; c anim transform; c backdrop glass; c opacity 0.8
for F in default 80,120,120 120,120,120; do
  c fps $F; echo "MARK screen=$SCREEN fps=$F" >> $OUT/app.log
  c loop 5; sleep 5
done
c fps 80,120,120; echo "MARK screen=$SCREEN interrupt" >> $OUT/app.log
"$CTL" panel show; sleep 0.10; "$CTL" panel hide; sleep 0.10; "$CTL" panel show; sleep 0.9
echo "held $(held) s"
unlock
