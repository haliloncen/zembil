#!/usr/bin/env python3
# Builds the Q5 legibility table from leg/*.png using panel-measure. usage: contrast-table.py <legdir> <screen>
import json, subprocess, sys, glob, os, re
D, S = sys.argv[1], sys.argv[2]
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '.build', 'release', 'panel-measure')
meas = json.loads(open(f'{D}/measure-s{S}.json').read())
w = meas['rectTL'][2]; fg = meas['fgSpan']; bg = meas['bgSpan']
rows = []
for f in sorted(glob.glob(f'{D}/s{S}-*.png')):
    m = re.match(rf's{S}-(white|black)-k(\d)-(.+)-([\d.]+)\.png', os.path.basename(f))
    if not m: continue
    out = subprocess.run([M, 'contrast', f, str(w), str(fg[0]), str(fg[1]), str(bg[0]), str(bg[1])], capture_output=True, text=True).stdout
    r = json.loads(out)
    rows.append(dict(plate=m[1], key=m[2], mode=m[3], op=m[4], **r))
json.dump(rows, open(f'{D}/contrast-s{S}.json', 'w'), indent=1)
modes = ['glass', 'glass-sibling', 'vev', 'clear', 'opaque']
for plate in ['white', 'black']:
    print(f'\n### backplate {plate}')
    print('| mode | key | 0.6 | 0.7 | 0.8 | 0.85 | bg @0.8 |')
    print('|---|---|---|---|---|---|---|')
    for mode in modes:
        for key in ['1', '0']:
            sel = {r['op']: r for r in rows if r['plate'] == plate and r['mode'] == mode and r['key'] == key}
            if not sel: continue
            cells = [f"{sel[o]['ratio']:.2f}" if o in sel else '-' for o in ['0.6', '0.7', '0.8', '0.85']]
            bg08 = sel.get('0.8', {}).get('bg', '-'); fg08 = sel.get('0.8', {}).get('fg', '-')
            print(f"| {mode} | {'key' if key=='1' else 'non-key'} | " + ' | '.join(cells) + f" | {bg08} (fg {fg08}) |")
