#!/bin/zsh
# Q5 legibility over a bright mixed picture (design B light mock): median and 95th-percentile background. usage: mixed.sh
source "${0:A:h}/lib.sh"
D=$OUT/mixed; mkdir -p $D
IMG=${IMG:?set IMG to a light backdrop picture (JPEG or PNG)}
lock
c screen 0; c preset ust; c anim transform; c backdrop vev; c show; sleep 0.7; c backplate image $IMG; sleep 0.4
MR=$(rect "d['measure']['rectTL']")
for M in glass vev clear; do c backdrop $M; for O in 0.7 0.8 0.85; do c opacity $O; sleep 0.3; cap "$MR" $D/$M-$O.png; done; done
c opacity 0.8
echo "held $(held) s"
unlock
for M in glass vev clear; do for O in 0.7 0.8 0.85; do echo "$M $O $($MEASURE contrast $D/$M-$O.png 1704 18 538 1384 1664)"; done; done
