# What the built-in display showed during each opening: python3 trace.py <dir>...
# The first interval is the display waking up from its idle rate and is listed, not counted.
# A frame is *new* when the sheet was committed at a new position between the previous composite and this one.
import json, re, sys, xml.etree.ElementTree as ET
def rows(path):
    ids = {}
    for _, el in ET.iterparse(path, events=('end',)):
        if el.get('id'): ids[(el.tag, el.get('id'))] = (el.text, el.get('fmt'))
        if el.tag == 'row':
            yield [ids.get((c.tag, c.get('ref'))) if c.get('ref') else (c.text, c.get('fmt')) for c in el]
def sec(x):
    m = re.match(r'(\d+):(\d+)\.(\d+)\.(\d+)', x or '')
    return int(m[1]) * 60 + int(m[2]) + int(m[3]) / 1e3 + int(m[4]) / 1e6 if m else None
total = {}
for d in sys.argv[1:]:
    t0 = int(open(f'{d}/start.txt').read()) * 125 / 3 / 1e9
    # shown at, composited at; two quanta per refresh = the 120 Hz display
    swaps = [(sec(r[0][1]), sec(r[9][1])) for r in rows(f'{d}/display-surface-swap.xml') if r[10][1] == '2' and sec(r[9][1])]
    on = False
    for line in open(f'{d}/app.log', errors='replace'):
        on = on or 'MARK start' in line
        m = re.search(r'watch (\{.*\})', line)
        if not on or not m: continue
        w = json.loads(m[1])
        if not w['label'].startswith('show') or not w['commits']: continue
        a = w['machSeconds'] - t0
        c, last = w['commits'], w['commits'][-1]
        near = [((s - a) * 1000, (g - a) * 1000) for s, g in swaps if -60 < (s - a) * 1000 < last + 60]
        near.insert(0, (-1e9, -1e9))   # an idle display may not have composited anything for a while
        new = []   # times at which the display showed a new position
        for (s0, g0), (s1, g1) in zip(near, near[1:]):
            if any(g0 < t <= g1 for t in c): new.append(s1)
        if len(new) < 5: continue
        gaps = [b - a_ for a_, b in zip(new, new[1:])]
        late = sum(1 for g in gaps[1:] if g > 12); half = late >= 10
        link = len(w['lateMoving']) if isinstance(w['lateMoving'], list) else w['lateMoving']
        total.setdefault(d, []).append((late, half, link, new[0]))
        print(f"first new frame on glass {new[0]:5.1f} ms | late {late:2d}/{len(gaps)} {'HALF RATE' if half else ''} | gaps {' '.join(f'{g:.0f}' for g in gaps[:26])} | link late {w['late']}")
for d, r in total.items():
    f = sorted(x[3] for x in r)
    print(f"{d.split('/')[-1]}: n={len(r)} half-rate={sum(x[1] for x in r)} without-late={sum(x[0] == 0 for x in r)} one-late={sum(x[0] == 1 for x in r)} link-late={sum(x[2] > 0 for x in r)} first median={f[len(f)//2]:.1f} max={f[-1]:.1f}")
