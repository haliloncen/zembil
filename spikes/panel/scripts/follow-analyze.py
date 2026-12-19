#!/usr/bin/env python3
# Analyses follow/*.png: luminance stdev inside the animated sheet (blank right part), in the band of the
# full-size sheet that the animated sheet no longer covers, and outside the window (crisp reference).
import json, subprocess, sys, glob, os
D = sys.argv[1]
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '.build', 'release', 'panel-measure')
print('| capture | progress | inside animated sheet | full-size band not covered | below window (crisp ref) | verdict |')
print('|---|---|---|---|---|---|')
for js in sorted(glob.glob(f'{D}/*.json')):
    d = json.load(open(js)); png = js[:-5] + '.png'
    if not os.path.exists(png): continue
    wx, wy, ww, wh = d['windowTL']; ox, oy = wx - 40, wy; cw = ww + 80
    sx, sy, sw, sh = d['sheetTL']; ax, ay, aw, ah = d['animatedTL']
    if d['animationStyle'] == 'window':  # the window itself moved: animated = sheet moved with window
        ax, ay, aw, ah = sx, sy, sw, sh
    rel = lambda x, y, w, h: f'{x-ox:.1f},{y-oy:.1f},{w:.1f},{h:.1f}'
    inside = rel(ax + aw*0.70, ay + ah*0.25, aw*0.25, ah*0.5)
    band_h = (sy + sh) - (ay + ah)
    band = rel(sx + sw*0.70, ay + ah + 6, sw*0.25, max(2, band_h - 12)) if band_h > 60 else None
    ref = rel(sx + sw*0.3, wy + wh + 8, sw*0.4, 28)  # crisp checker below the window
    args = [M, 'stats', png, str(cw), inside, ref] + ([band] if band else [])
    r = json.loads(subprocess.run(args, capture_output=True, text=True).stdout)
    si, sr = r[0]['stdevL'], r[1]['stdevL']; sb = r[2]['stdevL'] if band else None
    blurred_in = si < 0.35 * sr
    follows = blurred_in and (sb is None or sb > 0.6 * sr)
    verdict = ('window alpha < 1 (fallback)' if d['animationStyle'] == 'window' else 'follows the transform') if follows else ('no blur inside' if not blurred_in else 'stays full size')
    if d['animationStyle'] == 'window' and not follows: verdict = f"window style, alpha {d['alpha']:.2f}"
    print(f"| {os.path.basename(png)} | {d['progress']:.2f} | {si} ({r[0]['mean']}) | {sb if sb is not None else '-'} | {sr} | {verdict} |")
