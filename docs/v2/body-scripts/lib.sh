# Shared helpers (body lane). Visible only between `lock` and `unlock`; every process started here is ended by its pid.
CTL=${CTL:-${${(%):-%x}:A:h:h:h:h}/tools/ctl/.build/release/ctl}
OUT=${OUT:-${TMPDIR:-/tmp}/zembil-body-runs}
LOCK=${LOCK:-${TMPDIR:-/tmp}/zembil-screen.lock}
LOCKED=0; PID=0
c() { "$CTL" body "$@"; }
# The lock is never held longer than 60 s: a watchdog ends this script (its trap hides the window and gives the lock back).
lock() {
  until mkdir "$LOCK" 2>/dev/null; do sleep 0.4; done; LOCKED=1
  local me=$$; ( sleep 60; kill $me ) & GUARD=$!
}
unlock() { [[ $LOCKED == 1 ]] && { kill $GUARD 2>/dev/null; rmdir "$LOCK" 2>/dev/null; LOCKED=0; }; return 0; }
start() { # start <binary> <log> [args]
  local bin=$1 log=$2; shift 2
  : > "$log"; "$bin" "$@" >> "$log" 2>&1 & PID=$!
  for i in $(seq 60); do grep -q "ready pid" "$log" 2>/dev/null && return 0; sleep 0.2; done
  echo "app did not start" >&2; return 1
}
stop() { [[ $PID != 0 ]] && kill $PID 2>/dev/null; PID=0; }
trap 'c hide; sleep 0.4; unlock; stop' EXIT
trap 'exit 130' INT TERM
