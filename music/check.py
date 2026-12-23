"""Measures the finished files: python check.py [names]. It cannot say whether anything is beautiful."""
import glob
import os
import sys
import numpy as np

SR = 44100


def k_weight(x):
    """The ear's weighting from the broadcast loudness standard (ITU-R BS.1770)."""
    size = 1 << int(np.ceil(np.log2(len(x) + 4096)))
    f = np.fft.rfftfreq(size, 1 / SR)
    w = 2 * np.pi * np.maximum(f, 1e-6)
    s = 1j * w
    w1, q1, g = 2 * np.pi * 1681.97, 0.7072, 10 ** (4.0 / 20)
    shelf = (g * s**2 + np.sqrt(g) * w1 / q1 * s + w1**2) / (s**2 + w1 / q1 * s + w1**2)
    w2, q2 = 2 * np.pi * 38.135, 0.5003
    high = s**2 / (s**2 + w2 / q2 * s + w2**2)
    return np.fft.irfft(np.fft.rfft(x, size, axis=0) * (shelf * high)[:, None], size, axis=0)[:len(x)]


def blocks(x, seconds=0.4, hop=0.1):
    y = k_weight(x)
    p = np.concatenate([[0], np.cumsum((y**2).sum(axis=1))])
    n, h = int(seconds * SR), int(hop * SR)
    i = np.arange(0, max(1, len(y) - n), h)
    return -0.691 + 10 * np.log10((p[np.minimum(i + n, len(y))] - p[i]) / n + 1e-12)


def loudness(x):
    b = blocks(x)
    b = b[b > -70]
    mean = lambda v: 10 * np.log10(np.mean(10 ** (v / 10)))
    return float(mean(b[b > mean(b) - 10]))


def report(path):
    from instruments import read_wav
    x, _ = read_wav(path)
    body = x[:np.max(np.nonzero(np.abs(x).max(axis=1) > 2e-4)[0]) + 1]
    st = blocks(body, 3.0, 0.5)
    P = np.zeros(8193)
    for a in range(0, len(body) - 16384, 8192):
        P += np.abs(np.fft.rfft(body[a:a + 16384].mean(axis=1) * np.hanning(16384))) ** 2
    f = np.fft.rfftfreq(16384, 1 / SR)
    share = lambda lo, hi: 100 * P[(f >= lo) & (f < hi)].sum() / P.sum()
    jump = np.abs(np.diff(x, axis=0)).max()
    corr = np.corrcoef(body.T)[0, 1]
    print(f"{os.path.basename(path):34s} {len(x) / SR:6.2f} s | peak {20 * np.log10(np.abs(x).max()):5.1f} dB | loudness {loudness(body):5.1f} "
          f"| quiet {np.percentile(st, 5):5.1f} loud {st.max():5.1f} | <80 {share(0, 80):4.1f}% 80-200 {share(80, 200):4.1f}% 200-500 {share(200, 500):4.1f}% "
          f"500-2k {share(500, 2000):4.1f}% 2k-5k {share(2000, 5000):5.2f}% >5k {share(5000, 22050):5.3f}% | biggest step {jump:.3f} "
          f"| start {np.abs(x[0]).max():.5f} end {np.abs(x[-1]).max():.5f} wrap {np.abs(x[0] - x[-1]).max():.5f} | L/R {corr:4.2f}")


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    for q in sys.argv[1:] or sorted(glob.glob(os.path.join(here, "*.wav"))):
        report(q if os.path.isabs(q) else os.path.join(here, q))
