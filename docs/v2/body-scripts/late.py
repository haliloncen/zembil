# Summary of `watch` lines: python3 late.py <log>...
import json, re, sys
for path in sys.argv[1:]:
    shows, hides, mem, on = [], [], [], False
    for line in open(path, errors='replace'):
        if 'MARK start' in line: on = True
        if not on: continue
        m = re.search(r'watch (\{.*\})', line)
        if m:
            d = json.loads(m[1]); (shows if d['label'].startswith('show') else hides).append(d)
        m = re.search(r'mem visible=false .*footprint=(\d+)MB', line)
        if m: mem.append(int(m[1]))
    def line(name, xs):
        if not xs: return
        bad = [x for x in xs if x['late']]
        mov = [x for x in xs if x['lateMoving']]
        first = sorted(x['firstMoveMs'] for x in xs)
        print(f"{name}: n={len(xs)} with-late={len(bad)} (while moving {len(mov)}) late-frames={sum(len(x['late']) for x in xs)} "
              f"longest={max(x['longestMs'] for x in xs)} first-move median={first[len(first)//2]} max={first[-1]}")
    print(path.split('/')[-1], 'hidden footprint MB', (min(mem), max(mem)) if mem else '-')
    line(' show', shows); line(' hide', hides)
    for x in shows:
        if x['late'] or len(sys.argv) == 2: print('   ', x['firstMoveMs'], x['late'], '| busy', ' '.join(x['busy'][:6]), '|', x['extra'])
