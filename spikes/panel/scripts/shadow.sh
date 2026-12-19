#!/bin/zsh
# Corner outline check: window shadow off / on, per backdrop mode, top-right sheet corner. usage: shadow.sh <screen>
source "${0:A:h}/lib.sh"
SCREEN=${1:-1}; D=$OUT/shadow; mkdir -p $D
lock
c screen $SCREEN; c preset ust; c anim transform; c opacity 0.8; c backplate off
for M in glass vev opaque; do
  c backdrop $M
  for SH in off on; do
    c shadow $SH; c show; sleep 0.9; c backplate white; sleep 0.3
    R=$(python3 -c "import json;x,y,w,h=json.load(open('$STATE'))['sheetTL'];print(f'{x+w-50},{y-10},60,60')")
    cap "$R" $D/s$SCREEN-$M-$SH.png
    c backplate off; c hide; sleep 0.6
  done
done
c shadow on
echo "held $(held) s"
unlock
