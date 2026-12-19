#!/bin/zsh
# Screen choice: pointer screen (auto), then each display forced, with captures, presets and pacing.
set +e; source "${0:A:h}/lib.sh"
D=$OUT/displays; mkdir -p $D
lock
c anim transform; c backdrop glass; c opacity 0.8; c backplate off; c fps 80,120,120
c screens
c screen auto; echo "MARK auto" >> $OUT/app.log; c show; sleep 0.8; c q4; c state
echo "auto opened on: $(st "d['screen']['name']") pointer test above"
c hide; sleep 0.6
for N in 1 0; do
  c screen $N; echo "MARK screen $N" >> $OUT/app.log
  c preset ust; c show; sleep 0.8
  FR=$(st "d['screen']['frameTL']" | tr -d '[] ')
  cap "$FR" $D/s$N-ust.png
  c preset orta; sleep 0.4; c state; cap "$(rect "d['windowTL']")" $D/s$N-orta.png
  c preset tam; sleep 0.4; c state; cap "$FR" $D/s$N-tam.png
  c preset ust; c hide; sleep 0.6
  [[ $2 == loops ]] && { c loop 4; sleep 4; }
done
c screen auto
echo "held $(held) s"
unlock
