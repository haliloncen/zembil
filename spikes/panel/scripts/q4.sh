#!/bin/zsh
# Q4: non-activating panel. Shows the sheet (key), checks frontmost / key / first responder,
# posts synthetic keys only when this process is already AX-trusted, then non-key, then hide.
source "${0:A:h}/lib.sh"
D=$OUT/q4; mkdir -p $D
SCREEN=${1:-0}
lock
c screen $SCREEN; c preset ust; c backdrop vev; c opacity 0.8; c backplate off
echo "lsappinfo front before show: $(lsappinfo info -only bundleid $(lsappinfo front) | tr -d '\n')"
c show
sleep 0.9
R=$(rect "d['sheetTL']"); W=$(rect "d['windowTL']")
cap "$W" $D/q4-s$SCREEN-shown.png
echo "lsappinfo front after show: $(lsappinfo info -only bundleid $(lsappinfo front) | tr -d '\n')"
c keytest
sleep 1.3
c q4
cap "$W" $D/q4-s$SCREEN-typed.png
c key 0
sleep 0.6
cap "$W" $D/q4-s$SCREEN-nonkey.png
c hide
sleep 0.8
echo "lsappinfo front after hide: $(lsappinfo info -only bundleid $(lsappinfo front) | tr -d '\n')"
c q4
echo "held $(held) s"
unlock
cp $STATE $D/state-s$SCREEN.json
