# Measures probe12: after a lock the read is again at the grain position's
# delay behind the write head, and a short ring with a dense cloud reads no
# grain from the wrong place where the ring wraps.
# The input is a sweep of 900 Hz a second from 300 Hz, so the output's
# frequency says how far behind the input the read is.
# usage: an_probe12.py <work> <tag>
import sys, numpy as np, soundfile as sf
d, tag = sys.argv[1], sys.argv[2]
x, sr = sf.read(f'{d}/{tag}_r.wav')
assert sr == 48000 and x.shape[1] == 4, (sr, x.shape)
N = 2048
win = np.hanning(N)
fr = np.fft.rfftfreq(N, 1 / sr)

def spec(y, i):
    return np.abs(np.fft.rfft(y[i:i + N] * win)) ** 2

def peak_hz(S):
    k = int(np.argmax(S[1:-1])) + 1
    a, b, c = np.log(S[k - 1:k + 2] + 1e-30)
    return fr[k] + 0.5 * (a - c) / (a - 2 * b + c) * (fr[1] - fr[0])

def delay_at(ch, t):
    i = int(t * sr) - N // 2
    return (300 + 900 * t - peak_hz(spec(x[:, ch], i))) / 900

for ch, name, ts in ((0, "locked and open again", (6.0, 7.0, 8.0, 9.0)),
                     (1, "first open at 1.5 s", (4.0, 6.0, 8.0, 9.0))):
    v = [delay_at(ch, t) for t in ts]
    print(f"LIVE delay, {name}: worst {max(abs(a - 1.0) for a in v):.3f} s off 1.0 s "
          f"({', '.join(f'{a:.3f}' for a in v)})")

# a grain from the wrong place is energy away from the sweep's frequency
for ch, name in ((2, "density 113.7"), (3, "density 131.1")):
    y, worst = x[:, ch], -200.0
    for i in range(int(1.0 * sr), len(y) - N, 128):
        t = (i + N / 2) / sr
        f = 300 + 900 * (t - 0.36 - 0.03)
        S = spec(y, i)
        worst = max(worst, 10 * np.log10(S[np.abs(fr - f) > 170].sum() / (S.sum() + 1e-20) + 1e-20))
    print(f"LIVE off the sweep, ring 0.5 s, {name}: {worst:.1f} dB")
