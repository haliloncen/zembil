#!/usr/bin/env python3
# Summarises cost/*.txt: median and max %CPU of WindowServer and panel-spike per phase (first top sample dropped).
import glob, os, re, statistics, sys
D, WS, ME = sys.argv[1], sys.argv[2], sys.argv[3]
rows = {}
for f in sorted(glob.glob(f'{D}/*.txt')):
    tag, phase = os.path.basename(f)[:-4].split('-', 1)
    ws, me = [], []
    for line in open(f):
        m = re.match(r'\s*(\d+)\s+([\d.]+)', line)
        if not m: continue
        (ws if m[1] == WS else me if m[1] == ME else []).append(float(m[2]))
    g = []
    gp = f[:-4] + '.gpu'
    if os.path.exists(gp):
        g = [int(x) for x in re.findall(r'=(\d+)', open(gp).read())][2:]
    rows[(tag, phase)] = (ws[1:], me[1:], g)
print('| run | phase | WindowServer %CPU median (min–max) | panel-spike %CPU median | GPU device % median (min–max, n) |')
print('|---|---|---|---|---|')
for (tag, phase), (ws, me, g) in rows.items():
    f = lambda v: f'{statistics.median(v):.1f} ({min(v):.1f}–{max(v):.1f})' if v else '-'
    gs = f'{statistics.median(g):.0f} ({min(g)}–{max(g)}, {len(g)})' if g else '-'
    print(f'| {tag} | {phase} | {f(ws)} | {statistics.median(me) if me else float("nan"):.1f} | {gs} |')
