#!/usr/bin/env python3
"""Rebuild doc/gifs/ from four's real screen clips. Stdlib only.

usage: python3 test/uisim/gifs.py [lua]

Run it from the repository root. `lua` is the interpreter that renders, and
the default is the LUA53 variable or `lua`. Use Lua 5.3, norns' version, as
export_clips.lua says.

It runs test/uisim/export_clips.lua into a temporary folder, so every frame
is the screen that four.lua drew after one tick of its own frame loop. Each
clip becomes doc/gifs/<name>.gif:
  - 128 x 64 at 4x, nearest scaling, so each OLED pixel is a 4 x 4 block.
  - The 16 levels in the warm OLED colour of the website (four-site
    src/four-screen.ts: DARK, LIT and its gamma of 1.25).
  - 15 frames a second, the device's frame clock. A GIF counts in hundredths
    of a second, so the delays run 7, 7, 6: three frames in 0.2 s.
  - Only the looping part of each clip (export_clips' loop_start to its
    end). A GIF repeats from its first frame, and the page pop before the
    loop would jump at every pass. The opening has no loop: it plays once
    and holds its last frame for two seconds.
It prints each GIF's frames, size and wrap: the pixels that change from the
last frame to the first, beside the median and the largest step inside.
It removes every other gif in doc/gifs/.
"""
import json, os, pathlib, struct, subprocess, sys, tempfile, zlib

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
OUT = ROOT / "doc" / "gifs"
SCALE = 4
W, H = 128, 64

# the website's OLED: four-site src/four-screen.ts
DARK = (7, 7, 8)
LIT = (246, 236, 214)

# export_clips id -> doc/gifs name (the page names the player reads)
NAMES = {"intro": "opening", "mix": "master"}


def palette():
    out = bytearray()
    for level in range(16):
        t = (level / 15) ** 1.25
        out += bytes(round(d + (l - d) * t) for d, l in zip(DARK, LIT))
    return bytes(out)


def read_sheet(path):
    """An 8-bit grey PNG as written by pgm2png.py (filter 0) -> levels 0..15."""
    data = path.read_bytes()
    pos, idat, w, h = 8, b"", 0, 0
    while pos < len(data):
        n = struct.unpack(">I", data[pos:pos + 4])[0]
        tag, body = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + n]
        if tag == b"IHDR":
            w, h, depth, ctype = struct.unpack(">IIBB", body[:10])
            assert depth == 8 and ctype == 0, "grey 8-bit only"
        elif tag == b"IDAT":
            idat += body
        pos += 12 + n
    raw = zlib.decompress(idat)
    rows = []
    for y in range(h):
        line = raw[y * (w + 1):(y + 1) * (w + 1)]
        assert line[0] == 0, "filter 0 only"
        rows.append(bytes(v // 17 for v in line[1:]))
    return w, h, rows


def frames_of(path):
    w, h, rows = read_sheet(path)
    assert w == W and h % H == 0
    return [b"".join(rows[i * H:(i + 1) * H]) for i in range(h // H)]


def diff(a, b):
    return sum(1 for x, y in zip(a, b) if x != y)


def lzw(indices, min_size):
    """GIF LZW of a list of colour indices -> sub-blocks."""
    clear, end = 1 << min_size, (1 << min_size) + 1
    size, nxt = min_size + 1, end + 1
    table = {bytes([i]): i for i in range(clear)}
    out, acc, nbits = bytearray(), 0, 0

    def emit(code):
        nonlocal acc, nbits
        acc |= code << nbits
        nbits += size
        while nbits >= 8:
            out.append(acc & 255)
            acc >>= 8
            nbits -= 8

    emit(clear)
    cur = b""
    for i in indices:
        k = cur + bytes([i])
        if k in table:
            cur = k
            continue
        emit(table[cur])
        if nxt < 4096:
            table[k] = nxt
            nxt += 1
            if nxt > (1 << size) and size < 12:
                size += 1
        else:
            emit(clear)
            table = {bytes([j]): j for j in range(clear)}
            size, nxt = min_size + 1, end + 1
        cur = bytes([i])
    if cur:
        emit(table[cur])
    emit(end)
    if nbits:
        out.append(acc & 255)
    blocks = bytearray()
    for i in range(0, len(out), 255):
        part = out[i:i + 255]
        blocks += bytes([len(part)]) + part
    return bytes(blocks) + b"\x00"


TRANSPARENT = 16  # index past the 16 levels: "as the frame before"


def write_gif(path, frames, delays):
    sw, sh = W * SCALE, H * SCALE
    pal = palette() + bytes(3 * 16)  # 32 entries, the last 16 unused
    gif = bytearray(b"GIF89a")
    gif += struct.pack("<HHBBB", sw, sh, 0xF4, 0, 0)  # global table of 32
    gif += pal
    gif += b"\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00"  # loop forever
    prev = None
    for f, delay in zip(frames, delays):
        if prev is None:
            x0, y0, x1, y1 = 0, 0, W - 1, H - 1
        else:
            ch = [i for i in range(W * H) if f[i] != prev[i]]
            if ch:
                xs = [i % W for i in ch]
                ys = [i // W for i in ch]
                x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
            else:
                x0 = x1 = y0 = y1 = 0
        idx = bytearray()
        for y in range(y0, y1 + 1):
            row = bytearray()
            for x in range(x0, x1 + 1):
                v = f[y * W + x]
                same = prev is not None and prev[y * W + x] == v
                row += bytes([TRANSPARENT if same else v]) * SCALE
            idx += bytes(row) * SCALE
        gif += b"\x21\xF9\x04" + struct.pack("<BHB", 0x05, delay, TRANSPARENT) + b"\x00"
        gif += b"\x2C" + struct.pack(
            "<HHHHB", x0 * SCALE, y0 * SCALE, (x1 - x0 + 1) * SCALE, (y1 - y0 + 1) * SCALE, 0)
        gif += b"\x05" + lzw(idx, 5)
        prev = f
    gif += b"\x3B"
    path.write_bytes(bytes(gif))


def main():
    lua = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("LUA53", "lua")
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([lua, "test/uisim/export_clips.lua", "four.lua", tmp],
                       cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
        index = json.loads((pathlib.Path(tmp) / "clips.json").read_text())
        made = set()
        for clip in index["clips"]:
            frames = frames_of(pathlib.Path(tmp) / clip["file"])
            start = clip["loop_start"]
            loops = start < len(frames)
            if loops:
                frames = frames[start:]
            delays = [(7, 7, 6)[i % 3] for i in range(len(frames))]
            if not loops:
                delays[-1] = 200
            name = NAMES.get(clip["id"], clip["id"]) + ".gif"
            write_gif(OUT / name, frames, delays)
            made.add(name)
            steps = sorted(diff(frames[i], frames[i + 1]) for i in range(len(frames) - 1))
            wrap = diff(frames[-1], frames[0]) if loops else None
            size = (OUT / name).stat().st_size
            print(f"{name:18} {len(frames):4d} frames {size / 1024:7.0f} KB  "
                  + (f"wrap {wrap:4d}  steps: median {steps[len(steps) // 2]:4d}, "
                     f"largest {steps[-1]:4d}" if loops else "plays once, holds 2 s"))
    for old in OUT.glob("*.gif"):
        if old.name not in made:
            old.unlink()


if __name__ == "__main__":
    main()
