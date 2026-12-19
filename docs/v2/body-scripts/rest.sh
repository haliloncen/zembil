#!/bin/zsh
# CPU at rest, memory, clicks beside the sheet: rest.sh <binary> <log> <preview-probe>
source ${0:A:h}/lib.sh
BIN=$1 LOG=$2 PROBE=$3
start $BIN $LOG || exit 1
cpu() { ps -o time= -p $PID | awk -F'[:.]' '{print ($1*60+$2)*100+$3}'; }
c screen ${SCREEN:-0}; c preset ust; c size 70 50; c type 'clear\r'; sleep 4
a=$(cpu); sleep 12; b=$(cpu); echo "never shown, 12 s: $((b-a)) ms x10 of CPU"
lock; c show; sleep 3
a=$(cpu); sleep 12; b=$(cpu); echo "open and still, 12 s: $((b-a)) x 10 ms of CPU"
c state; sleep 0.3
python3 - $LOG $PROBE $PID <<'P'
import json, re, subprocess, sys
log, probe, pid = sys.argv[1:4]
s = json.loads([l for l in open(log, errors='replace') if 'state {' in l][-1].split('state ', 1)[1])
x, y, w, h = s['sheetTL']; fx, fy, fw, fh = s['screen']['frameTL']; H = None
main = 1117  # height of the main display: AppKit counts from its bottom
def scan(label, ytop, x0, x1):
    r = subprocess.run([probe, 'scan', str(main - ytop), str(x0), str(x1), '7', pid], capture_output=True, text=True).stdout.strip()
    print(f'{label:34s}{r}')
scan('through the sheet', y + h / 2, fx + 3, fx + fw - 3)
scan('6 pt below the sheet', y + h + 6, fx + 3, fx + fw - 3)
scan('60 pt below (shadow)', y + h + 60, fx + 3, fx + fw - 3)
scan('menu bar', fy + 8, fx + 3, fx + fw - 3)
scan('between menu bar and sheet', y - 5, fx + 3, fx + fw - 3)
print('sheet', x, y, w, h, 'window', s['windowTL'])
P
c mem; c hide; sleep 1; unlock
sleep 4; a=$(cpu); sleep 12; b=$(cpu); echo "hidden, 12 s: $((b-a)) x 10 ms of CPU"
c mem; sleep 0.3; grep -a "mem " $LOG | tail -2
