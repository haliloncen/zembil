#!/bin/zsh
# Late frames: 15 key shows against 15 no-key shows, without the spike's snapshots in between.
source "${0:A:h}/lib.sh"
lock
c screen 0; c preset ust; c backdrop glass; c opacity 0.8; c backplate off; c anim transform
echo "MARK keyloop key" >> $OUT/app.log; c loop 15 key; sleep 13.5
echo "MARK keyloop nokey" >> $OUT/app.log; c loop 15; sleep 13.5
echo "held $(held) s"
unlock
python3 - "$OUT/app.log" <<'PY'
import re, sys
mode = None; R = {}
for l in open(sys.argv[1]):
    m = re.search(r'MARK keyloop (\w+)', l)
    if m: mode = m[1]
    m = re.search(r'pacing show: .*max=([\d.]+) late\(>1.5x\)=(\d+)', l)
    if m and mode: R.setdefault(mode, []).append((int(m[2]), float(m[1])))
for k, v in R.items(): print(k, 'shows', len(v), 'with a late frame', sum(x[0] > 0 for x in v), 'late frames', sum(x[0] for x in v), 'max ms', max(x[1] for x in v))
PY
