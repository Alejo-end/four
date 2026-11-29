# Measures probe13: the three grain randoms of GRAIN and LIVE (the 108th change).
#   REVERSE: over a rising chirp, the pitch inside each grain rises forwards
#     and falls backwards (the median slope of the grains, in Hz across a grain)
#   SCALE: OCT over a tone of 437.3 Hz puts the grains on its octaves: little
#     energy outside 6% bands round x0.25, 0.5, 1, 2 and 4, and at least two
#     of them sound
#   LEVEL: reverse and the level random keep the cloud's level (noise)
#   LIVE: a reversed grain reads no step across the seam (probe11's rows) and
#     none from the wrong place where a short ring wraps (probe12's sweep)
# usage: an_probe13.py <work> <tag>
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, welch
d, tag = sys.argv[1], sys.argv[2]
SR = 48000

def rd(name):
    x, sr = sf.read(f'{d}/{tag}_{name}.wav')
    assert sr == SR, sr
    return x if x.ndim == 1 else x[:, 0]

def rms_db(y, t0, t1):
    y = y[int(t0 * SR): int(t1 * SR)]
    return 20 * np.log10(max(np.sqrt(np.mean(y ** 2)), 1e-12))

# REVERSE: each grain is a burst with silence round it (2 a second, 0.25 s)
def slopes(y):
    env = np.convolve(np.abs(y), np.ones(480) / 480, 'same')
    on = env > 0.02 * env.max()
    edges = np.flatnonzero(np.diff(on.astype(int)))
    out = []
    for a, b in zip(edges[::2], edges[1::2]):
        if b - a < int(0.2 * SR) or a < int(4.3 * SR):
            continue
        n = (b - a) // 3
        def peak(seg):
            S = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), 1 << 16))
            return np.argmax(S) * SR / (1 << 16)
        out.append(peak(y[b - n:b]) - peak(y[a:a + n]))
    return out

for name, label in (('up', 'grain_rev 0'), ('down', 'grain_rev 1')):
    s = slopes(rd(name))
    print(f"GRAIN slope inside a grain over a rising chirp, {label}: {np.median(s) if s else 0:.1f} Hz "
          f"({len(s)} grains, {sum(1 for v in s if v > 0)} rising)")

# SCALE
y = rd('oct')[int(5 * SR):]
f, P = welch(y, SR, nperseg=1 << 15)
band = np.zeros_like(f, dtype=bool)
lv = []
for m in (0.25, 0.5, 1, 2, 4):
    c = 437.3 * m
    b = np.abs(f - c) <= 0.06 * c
    band |= b
    lv.append(10 * np.log10(P[b].sum() / P.sum() + 1e-20))
print(f"GRAIN OCT energy outside the octaves' 6% bands: {10 * np.log10(P[~band].sum() / P.sum() + 1e-20):.1f} dB")
print(f"GRAIN OCT bands above -20 dB: {sum(1 for v in lv if v > -20)} ({', '.join(f'{v:.1f}' for v in lv)})")

# LEVEL
l0 = rms_db(rd('lv0'), 5, 14)
print(f"GRAIN level, grain_rev 1 against 0: {rms_db(rd('rev'), 5, 14) - l0:+.2f} dB")
print(f"GRAIN level, grain_amp 1 against 0: {rms_db(rd('amp'), 5, 14) - l0:+.2f} dB")
a, b = rd('amp'), rd('lv0')
print(f"GRAIN grain_amp 1 against 0, largest difference: {np.max(np.abs(a - b)):.3g}")

# LIVE
sos = butter(4, 2500, 'hp', fs=SR, output='sos')
def hf(y, t0, t1):
    h = sosfilt(sos, y)
    worst = -200.0
    for t in np.arange(t0, t1, 0.05):
        i, j = int(t * SR), int((t + 0.05) * SR)
        pk = np.sqrt(2) * np.sqrt(np.mean(y[i:j] ** 2))
        if pk > 1e-4:
            worst = max(worst, 20 * np.log10(max(np.max(np.abs(h[i:j])), 1e-12) / pk))
    return worst
print(f"LIVE reversed, above 2.5 kHz, pitch 1 at the head: {hf(rd('lp1'), 0.5, 6.9):.1f} dB")
print(f"LIVE reversed, above 2.5 kHz, pitch 2 at the head: {hf(rd('lp2'), 0.5, 6.9):.1f} dB")
N = 2048
fr = np.fft.rfftfreq(N, 1 / SR)
y, worst = rd('lsw'), -200.0
for i in range(int(1.0 * SR), len(y) - N, 128):
    t = (i + N / 2) / SR
    fc = 300 + 900 * (t - 0.36 - 0.03)
    S = np.abs(np.fft.rfft(y[i:i + N] * np.hanning(N))) ** 2
    worst = max(worst, 10 * np.log10(S[np.abs(fr - fc) > 170].sum() / (S.sum() + 1e-20) + 1e-20))
print(f"LIVE reversed, off the sweep, ring 0.5 s, density 113.7: {worst:.1f} dB")
