#!/bin/zsh
# Reduce Transparency / Increase Contrast / Reduce Motion through in-app overrides (system settings untouched),
# over the white backplate, plus a preset round trip and the position menu.
source "${0:A:h}/lib.sh"
D=$OUT/a11y; mkdir -p $D
lock
c screen 0; c preset ust; c anim transform; c backdrop glass; c opacity 0.7
c show; sleep 0.7; c backplate white; sleep 0.4
MR=$(rect "d['measure']['rectTL']"); SR=$(rect "d['sheetTL']"); st "d['measure']" > $D/measure.json
shot() { c state; st "{k:d[k] for k in ['requestedMode','effectiveMode','opacity','effectiveOpacity','reduceTransparency','increaseContrast']}" > $D/$1.json; cap "$MR" $D/$1.png; cap "$SR" $D/$1-full.png; }
shot normal
c a11y rt 1; sleep 0.4; shot rt
c a11y rt auto; c a11y ic 1; sleep 0.4; shot ic
c a11y ic auto; sleep 0.2
c preset orta; sleep 0.5; c state; cap "$(rect "d['sheetTL']")" $D/orta-full.png
c posmenu 1; sleep 0.4; cap "$(rect "d['sheetTL']")" $D/orta-menu.png; c posmenu 0
c preset ust; c tab 3; sleep 0.6; cap "$SR" $D/ust-back-tab3.png; c tab 0
c hide; sleep 0.5; c a11y rm 1; c show; sleep 0.3; c state; st "d['progress']" > $D/rm.txt; c hide; sleep 0.3; c a11y rm auto
echo "held $(held) s"
unlock
