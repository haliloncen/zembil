#!/bin/zsh
# Shared helpers for the panel lane measurements. Source it: `source .../scripts/lib.sh`.
# Everything visible happens between `lock` and `unlock` (the shared screen lock, at most 90 s).
ROOT=${${(%):-%x}:A:h:h}
CTL=${CTL:-${ROOT:h:h}/tools/ctl/.build/release/ctl}
OUT=${OUT:-${TMPDIR:-/tmp}/zembil-m0-panel}
LOCK=${LOCK:-${TMPDIR:-/tmp}/zembil-screen.lock}
STATE=$OUT/state.json
BIN=$ROOT/.build/release/panel-spike
MEASURE=$ROOT/.build/release/panel-measure
LOCKED=0
LOCK_T0=0

lock() {
  until mkdir "$LOCK" 2>/dev/null; do sleep 3; done
  LOCKED=1
  LOCK_T0=$(date +%s)
  echo "lock taken $(date '+%H:%M:%S')"
}

unlock() {
  if [[ $LOCKED == 1 ]]; then
    "$CTL" panel scroll 0
    "$CTL" panel hide
    "$CTL" panel backplate off
    sleep 0.6
    rmdir "$LOCK" 2>/dev/null
    LOCKED=0
    echo "lock released after $(( $(date +%s) - LOCK_T0 )) s"
  fi
}
trap unlock EXIT INT TERM

held() { echo $(( $(date +%s) - LOCK_T0 )); }

c() { "$CTL" panel "$@"; sleep 0.08; }

# st '<python expr over d>' — read the app's state.json
st() { python3 -c "import json,sys;d=json.load(open('$STATE'));v=eval(sys.argv[1]);print(v if not isinstance(v,(list,dict)) else json.dumps(v))" "$1"; }

# rect as "x,y,w,h" from a state key path, e.g. rect "d['measure']['rectTL']"
rect() { python3 -c "import json,sys;d=json.load(open('$STATE'));r=eval(sys.argv[1]);print(','.join(str(round(v,1)) for v in r))" "$1"; }

cap() { screencapture -x -R"$1" "$2"; }

wscpu() {  # wscpu <samples> → median WindowServer %CPU over N one-second samples (first sample dropped)
  local n=$1 ws=$(pgrep -x WindowServer)
  top -l $((n + 1)) -s 1 -pid $ws -stats pid,cpu 2>/dev/null | awk -v p=$ws '$1==p {print $2}' | tail -n $n | tr '\n' ' '
}
