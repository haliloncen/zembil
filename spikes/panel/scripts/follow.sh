#!/bin/zsh
# Q5: does the glass / visual-effect backdrop follow the sheet layer's transform inside a fixed-size window?
# Checker backplate (crisp = high luminance stdev, blurred = low). Frozen states and slow-motion in-flight captures.
# usage: follow.sh [screen]
source "${0:A:h}/lib.sh"
SCREEN=${1:-0}
D=$OUT/follow; mkdir -p $D
grab() {  # grab <name>: state snapshot + capture of the window area grown by 40 pt
  c state; sleep 0.05
  cp $STATE $D/$1.json
  R=$(python3 -c "import json;d=json.load(open('$STATE'));x,y,w,h=d['windowTL'];print(f'{x-40},{y},{w+80},{h+40}')")
  cap "$R" $D/$1.png
}
lock
c screen $SCREEN; c preset ust; c anim transform; c opacity 0; c animscale 1
c backdrop clear; c show; sleep 0.6
c backplate checker; sleep 0.3
for M in glass glass-sibling vev clear; do
  c backdrop $M; sleep 0.3
  grab s$SCREEN-$M-q1
  c freeze 0.7; sleep 0.25; grab s$SCREEN-$M-q0.7
  c freeze 0.5; sleep 0.25; grab s$SCREEN-$M-q0.5
  c show; sleep 0.6
done
# in flight, slow motion (x12): show from the notch, capture twice while moving
for M in glass vev; do
  c backdrop $M; c freeze 0; sleep 0.2; c animscale 12; c show
  sleep 0.9; grab s$SCREEN-$M-flight1
  sleep 0.5; grab s$SCREEN-$M-flight2
  sleep 2.5; c animscale 1
done
# fallback style: window origin + alpha at constant size
c anim window; c backdrop glass; c freeze 0.5; sleep 0.25; grab s$SCREEN-glass-window-q0.5
c anim transform; c opacity 0.8; c show; sleep 0.5
echo "held $(held) s"
unlock
