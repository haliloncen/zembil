#!/bin/zsh
# Pulling edges and gliding between positions: drag.sh <binary> <log> [setup ctl commands]
source ${0:A:h}/lib.sh
BIN=$1 LOG=$2; shift 2
start $BIN $LOG || exit 1
c screen ${SCREEN:-0}; c preset ust; sleep 1.5
for s in "$@"; do c ${=s}; sleep 0.2; done
lock; c show; sleep 1
echo "MARK start" >> $LOG
if [[ -n $SAMPLE ]]; then sample $PID 2 2 -file $SAMPLE > /dev/null 2>&1 & S=$!; fi
c hover bottomright; sleep 0.5; c pull bottomright -260 -260 1.6; sleep 2.2
c hover left; sleep 0.5; c pull left -120 0 1.2; sleep 1.8
c hover bottom; sleep 0.5; c pull bottom 0 200 1.2; sleep 1.8
[[ -n $SAMPLE ]] && wait $S
c cycle; sleep 1; c cycle; sleep 1; c cycle; sleep 1
c hide; sleep 0.6; unlock
python3 ${0:A:h}/busy.py $LOG
