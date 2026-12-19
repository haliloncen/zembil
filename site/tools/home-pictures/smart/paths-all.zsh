#!/bin/zsh
# paths.zsh for every site language, one process each. usage: paths-all.zsh OUTDIR (with D, CTL, HOMEDIR as paths.zsh)
locale_of() { case $1 in en) echo en_US;; tr) echo tr_TR;; de) echo de_DE;; fr) echo fr_FR;; es) echo es_ES;; it) echo it_IT;; pt-BR) echo pt_BR;; nl) echo nl_NL;; sv) echo sv_SE;; pl) echo pl_PL;; cs) echo cs_CZ;; ru) echo ru_RU;; uk) echo uk_UA;; ja) echo ja_JP;; ko) echo ko_KR;; zh-Hans) echo zh_CN;; zh-Hant) echo zh_TW;; vi) echo vi_VN;; id) echo id_ID;; hi) echo hi_IN;; esac }
fails=0
for L in ${=LANGS:-en tr de fr es it pt-BR nl sv pl cs ru uk ja ko zh-Hans zh-Hant vi id hi}; do
  timeout 60 ${0:A:h}/paths.zsh $L $(locale_of $L) $1 || { echo "FAIL $L $?"; fails=$((fails+1)); }
done
echo "fails=$fails"
exit $fails
