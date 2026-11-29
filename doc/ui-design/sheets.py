"""sheets.py <pgm dir> <out dir>: PNGs, GIFs, the sheet of pages and the sheet of animations."""
import sys, pathlib
from PIL import Image, ImageDraw
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
only = sys.argv[3] if len(sys.argv) > 3 else None
out.mkdir(parents=True, exist_ok=True)
BG, FG, DIM = (30, 31, 36), (225, 225, 230), (140, 142, 150)
def load(p):
    tok = p.read_text().split()
    w, h, mx = int(tok[1]), int(tok[2]), int(tok[3])
    im = Image.new("L", (w, h))
    im.putdata([min(255, int(v) * 255 // mx) for v in tok[4:4 + w * h]])
    return im
def big(im, s): return im.resize((im.width * s, im.height * s), Image.NEAREST)
def wrap(d, text, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        if d.textlength(cur + " " + w) > width and cur:
            lines.append(cur); cur = w
        else: cur = (cur + " " + w).strip()
    lines.append(cur)
    return lines
rest = [l.split("|") for l in (src / "rest.txt").read_text().splitlines() if l]
anims = [l.split("|") for l in (src / "anims.txt").read_text().splitlines() if l]
# single PNGs at 4x
for name, cap in rest:
    big(load(src / (name + ".pgm")), 4).save(out / (name[5:] + ".png"))
# the sheet of pages
def sheet(items, path, cols=4, s=3):
    pad, lab = 10, 26
    cw, ch = 128 * s + pad, 64 * s + pad + lab
    rows = (len(items) + cols - 1) // cols
    S = Image.new("RGB", (cols * cw + pad, rows * ch + pad), BG)
    d = ImageDraw.Draw(S)
    for i, (name, cap) in enumerate(items):
        x, y = pad + (i % cols) * cw, pad + (i // cols) * ch
        S.paste(big(load(src / (name + ".pgm")), s), (x, y + lab))
        for j, ln in enumerate(wrap(d, cap, 128 * s)[:2]):
            d.text((x, y + j * 12), ln, fill=FG if j == 0 else DIM)
    S.save(path)
if only:
    sheet([r for r in rest if only in r[0]], out / ("_part_" + only + ".png"))
else:
    sheet(rest, out / "_sheet_pages.png")
# GIFs and strips
rows = []
for name, n, keys, cap in anims:
    if only and only not in name: continue
    frames = [load(src / f"a_{name}_{t:02d}.pgm") for t in range(int(n))]
    g = [big(f, 4).convert("P", palette=Image.ADAPTIVE, colors=16) for f in frames]
    g[0].save(out / f"anim_{name}.gif", save_all=True, append_images=g[1:] + [g[-1]] * 6, duration=67, loop=0)
    ks = [int(k) for k in keys.split(",")]
    rows.append((name, cap, [frames[k] for k in ks], ks))
s, pad, lab = 2, 8, 16
W = pad + 6 * (128 * s + pad)
H = pad + len(rows) * (64 * s + pad + lab + 10)
S = Image.new("RGB", (W, max(H, 40)), BG)
d = ImageDraw.Draw(S)
y = pad
for name, cap, fr, ks in rows:
    d.text((pad, y), cap[:200], fill=FG)
    for i, f in enumerate(fr):
        x = pad + i * (128 * s + pad)
        S.paste(big(f, s), (x, y + lab))
        d.text((x + 2, y + lab + 64 * s), f"frame {ks[i]}", fill=DIM)
    y += 64 * s + pad + lab + 10
S.save(out / ("_part_anim_" + only + ".png" if only else "_sheet_animations.png"))
print(len(rest), "shots,", len(anims), "animations")
