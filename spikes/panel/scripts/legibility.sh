#!/bin/zsh
# Q5 legibility: our own white / black backplate behind the sheet, captures of the measurement rows
# (plain foreground text) for each backdrop mode, opacity and key state; contrast computed afterwards.
# usage: legibility.sh <white|black> [screen]
source "${0:A:h}/lib.sh"
PLATE=${1:-white}; SCREEN=${2:-0}
D=$OUT/leg; mkdir -p $D
MODES=(glass glass-sibling vev)
OPS=(0.6 0.7 0.8 0.85)
lock
c screen $SCREEN; c preset ust; c anim transform; c backdrop vev; c opacity 0.8
c show
sleep 0.7
c backplate $PLATE
sleep 0.4
MR=$(rect "d['measure']['rectTL']"); SR=$(rect "d['sheetTL']")
st "d['measure']" > $D/measure-s$SCREEN.json
for KEY in 1 0; do
  c key $KEY; sleep 0.4
  for M in $MODES; do
    c backdrop $M
    for O in $OPS; do
      c opacity $O; sleep 0.3
      cap "$MR" $D/s$SCREEN-$PLATE-k$KEY-$M-$O.png
    done
    [[ $O == 0.85 ]] && cap "$SR" $D/full-s$SCREEN-$PLATE-k$KEY-$M-0.85.png
  done
done
c key 1; sleep 0.3
for M in clear opaque; do
  c backdrop $M
  for O in $OPS; do c opacity $O; sleep 0.3; cap "$MR" $D/s$SCREEN-$PLATE-k1-$M-$O.png; done
done
c backdrop vev; c opacity 0.8; sleep 0.3; cap "$SR" $D/full-s$SCREEN-$PLATE-k1-vev-0.8.png
c backdrop glass; sleep 0.3; cap "$SR" $D/full-s$SCREEN-$PLATE-k1-glass-0.8.png
echo "held $(held) s"
unlock
