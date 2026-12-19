# Copies four of the app's demos into a scratch package and swaps their sample words for the site's (see Package.swift).
# Every swap must match exactly once (or the counted number of times), so a changed demo stops this instead of
# drawing the old words.  usage: python3 patch.py APP_PREVIEW OUT
import pathlib, plistlib, re, sys

app, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
here = pathlib.Path(__file__).resolve().parent
src = app / 'Sources'


def put(exe, name, text):
    d = out / 'Sources' / exe
    d.mkdir(parents=True, exist_ok=True)
    (d / name).write_text(text)


def swap(text, old, new, count=1, where=''):
    n = text.count(old)
    if n != count:
        sys.exit(f'{where}: expected {count}x {old!r}, found {n}')
    return text.replace(old, new)


def block(text, start, end, new, where=''):
    """Replaces from the line starting with `start` up to and including the first line equal to `end` after it."""
    m = re.search(rf'^{re.escape(start)}.*?^{re.escape(end)}\n', text, re.S | re.M)
    if not m:
        sys.exit(f'{where}: block {start!r} not found')
    return text[:m.start()] + new + text[m.end():]


def plist(demo, exe):
    p = plistlib.loads((src / demo / 'Info.plist').read_bytes())
    p['CFBundleIdentifier'] = f'works.halil.terminal.site-{exe}'
    p['CFBundleName'] = exe
    (out / 'plists').mkdir(parents=True, exist_ok=True)
    (out / 'plists' / f'{exe}.plist').write_bytes(plistlib.dumps(p))


# accounts-demo: Work's and Personal's made-up addresses carried a person's name.
for f in ['main.swift', 'OnScreen.swift']:
    t = (src / 'accounts-demo' / f).read_text()
    if f == 'main.swift':
        t = swap(t, '"halil@work.example"', '"work@company.example"', 2, f)
        t = swap(t, '"halil@personal.example"', '"me@personal.example"', 2, f)
    if 'halil@' in t:
        sys.exit(f'accounts {f}: a name is left')
    put('accounts-pictures', f, t)
plist('accounts-demo', 'accounts-pictures')

# smart-demo: an English project and session (english/), the rest as it is.
t = (src / 'smart-demo' / 'main.swift').read_text()
t = swap(t, '"logs/sunucu.log"', '"logs/server.log"', 1, 'smart main')
t = swap(t, '"src/arama/dizin.ts"', '"src/search/index.ts"', 1, 'smart main')
t = swap(t, '".dizin.ts.claude"', '".index.ts.claude"', 1, 'smart main')
put('smart-pictures', 'main.swift', t)
t = (src / 'smart-demo' / 'FakeTerminal.swift').read_text()
t = block(t, '        lines = [', '        ]', (here / 'english' / 'terminal-lines.swift').read_text(), 'FakeTerminal')
put('smart-pictures', 'FakeTerminal.swift', t)
put('smart-pictures', 'Samples.swift', (here / 'english' / 'Samples.swift').read_text())
plist('smart-demo', 'smart-pictures')

# tabs-demo: an English page behind the glass; the first tab is "catalog".
t = (src / 'tabs-demo' / 'main.swift').read_text()
t = block(t, '        let lines: [[(String, NSColor)]] = [', '        ]', (here / 'english' / 'page-lines.swift').read_text(), 'PageView')
t = swap(t, 'TabItem("katalog", id: "a")', 'TabItem("catalog", id: "a")', 1, 'tabs main')
put('tabs-pictures', 'main.swift', t)
put('tabs-pictures', 'Load.swift', (src / 'tabs-demo' / 'Load.swift').read_text())
plist('tabs-demo', 'tabs-pictures')

# split-demo: the second tab's progress as a number, so the app formats it; tabs-demo's language list (split-demo has none).
t = (src / 'split-demo' / 'SplitDemo.swift').read_text()
t = swap(t, 'TabItem("pnpm test", accessory: .text("%68"))', 'TabItem("pnpm test", accessory: .progress(0.68))', 1, 'SplitDemo')
t = swap(t, 'TabItem("katalog")', 'TabItem("catalog")', 1, 'SplitDemo')
t = swap(t, '["1": "katalog",', '["1": "catalog",', 1, 'SplitDemo')
put('split-pictures', 'SplitDemo.swift', t)
for f in ['main.swift', 'DemoPane.swift']:
    put('split-pictures', f, (src / 'split-demo' / f).read_text())
plist('tabs-demo', 'split-pictures')
print('patched')
