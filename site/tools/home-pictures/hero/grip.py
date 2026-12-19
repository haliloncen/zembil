# Whether a capture shows the panel's resize grip. The grip follows the real pointer: when the owner's pointer is near the
# panel's left edge, a glass drop shows in the left margin (x 0..29, below the strip). Nothing is painted: a capture with
# the grip is taken again later. usage: python3 grip.py CAPTURE.png   (exit 0: clean, 1: grip)
import subprocess, sys
src = sys.argv[1]
H = int(subprocess.run(['magick', 'identify', '-format', '%h', src], capture_output=True, text=True).stdout)
raw = subprocess.run(['magick', src, '-crop', f'30x{H}+0+0', '+repage', '-colorspace', 'gray', '-depth', '8', 'gray:-'],
                     capture_output=True).stdout
lum = [max(raw[y * 30 + 4: y * 30 + 28]) for y in range(H)]
bright = [y for y in range(100, H - 70) if lum[y] > 70]
print(f'grip rows {bright[0]}..{bright[-1]}' if bright else 'clean')
sys.exit(1 if bright else 0)
