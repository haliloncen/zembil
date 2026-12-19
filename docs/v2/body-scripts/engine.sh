#!/bin/zsh
# Theme and font on every open surface, hidden ones too: the shells ask the terminal itself. engine.sh <binary> <log> <q.sh> <out>
source ${0:A:h}/lib.sh
BIN=$1 LOG=$2 Q=$3 ANSWERS=$4; : > $ANSWERS
start $BIN $LOG || exit 1
sleep 1.5
ask() { for t in 1 2 3; do c tab $t; sleep 0.3; c type "zsh $Q $ANSWERS '$1 tab$t'\\r"; sleep 0.9; done; }
ask start
c theme gun; sleep 0.5; ask gun
c font 18 1.5 Menlo; sleep 0.8; c grid; ask menlo18
c theme tokyo; c font 14 1.4; sleep 0.8; c grid; ask tokyo14
cat $ANSWERS; grep -a "font \|grid " $LOG
