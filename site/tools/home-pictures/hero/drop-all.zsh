#!/bin/zsh
# tabs-split in every language: split.zsh drop, one session each, then WebP. A capture that shows the resize grip (the
# owner's pointer was near the panel) is taken again, up to three times; nothing is painted over.
# usage: drop-all.zsh OUTDIR   (OUTDIR/<lang>/tabs-split.webp; J, D, CTL, LOCK as split.zsh)
J=${J:?J: a scratch folder}; OUT=${1:?OUTDIR}
locale_of() { case $1 in en) echo en_US;; tr) echo tr_TR;; de) echo de_DE;; fr) echo fr_FR;; es) echo es_ES;; it) echo it_IT;; pt-BR) echo pt_BR;; nl) echo nl_NL;; sv) echo sv_SE;; pl) echo pl_PL;; cs) echo cs_CZ;; ru) echo ru_RU;; uk) echo uk_UA;; ja) echo ja_JP;; ko) echo ko_KR;; zh-Hans) echo zh_CN;; zh-Hant) echo zh_TW;; vi) echo vi_VN;; id) echo id_ID;; hi) echo hi_IN;; esac }
H=${0:A:h}
fails=0
for L in ${=LANGS:-en tr de fr es it pt-BR nl sv pl cs ru uk ja ko zh-Hans zh-Hant vi id hi}; do
  s=${L:l}; ok=0
  for try in 1 2 3; do
    timeout 90 $H/split.zsh drop $L $(locale_of $L) $J/raw/drop-$L.png > $J/raw/drop-$L.out 2>&1 || { echo "FAIL $L try $try $?"; sleep 2; continue }
    python3 $H/grip.py $J/raw/drop-$L.png > /dev/null && { ok=1; break }
    echo "$L try $try: grip, again in 20 s"; sleep 20
  done
  (( ok )) || { fails=$((fails+1)); continue }
  mkdir -p $OUT/$s; q=86
  while :; do
    magick $J/raw/drop-$L.png -resize 2360x -quality $q -define webp:method=6 $OUT/$s/tabs-split.webp 2>/dev/null
    sz=$(stat -f %z $OUT/$s/tabs-split.webp); (( sz <= 120000 || q <= 60 )) && break; q=$((q-4))
  done
  echo "$s q=$q $sz"
  sleep 1
done
echo "fails=$fails"
exit $fails
