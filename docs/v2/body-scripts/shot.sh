#!/bin/zsh
# Captures of the real panel over a neutral picture. shot.sh <binary> <log> <plate.png|-> <steps file>
# Steps, one per line: a ctl command, or `wait S`, or `snap FILE [x,y,w,h]` (global top-left points), or `#`.
# Everything between the first `show` and the end runs under the screen lock and must take less than 60 s.
source ${0:A:h}/lib.sh
BIN=$1 LOG=$2 PLATE=$3 STEPS=$4
start $BIN $LOG || exit 1
while read -r cmd rest; do
  case $cmd in
    ''|\#*) ;;
    begin) lock; [[ $PLATE != - ]] && { c backplate $PLATE; sleep 0.5; } ;;
    wait) sleep $rest ;;
    snap) set -- ${=rest}; if [[ -n $2 ]]; then screencapture -x -R$2 $1; else screencapture -x $1; fi ;;
    video) set -- ${=rest}; screencapture -x -v -V$2 -R$3 $1 & ;;
    *) c $cmd ${=rest} ;;
  esac
done < $STEPS
c backplate off; c hide; sleep 0.5
