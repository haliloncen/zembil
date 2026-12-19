#!/bin/zsh
# running-card in every language: tabs.zsh, one session each, cut to the strip's first three tabs and the card, WebP.
# usage: res-all.zsh OUTDIR   (OUTDIR/<lang>/running-card.webp; J, D, CTL, LOCK as tabs.zsh)
J=${J:?J: a scratch folder}; OUT=${1:?OUTDIR}
locale_of() { case $1 in en) echo en_US;; tr) echo tr_TR;; de) echo de_DE;; fr) echo fr_FR;; es) echo es_ES;; it) echo it_IT;; pt-BR) echo pt_BR;; nl) echo nl_NL;; sv) echo sv_SE;; pl) echo pl_PL;; cs) echo cs_CZ;; ru) echo ru_RU;; uk) echo uk_UA;; ja) echo ja_JP;; ko) echo ko_KR;; zh-Hans) echo zh_CN;; zh-Hant) echo zh_TW;; vi) echo vi_VN;; id) echo id_ID;; hi) echo hi_IN;; esac }
fails=0
for L in ${=LANGS:-en tr de fr es it pt-BR nl sv pl cs ru uk ja ko zh-Hans zh-Hant vi id hi}; do
  s=${L:l}
  timeout 90 ${0:A:h}/tabs.zsh $L $(locale_of $L) $J/raw/res-$L.png > $J/raw/res-$L.out 2>&1 || { echo "FAIL $L $?"; fails=$((fails+1)); continue }
  mkdir -p $OUT/$s
  magick $J/raw/res-$L.png -crop 1248x718+0+0 +repage -quality 86 -define webp:method=6 $OUT/$s/running-card.webp 2>/dev/null
  echo "$s $(stat -f %z $OUT/$s/running-card.webp)"
  sleep 1
done
echo "fails=$fails"
exit $fails
