#!/bin/zsh
# app.sh start|stop — run panel-spike hidden in the background (no hot key), log to $OUT/app.log
source "${0:A:h}/lib.sh"
trap - EXIT INT TERM
case $1 in
  start)
    nohup "$BIN" --no-hotkey --state "$STATE" ${@:2} >> "$OUT/app.log" 2>&1 &
    echo $! > "$OUT/app.pid"; sleep 1.5; tail -4 "$OUT/app.log" ;;
  stop)
    "$CTL" panel quit; sleep 1
    p=$(cat "$OUT/app.pid" 2>/dev/null); if [[ -n $p ]] && kill -0 $p 2>/dev/null; then echo "still running $p"; else echo "stopped"; fi ;;
esac
