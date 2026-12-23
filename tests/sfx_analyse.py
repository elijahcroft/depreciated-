"""Per-sound levels from tests/out/sfx_capture.wav (made by sfx_probe.gd). Needs numpy."""
import json, os, sys, wave
import numpy as np

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
name = sys.argv[1] if len(sys.argv) > 1 else "sfx_capture"
w = wave.open(os.path.join(out, name + ".wav"))
rate, width = w.getframerate(), w.getsampwidth()
assert width == 2, width
x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels())[:, 0] / 32768.0  # the left: the louder one, where they differ
print(f"{len(x) / rate:.1f} s at {rate} Hz, overall peak {abs(x).max():.3f}")
print(f"{'sound':16} {'peak':>6} {'rms':>7} {'>150Hz rms':>10} {'>150Hz':>7} {'200-4k':>7}")
for name, a, b in json.load(open(os.path.join(out, name + ".json"))):
    s = x[int(max(a, 0) * rate):int(b * rate)]
    p = abs(np.fft.rfft(s)) ** 2
    f = np.fft.rfftfreq(len(s), 1 / rate)
    total = p.sum() + 1e-20
    hi, mid = p[f > 150].sum() / total, p[(f > 200) & (f < 4000)].sum() / total
    rms = np.sqrt((s ** 2).mean())
    print(f"{name:16} {abs(s).max():6.3f} {rms:7.4f} {rms * np.sqrt(hi):10.4f} {hi:7.0%} {mid:7.0%}")
