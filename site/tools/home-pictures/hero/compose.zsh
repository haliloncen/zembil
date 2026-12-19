#!/bin/zsh
# The hero picture: the captured panel (split.zsh hero) put back at its place on a made-up desktop of our own, with a
# soft shadow and a plain black notch, cut to the top of the screen. Only the panel's own corners are masked; nothing
# inside the capture is painted. usage: compose.zsh RAW.png RECT OUT.webp   (RECT: x,y,w,h in points, as split.zsh logs)
set -eu
RAW=$1; RECT=$2; OUT=$3
T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT
IFS=, read -r rx ry rw rh <<< "$RECT"
X=$((rx * 2)); Y=$((ry * 2)); W=$((rw * 2)); H=$((rh * 2))
SW=3456; SH=2234   # a 14" MacBook Pro screen at 2x (1728 x 1117 pt)
# Desktop: a dark blue-violet gradient with three soft glows, drawn small and scaled up (smooth, quick).
magick -size 432x280 gradient:'#1d3550-#2a1f38' \
  -fill '#3d6a96' -draw 'circle 70,290 70,175' \
  -fill '#6a3d72' -draw 'circle 372,285 372,180' \
  -fill '#25496e' -draw 'circle 236,-30 236,55' \
  -blur 0x48 -resize ${SW}x${SH}! $T/wall.png
# The panel with its own corner radius (27 pt).
magick $RAW -alpha set \( -size ${W}x${H} xc:black -fill white -draw "roundrectangle 0,0,$((W - 1)),$((H - 1)),54,54" \) \
  -compose CopyOpacity -composite $T/panel.png
# Shadow under the panel, then the panel, then the notch (400 x 74 px, its lower corners rounded).
magick $T/wall.png \
  \( $T/panel.png -background black -shadow 55x36+0+24 +repage \) -geometry +$((X - 72))+$((Y - 72 + 24)) -compose over -composite \
  $T/panel.png -geometry +$X+$Y -compose over -composite \
  -fill black -draw "roundrectangle $((SW / 2 - 200)),-40 $((SW / 2 + 199)),73 22,22" \
  -crop ${SW}x1760+0+0 +repage $T/full.png
q=88
while :; do
  magick $T/full.png -resize 2360x -quality $q -define webp:method=6 $OUT
  sz=$(stat -f %z $OUT); (( sz <= 120000 || q <= 60 )) && break; q=$((q - 4))
done
echo "$OUT q=$q $sz"
