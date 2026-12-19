#!/bin/zsh
# Draws ../Zembil.icns, ../Assets.car and zembil-1024.png from the SVG files next to this script.
# Only needed when a drawing changes; the results are in git. Needs Google Chrome (headless, own profile) and Xcode (actool).
#
# Why a catalog besides the icns: macOS 27 puts the 16 and 32 px (1x) entries of every icns on a grey tile, whatever their
# shape. The same pictures in an asset catalog are shown as drawn, so the app names the catalog (CFBundleIconName) and keeps
# the icns for whatever reads CFBundleIconFile.
# Usage: preview/Resources/icon/build.sh
set -euo pipefail
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
chrome=${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}
srgb="/System/Library/ColorSync/Profiles/sRGB Profile.icc"

here=${0:A:h}
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
set=$work/Zembil.iconset
mkdir $set

# draw <svg> <pixels> <body pixels> <out.png>
# Apple's icons put the 824 pt body on whole pixels at every size (412, 206, 104, 52, 26, 14; 28 at 16 pt in 2x). The large drawing follows by
# a slightly different viewBox; the small ones are drawn on their own grid (body 0: take the file as it is).
draw() {
  local svg=$1 px=$2 body=$3 out=$4 box=""
  if (( body )); then
    local -F 6 k=$(( 824.0 / body )) o s
    o=$(( 100 - (px - body) / 2.0 * k )); s=$(( px * k ))
    box="viewBox=\"$o $o $s $s\""
  fi
  {
    print -r -- '<!doctype html><meta charset="utf-8"><style>html,body{margin:0;background:transparent}svg{position:absolute;inset:0;margin:auto}</style>'
    sed -E -e "2,\$b" ${box:+-e "s/viewBox=\"[^\"]*\"/$box/"} -e "s/ width=\"[0-9]+\" height=\"[0-9]+\"/ width=\"$px\" height=\"$px\"/" $here/$svg
  } > $work/page.html
  # The window has a minimum size: draw in the middle of a 1024 page and cut the middle out.
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --user-data-dir=$work/profile --default-background-color=00000000 \
    --force-device-scale-factor=1 --force-color-profile=srgb --window-size=1024,1024 --screenshot=$work/page.png "file://$work/page.html" >/dev/null 2>&1
  sips -c $px $px $work/page.png --embedProfile $srgb --out $out >/dev/null
}

draw zembil.svg 1024 824 $set/icon_512x512@2x.png
draw zembil.svg 512 412 $set/icon_512x512.png
draw zembil.svg 256 206 $set/icon_256x256.png
draw zembil.svg 128 104 $set/icon_128x128.png
draw zembil-64.svg 64 52 $set/icon_32x32@2x.png
draw zembil-32.svg 32 0 $set/icon_32x32.png
draw zembil-16@2x.svg 32 0 $set/icon_16x16@2x.png
draw zembil-16.svg 16 0 $set/icon_16x16.png
cp $set/icon_512x512.png $set/icon_256x256@2x.png
cp $set/icon_256x256.png $set/icon_128x128@2x.png

iconutil -c icns $set -o $here/../Zembil.icns
cp $set/icon_512x512@2x.png $here/zembil-1024.png

icons=$work/Assets.xcassets/Zembil.appiconset
mkdir -p $icons $work/car
cp $set/*.png $icons/
print -r -- '{"info":{"author":"xcode","version":1}}' > $work/Assets.xcassets/Contents.json
{
  comma=""
  print -r -- '{"info":{"author":"xcode","version":1},"images":['
  for size in 16 32 128 256 512; do
    for scale in 1 2; do
      name=icon_${size}x${size}; (( scale == 2 )) && name+=@2x
      print -r -- "$comma{\"idiom\":\"mac\",\"size\":\"${size}x${size}\",\"scale\":\"${scale}x\",\"filename\":\"$name.png\"}"
      comma=","
    done
  done
  print -r -- ']}'
} > $icons/Contents.json
xcrun actool $work/Assets.xcassets --compile $work/car --platform macosx --minimum-deployment-target 26.0 \
  --app-icon Zembil --output-partial-info-plist $work/icon.plist --errors --warnings --output-format human-readable-text
cp $work/car/Assets.car $here/../Assets.car
print -rl -- ${here:h}/Zembil.icns ${here:h}/Assets.car
