#!/bin/zsh
# Openings after a long hide: late.sh <binary> <log> <openings> <hidden seconds> [setup ctl commands, one per argument]
source ${0:A:h}/lib.sh
BIN=$1 LOG=$2 N=$3 HIDDEN=$4; shift 4
start $BIN $LOG || exit 1
c screen 0; c preset ust; sleep 1.5
for s in "$@"; do c ${=s}; sleep 0.2; done
lock; c show; sleep 1; c hide; sleep 0.6; unlock   # the very first opening does not count
echo "MARK start" >> $LOG
for i in $(seq $N); do
  sleep $HIDDEN
  c mem
  lock; c show; sleep 0.9; c hide; sleep 0.5; unlock
done
python3 ${0:A:h}/late.py $LOG
