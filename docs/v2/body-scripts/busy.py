# Main-thread load per movement, from `watch` lines: python3 busy.py <log>
import json, re, sys
on = False
for l in open(sys.argv[1], errors='replace'):
    on = on or 'MARK start' in l
    m = re.search(r'watch (\{.*\})', l)
    if on and m:
        w = json.loads(m[1]); b = [float(x.split('+')[1].split('(')[0]) for x in w['busy']]
        print(f"{w['label']:8s} frames {w['frames']:3d}  main loop >4 ms: {len(b):2d}  >8.3 ms: {sum(x > 8.3 for x in b):2d}  longest {max(b or [0]):5.1f} ms  link late {len(w['late'])}")
