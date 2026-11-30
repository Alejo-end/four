# Measures probe11: LIVE reads grains behind a live write head and never
# across the place where the newest sample meets the oldest. A grain that did
# would print a step: broadband sound above 2.5 kHz over a tone of 437 Hz.
# usage: an_probe11.py <work> <tag>
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
d, tag = sys.argv[1], sys.argv[2]
SR = 48000
x, sr = sf.read(f'{d}/{tag}_live.wav')
assert sr == SR and x.shape[1] == 4, (sr, x.shape)
sos = butter(4, 2500, 'hp', fs=SR, output='sos')

def rms_db(ch, t0, t1):
    y = x[int(t0 * SR): int(t1 * SR), ch]
    return 20 * np.log10(max(np.sqrt(np.mean(y ** 2)), 1e-12))

def hf(ch, t0, t1):
    """the largest sound above 2.5 kHz in 50 ms steps, against the tone's peak, in dB"""
    h = sosfilt(sos, x[:, ch])
    worst = -200.0
    for a in np.arange(t0, t1, 0.05):
        i, j = int(a * SR), int((a + 0.05) * SR)
        pk = np.sqrt(2) * np.sqrt(np.mean(x[i:j, ch] ** 2))
        if pk > 1e-4:
            worst = max(worst, 20 * np.log10(max(np.max(np.abs(h[i:j])), 1e-12) / pk))
    return worst

y = np.abs(x[:, 0]); on = np.argmax(y > 1e-3)
print(f"LIVE first sound at grain position 0: {on / SR * 1000:.1f} ms")
print(f"LIVE above 2.5 kHz, pitch 1 at the head: {hf(0, 0.5, 6.9):.1f} dB")
print(f"LIVE above 2.5 kHz, pitch 2 at the head: {hf(1, 0.5, 6.9):.1f} dB")
print(f"LIVE above 2.5 kHz, STRETCH round the ring: {hf(2, 2.3, 6.9):.1f} dB")
print(f"LIVE above 2.5 kHz, pitch 0.5, locked at 6 s: {hf(3, 0.5, 9.9):.1f} dB")
print(f"LIVE level, open, after the input stops: {rms_db(0, 8.5, 9.9):.1f} dB")
print(f"LIVE locked holds its level: {rms_db(3, 8.5, 9.9) - rms_db(3, 4.0, 5.9):.2f} dB")
print(f"LIVE level against the tone: {rms_db(0, 2.0, 6.0) - 20 * np.log10(0.25 / np.sqrt(2)):.1f} dB")
