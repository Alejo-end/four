# Measures probe14: LIVE's feedback (the 109th change). The loop is bounded
# and keeps no DC; at 0.5 it dies away; at 0 the ring empties as before; with
# feedback no grain reads across the seam; a step of the knob does not click.
# usage: an_probe14.py <work> <tag>
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
d, tag = sys.argv[1], sys.argv[2]
SR = 48000
x, sr = sf.read(f'{d}/{tag}_fb.wav')
assert sr == SR and x.shape[1] == 7, (sr, x.shape)

def rms_db(ch, t0, t1):
    y = x[int(t0 * SR): int(t1 * SR), ch]
    return 20 * np.log10(max(np.sqrt(np.mean(y ** 2)), 1e-12))

print(f"LIVE fb 1, a tone of 2 s and 118 s of silence: largest peak {np.max(np.abs(x[:, 0:2])):.3f}")
for ch, side in ((0, 'L'), (1, 'R')):
    print(f"LIVE fb 1, the mean of the last 10 s, {side}: {abs(np.mean(x[-10 * SR:, ch])):.6f}")
print(f"LIVE fb 1, level of the last 10 s: {rms_db(0, 110, 120):.1f} dB")
# the input stops at 2.03 s: 1 s and 2 s after it
print(f"LIVE fb 0.5, level 2 s after the input stops against 1 s after: "
      f"{rms_db(2, 4.0, 4.5) - rms_db(2, 3.0, 3.5):.1f} dB")
print(f"LIVE fb 0, level after the input stops: {rms_db(3, 8.5, 9.9):.1f} dB")

sos = butter(4, 2500, 'hp', fs=SR, output='sos')
h = sosfilt(sos, x[:, 4])
worst = -200.0
for t in np.arange(0.5, 6.9, 0.05):
    i, j = int(t * SR), int((t + 0.05) * SR)
    pk = np.sqrt(2) * np.sqrt(np.mean(x[i:j, 4] ** 2))
    if pk > 1e-4:
        worst = max(worst, 20 * np.log10(max(np.max(np.abs(h[i:j])), 1e-12) / pk))
print(f"LIVE fb 0.7, above 2.5 kHz, pitch 1 at the head: {worst:.1f} dB")

y = x[int(2.5 * SR): int(4.0 * SR), 5]
d2 = np.abs(np.diff(y, 2))
print(f"LIVE fb step 0 to 1, the largest second difference: {d2.max():.5f}")
y0 = x[int(1.0 * SR): int(2.5 * SR), 5]
print(f"LIVE fb 0 before the step, the largest second difference: {np.abs(np.diff(y0, 2)).max():.5f}")
