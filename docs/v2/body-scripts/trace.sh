#!/bin/zsh
# What the display really showed: trace.sh <binary> <out dir> <openings> <hidden seconds> [setup ctl commands]
# One recording of 5 s per opening (record.sh: our process only, the raw file deleted after each one), lined up with the
# app's log. The hidden seconds before it are not recorded.
source ${0:A:h}/lib.sh
HERE=${0:A:h} BIN=$1 DIR=$2 N=$3 HIDDEN=$4; shift 4
mkdir -p $DIR; LOG=$DIR/app.log
start $BIN $LOG || exit 1
c screen 0; c preset ust; sleep 1.5
for s in "$@"; do c ${=s}; sleep 0.2; done
lock; c show; sleep 1; c hide; sleep 0.6; unlock
for i in $(seq $N); do
  D=$DIR/$i; mkdir -p $D; SEEN=$(wc -l < $LOG)
  sleep $HIDDEN
  lock   # nothing else of ours may move on the display
  $HERE/record.sh $PID 5 $D & REC=$!
  sleep 3; c show; sleep 0.9; c hide; sleep 0.5
  unlock
  wait $REC || { echo "opening $i dropped"; continue; }
  { echo "MARK start"; tail -n +$(( SEEN + 1 )) $LOG; } > $D/app.log
  python3 $HERE/trace.py $D
done
stop
