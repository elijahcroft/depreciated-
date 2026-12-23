"""The instruments. This file knows nothing about the music: it is handed notes and gives back sound.

    Piano    recorded (Salamander Grand Piano by Alexander Holm, CC-BY 3.0, see samples/salamander)
    Tine     a small warm thumb-piano tone. This is next door's own voice.
    Strings  a small muted string section
    Glass    a bowed glass
    Drone    a low note that breathes, made by freezing the recorded piano
    Room     the large dark space everything sits in

Every instrument has  play(notes, pedal, n) -> (n, 2) array, dry.
A note is a dict: t (s), dur (s), pitch (midi), vel (1-127), and optionally ghost, attack, release.
To swap an instrument, write a class with the same play() and name it in render.py.
"""
import os
import wave
import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))


# ---------------------------------------------------------------- small tools

def hz(m):
    return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)


def convolve(x, h):
    n = len(x) + len(h) - 1
    m = 1 << int(np.ceil(np.log2(n)))
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:n]


def ring(amp, s, n, block=1024):
    """Im(sum amp * exp(s * k)) for k = 0..n-1, as one matrix product."""
    nb = -(-n // block)
    a = amp[:, None] * np.exp(s[:, None] * (np.arange(nb) * block))
    b = np.exp(s[:, None] * np.arange(block))
    out = a.real.T.astype(np.float32) @ b.imag.astype(np.float32)
    out += a.imag.T.astype(np.float32) @ b.real.astype(np.float32)
    return out.reshape(-1)[:n].astype(np.float64)


def shape_noise(rng, n, gain):
    x = np.fft.rfft(rng.standard_normal(n))
    return np.fft.irfft(x * gain(np.fft.rfftfreq(n, 1 / SR)), n)


def bump(f, centre, octaves):
    return np.exp(-(np.log2(np.maximum(f, 1.0) / centre) / octaves) ** 2)


def slow_noise(rng, n, rate):
    """A smooth wandering line, about one standard deviation tall, that changes `rate` times a second."""
    k = max(4, int(n / SR * rate) + 4)
    pts = rng.standard_normal(k)
    x = np.arange(n) / SR * rate + rng.random()
    i = np.minimum(x.astype(int), k - 2)
    u = x - i
    u = u * u * (3 - 2 * u)
    return pts[i] * (1 - u) + pts[i + 1] * u


def ramp(n):
    return 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, max(n, 1)))


def add(out, at, x):
    a = int(round(at * SR))
    if a < 0:
        x, a = x[-a:], 0
    b = min(len(out), a + len(x))
    if b > a:
        out[a:b] += x[:b - a]


def pan(x, pos):
    """pos -1 (left) to 1 (right)."""
    th = np.pi / 4 * (1 + np.clip(pos, -1, 1))
    return np.stack([x * np.cos(th), x * np.sin(th)], axis=1) * np.sqrt(2)


# ---------------------------------------------------------------- piano

class Piano:
    folder = os.path.join(HERE, "samples", "salamander", "wav")
    felt = 0.6            # 0 = as recorded, 1 = softened
    sing = 13.0           # most dB the ring of a note may be lifted after the hammer, so a slow tune carries (0 = as recorded)
    level = 63.5          # where the recordings are pulled to, in this file's own loudness units
    sympathy = 0.10       # how much the open strings answer while the pedal is down
    _names = {"C": 0, "Ds": 3, "Fs": 6, "A": 9}

    def __init__(self):
        self.files = {}
        for name in os.listdir(self.folder):
            if name.endswith(".wav"):
                key = name[:-4]
                self.files[12 * (int(key[-1]) + 1) + self._names[key[:-1]]] = os.path.join(self.folder, name)
        self.keys = np.array(sorted(self.files))
        self._raw, self._note = {}, {}
        self._still_strings()
        self._thuds()

    # smooth "stretched" tuning, in cents, as a tuner would leave a grand
    def stretch(self, m):
        return np.interp(m, [21, 33, 45, 57, 69, 81, 93, 105], [-18, -9, -4, -1, 0, 3, 9, 20])

    def _load(self, k):
        if k in self._raw:
            return self._raw[k]
        x, _ = read_wav(self.files[k])
        a = np.abs(x).max(axis=1)
        on = int(np.argmax(a > a.max() * 0.03))
        lead = min(on, 260)
        x = x[on - lead:].copy()
        x[:200] *= ramp(200)[:, None]
        one = x[lead:lead + SR]
        # the two microphones sometimes hear a string in opposite phase; keep them agreeing
        if np.corrcoef(one.T)[0, 1] < -0.15:
            x[:, 1] *= -1
        # low notes a little left, high notes a little right, evenly across the keyboard
        rms = np.sqrt((x[lead:lead + SR] ** 2).mean(axis=0))
        side = np.clip((k - 62) / 34, -1, 1) * 2.0
        want = rms.mean() * 10 ** (np.array([-side, side]) / 40)
        x *= np.clip(want / rms, 0.4, 2.5)
        # how far is this string from where the tuning should be
        f = float(hz(k))
        nf = 1 << 20
        seg = x[lead + 3000:lead + 3000 + 2 * SR].sum(axis=1)
        X = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), nf))
        fr = np.fft.rfftfreq(nf, 1 / SR)
        band = (fr > f * 0.975) & (fr < f * 1.03)
        got = 1200 * np.log2(fr[band][X[band].argmax()] / f)
        # an even keyboard: pull each recording most of the way to a smooth loudness curve
        nf = 1 << 16
        S = np.abs(np.fft.rfft(x[lead:lead + SR // 2], nf, axis=0)) ** 2
        fr = np.fft.rfftfreq(nf, 1 / SR)
        ear = fr**2 / (fr**2 + 200.0**2)
        loud = 10 * np.log10((S.sum(axis=1) * ear**2).sum())
        self._raw[k] = (x, lead, got, loud)
        return self._raw[k]

    def _pitch(self, m):
        """The recording nearest this key, moved to the right pitch."""
        if m in self._note:
            return self._note[m]
        k = int(self.keys[np.abs(self.keys - m).argmin()])
        x, lead, got, loud = self._load(k)
        cents = (m - k) * 100 + self.stretch(m) - got
        step = 2 ** (cents / 1200)
        n = len(x)
        up = 4
        size = 1 << int(np.ceil(np.log2(n + 64)))
        out = []
        for c in range(2):
            X = np.fft.rfft(x[:, c], size)
            Y = np.zeros(size * up // 2 + 1, complex)
            Y[:len(X)] = X
            fine = np.fft.irfft(Y, size * up) * up
            at = np.arange(int((n - 2) / step)) * step * up
            out.append(np.interp(at, np.arange(size * up), fine))
        y = np.stack(out, axis=1)
        curve = np.interp(m, [21, 36, 48, 60, 72, 84, 96, 108], [-2.0, -1.0, 0, 0, 0, -1.5, -5, -9])
        y *= 10 ** ((curve + self.level - loud) * 0.85 / 20)
        y *= self._ring(y, lead / step, m)[:, None]
        self._note[m] = (y, lead / step)
        return self._note[m]

    def _ring(self, y, lead, m):
        """Some of these recordings fall away very fast after the hammer. Lift the ring towards an even fall."""
        hop = 441
        p = np.concatenate([[0], np.cumsum((y**2).sum(axis=1))])
        at = np.arange(0, len(y), hop)
        w = 2205
        e = 10 * np.log10((p[np.minimum(at + w, len(y))] - p[np.maximum(at - w, 0)]) / (2 * w) + 1e-12)
        t = (at - lead) / SR
        start = int(np.argmin(np.abs(t - 0.06)))
        first = float(np.interp(m, [33, 45, 57, 69, 81, 93], [5, 6, 7.5, 10, 14, 20]))          # dB lost in the first second
        after = first * 0.5                                                                  # and in each second after
        want = e[start] - np.where(t < 1, first * t, first + after * (t - 1))
        lift = np.clip(want - e, 0, self.sing)
        lift[:start + 1] = 0
        k = np.hanning(33)
        lift = np.convolve(np.pad(lift, 16, mode="edge"), k / k.sum(), mode="valid")
        lift *= np.clip((t - 0.03) / 0.25, 0, 1)
        return 10 ** (np.interp(np.arange(len(y)), at, lift) / 20)

    def _still_strings(self):
        r = np.random.default_rng(3)
        n = int(5.0 * SR)
        amps, exps = [], []
        for m in range(26, 93):
            k = np.arange(1, 11)
            f = k * hz(m) * 2 ** (self.stretch(m) / 1200) * np.sqrt(1 + np.exp(0.0926 * m - 13.64) * k * k)
            f = f[(f < 3600) & (f > 70)]
            loss = 0.35 * 2 ** ((m - 60) / 18) + 0.9 * f / 1000
            amps.append(np.sqrt(1 / (1 + f / 700)) * r.uniform(0.6, 1.0, len(f)))
            exps.append(2j * np.pi * f * (1 + r.uniform(-3e-4, 3e-4, len(f))) - loss)
        a, e = np.concatenate(amps), np.concatenate(exps) / SR
        pair = []
        for _ in range(2):
            h = ring((a * r.uniform(0.5, 1.0, len(a))).astype(complex), e, n)
            h[:400] *= np.linspace(0, 1, 400) ** 2
            h[-SR // 2:] *= np.linspace(1, 0, SR // 2)
            pair.append(h / np.sqrt((h**2).sum()))
        self.rest_ir = np.stack(pair, axis=1)

    def _thuds(self):
        """A key going down with no note: soft wood and felt, nothing more."""
        r = np.random.default_rng(8)
        n = int(0.22 * SR)
        t = np.arange(n) / SR
        self.thud = []
        for _ in range(12):
            low = shape_noise(r, n, lambda f: bump(f, 130, 0.8))
            mid = shape_noise(r, n, lambda f: bump(f, 420, 0.7))
            x = low / np.abs(low).max() * np.exp(-t / 0.030) + 0.35 * mid / np.abs(mid).max() * np.exp(-t / 0.012)
            self.thud.append(x * (1 - np.exp(-t / 0.004)) * np.minimum(1, (t[-1] - t) / 0.05))

    def strike(self, m, vel, hold):
        """One key. There is one recorded loudness, so quiet notes are darkened as well as turned down."""
        x, lead = self._pitch(m)
        t60 = float(np.interp(m, [21, 40, 60, 80, 90], [0.95, 0.60, 0.38, 0.24, 0.20])) if m < 90 else 3.0
        n = min(len(x), int(lead + (hold + 1.7 * t60) * SR))
        x = x[:n]
        size = 1 << int(np.ceil(np.log2(n + 2048)))
        f = np.fft.rfftfreq(size, 1 / SR)
        corner = max(520.0, 1.35 * float(hz(m)))
        slope = 5.5 * (70 - vel) / 50 if vel < 70 else -3.0 * min(1.0, (vel - 70) / 45)
        slope += 1.6 * self.felt
        db = -slope * np.log2(1 + (f / corner) ** 2) / 2 * 1.15
        db = np.clip(db, -60, 6.0)
        G = 10 ** (db / 20) * (f**2 / (f**2 + 28.0**2))
        # give back what the darkening took from the loudness, so vel alone sets the level
        X = np.fft.rfft(x, size, axis=0)
        w = (f**2 / (f**2 + 200.0**2)) ** 2
        P = (np.abs(X) ** 2).sum(axis=1) * w
        G *= (P.sum() / (P * G**2).sum()) ** 0.40
        y = np.fft.irfft(X * G[:, None], size, axis=0)[:n]
        since = np.maximum(np.arange(n) - lead, 0) / SR
        late = np.maximum(since - hold, 0)
        soft = np.maximum(late - 0.02 * (1 - np.exp(-late / 0.02)), 0)
        y *= (np.exp(-6.9 / t60 * soft) * np.minimum(1, np.arange(n)[::-1] / (0.06 * SR)))[:, None]
        return y * (vel / 64) ** 1.75, lead / SR

    def play(self, notes, pedal, n):
        out = np.zeros((n, 2))
        for i, (nt, end) in enumerate(zip(notes, holds(notes, pedal))):
            if nt.get("ghost"):
                add(out, nt["t"], pan(self.thud[(i * 5) % 12] * 0.055 * nt["vel"] / 40, (nt["pitch"] - 62) / 90))
                continue
            x, lead = self.strike(nt["pitch"], nt["vel"], end - nt["t"])
            add(out, nt["t"] - lead, x)
        if self.sympathy and pedal:
            mono = out.mean(axis=1)
            wet = np.zeros((n, 2))
            for down, up in pedal:
                a, b = max(0, int(down * SR)), min(n, int(up * SR))
                if b - a < 2000:
                    continue
                seg = mono[a:b].copy()
                seg[:800] *= np.linspace(0, 1, 800)
                seg[-800:] *= np.linspace(1, 0, 800)
                late = np.maximum(np.arange(n - a) - (b - a), 0) / SR
                for ch in range(2):
                    y = convolve(seg, self.rest_ir[:, ch])[:n - a]
                    wet[a:a + len(y), ch] += y * np.exp(-6.9 / 0.4 * late[:len(y)])
            out += self.sympathy * wet
        return out


def holds(notes, pedal):
    """When the damper really falls: key up, or pedal up if that is later, or the same key struck again."""
    pedal = sorted(pedal)
    ends = []
    for nt in notes:
        end = nt["t"] + nt["dur"]
        for down, up in pedal:
            if down <= end < up:
                end = up
                break
        again = [o["t"] for o in notes if o["pitch"] == nt["pitch"] and o["t"] > nt["t"] + 0.02 and not o.get("ghost")]
        if again:
            end = min(end, min(again) - 0.003)
        ends.append(max(end, nt["t"] + 0.06))
    return ends


# ---------------------------------------------------------------- next door's voice

class Tine:
    """A plucked metal tongue on a small wooden box: nearly a pure note, a little wood, a slow shimmer."""
    box = [(176, 26), (262, 34), (395, 46), (590, 70), (905, 110)]

    def strike(self, m, vel, dur, seed, ghost=False):
        r = np.random.default_rng(seed)
        f = float(hz(m))
        ring_t = 3.3 * (220 / f) ** 0.45
        n = int(min(ring_t * 1.25, dur + 1.2) * SR)
        t = np.arange(n) / SR
        v = vel / 64
        out = np.zeros(n)
        if not ghost:
            bright = v ** 0.8
            parts = [(1.0, 1.00, ring_t), (1.0 + 0.55 / f, 0.42, ring_t * 1.15), (2.0, 0.17 * bright, ring_t * 0.42),
                     (3.01, 0.055 * bright, ring_t * 0.26), (5.42, 0.075 * bright, 0.30), (8.9, 0.020 * bright, 0.11)]
            for ratio, a, d in parts:
                if f * ratio < 9000:
                    out += a * np.sin(2 * np.pi * f * ratio * t) * np.exp(-6.9 * t / d)
            shimmer = 1 + 0.13 * np.minimum(1, t / 0.5) * np.sin(2 * np.pi * (4.1 + r.uniform(-0.2, 0.2)) * t + r.uniform(0, 6))
            out *= shimmer * (1 - np.exp(-t / 0.0022))
        k = min(n, int(0.12 * SR))
        tk = t[:k]
        thumb = shape_noise(r, k, lambda q: bump(q, 700, 0.9))
        out[:k] += 0.11 * thumb / np.abs(thumb).max() * np.exp(-tk / 0.007) * (1 - np.exp(-tk / 0.0012))
        for bf, loss in self.box:
            out[:k] += 0.035 * r.uniform(0.7, 1.2) * np.sin(2 * np.pi * bf * tk) * np.exp(-tk * loss) * np.minimum(1, (k - np.arange(k)) / 800)
        off = np.maximum(t - dur, 0)
        out *= np.exp(-6.9 / 0.9 * off) * np.minimum(1, np.arange(n)[::-1] / (0.05 * SR))
        return out * 0.105 * v ** 1.6

    def play(self, notes, pedal, n):
        out = np.zeros((n, 2))
        for i, nt in enumerate(notes):
            x = self.strike(nt["pitch"], nt["vel"], nt["dur"], 300 + i, nt.get("ghost", False))
            y = pan(x, -0.22 + (nt["pitch"] - 60) / 120)
            late = np.zeros((len(y) + 7, 2))        # reaches the right ear a moment later: it is to your left
            late[:len(y), 0] = y[:, 0]
            late[7:, 1] = y[:, 1]
            add(out, nt["t"], late)
        return out


# ---------------------------------------------------------------- muted strings

class Strings:
    players = 9

    def __init__(self):
        r = np.random.default_rng(31)
        n = int(0.35 * SR)
        fs, f = [], 95.0
        while f < 5200:
            fs.append(f)
            f *= 1 + r.uniform(0.045, 0.12)
        fs = np.array(fs)
        self.body = []
        for _ in range(2):
            a = r.standard_normal(len(fs)) * np.sqrt(fs)
            h = ring(a.astype(complex), (2j * np.pi * fs - np.pi * fs * 0.075 - 12) / SR, n)
            H = np.fft.rfft(h, 2 * n)
            g = np.fft.rfftfreq(2 * n, 1 / SR)
            band = (g > 150) & (g < 3000)
            H = 0.80 + 0.50 * H / np.sqrt((np.abs(H[band]) ** 2).mean())
            H = H * g**2 / (g**2 + 70.0**2) / np.sqrt(1 + (g / 4200) ** 4)
            y = np.fft.irfft(H, 2 * n)[:n]
            y[-2000:] *= np.linspace(1, 0, 2000)
            self.body.append(y)
        self.size = 1 << 16
        self.H = np.sqrt(np.mean([np.abs(np.fft.rfft(b, self.size)) ** 2 for b in self.body], axis=0))

    def _even(self, f, table):
        """How loud this pitch comes out of the box, so that every pitch can be made to match."""
        a = np.abs(np.fft.rfft(table[:-1])) / 2048 / np.sqrt(2)
        k = np.arange(1, min(len(a), int(12000 / f)))
        ear = (k * f) ** 2 / ((k * f) ** 2 + 180.0**2)
        return np.sqrt(((a[k] * ear * np.interp(k * f, np.fft.rfftfreq(self.size, 1 / SR), self.H)) ** 2).sum())

    @staticmethod
    def _table(f, corner, order):
        k = np.arange(1, max(2, int(9000 / f)) + 1)
        a = 1 / k / (1 + (k * f / corner) ** 2) ** (order / 2)
        ph = np.arange(4097) / 4096
        x = (a[:, None] * np.sin(2 * np.pi * k[:, None] * ph)).sum(axis=0)
        return x / np.sqrt((x**2).mean())

    def voice(self, nt, seed):
        r = np.random.default_rng(seed)
        m, vel, dur = nt["pitch"], nt["vel"], nt["dur"]
        at, rel = nt.get("attack", 0.9), nt.get("release", 1.1)
        n = int((dur + rel) * SR)
        t = np.arange(n) / SR
        f = float(hz(m))
        dark, bright = self._table(f, max(620, 1.7 * f), 1.7), self._table(f, max(1900, 3.6 * f), 1.5)
        env = np.ones(n)
        a = min(int(at * SR), n // 2)
        env[:a] = ramp(a)
        b = int(dur * SR)
        env[b:] *= ramp(n - b)[::-1]
        env *= 0.90 + 0.10 * np.sin(np.pi * np.minimum(1, t / max(dur, 0.1)))       # each bow swells a little
        if "swell" in nt:                                                            # or a lot: this many dB over its last two seconds
            env *= 10 ** (nt["swell"] / 20 * np.clip(1 - (dur - t) / 2.0, 0, 1))
        out = np.zeros((n, 2))
        count = self.players
        lean = np.clip((m - 60) / 30, -0.7, 0.7) * -0.6                              # high strings left, low right, as they sit
        for p in range(count):
            cents = r.normal(0, 3.6) + 2.2 * slow_noise(r, n, 0.7)
            rate, depth = r.uniform(4.9, 6.0), r.uniform(5, 11)
            onset = np.clip((t - r.uniform(0.2, 0.6)) / 0.9, 0, 1)
            cents = cents + depth * onset * np.sin(2 * np.pi * rate * t + r.uniform(0, 6.28) + 0.6 * slow_noise(r, n, 1.0))
            ph = np.cumsum(f * 2 ** (cents / 1200)) / SR + r.random()
            ph = (ph - np.floor(ph)) * 4096
            grid = np.arange(4097)
            late = int(r.uniform(0, 0.06) * SR)
            e = np.concatenate([np.zeros(late), env])[:n] * (1 + 0.10 * slow_noise(r, n, 1.6))
            mix = np.clip(vel / 127 * e, 0, 1)
            x = (np.interp(ph, grid, dark) * (1 - mix) + np.interp(ph, grid, bright) * mix) * e
            out += pan(x, lean + (p / (count - 1) - 0.5) * 0.9)
        bow = shape_noise(r, n, lambda q: bump(q, max(900, 2.5 * f), 1.0))
        out += pan(bow / bow.std() * 0.035 * env * np.sqrt(count), lean)
        even = min(2.2, 1 / self._even(f, (dark + bright) / 2))
        return out / count ** 0.5 * 0.030 * even * (vel / 64) ** 1.6 * (220 / max(f, 90)) ** 0.18

    def play(self, notes, pedal, n):
        out = np.zeros((n, 2))
        for i, nt in enumerate(notes):
            add(out, nt["t"], self.voice(nt, 700 + i))
        return np.stack([convolve(out[:, c], self.body[c])[:n] for c in range(2)], axis=1)


# ---------------------------------------------------------------- bowed glass

class Glass:
    def play(self, notes, pedal, n):
        out = np.zeros((n, 2))
        for i, nt in enumerate(notes):
            r = np.random.default_rng(900 + i)
            f = float(hz(nt["pitch"]))
            at, rel = nt.get("attack", 1.4), nt.get("release", 1.8)
            k = int((nt["dur"] + rel) * SR)
            t = np.arange(k) / SR
            env = np.ones(k)
            a = min(int(at * SR), k // 2)
            env[:a] = ramp(a)
            b = int(nt["dur"] * SR)
            env[b:] *= ramp(k - b)[::-1]
            x = np.zeros((k, 2))
            for c in range(3):
                ph = 2 * np.pi * np.cumsum(f * 2 ** ((r.normal(0, 1.6) + 1.2 * slow_noise(r, k, 0.6)) / 1200)) / SR + r.uniform(0, 6)
                wob = 1 + 0.16 * slow_noise(r, k, 2.2)
                tone = np.sin(ph) + 0.085 * np.sin(2 * ph + 1) + 0.022 * np.sin(3 * ph + 2) * (nt["vel"] / 64)
                x += pan(tone * wob, (c - 1) * 0.7) / 3
            air = shape_noise(r, k, lambda q: bump(q, f, 0.10) + 0.3 * bump(q, 2 * f, 0.10))
            x += pan(air / air.std() * 0.030, 0)
            add(out, nt["t"], x * env[:, None] ** 1.3 * 0.030 * (nt["vel"] / 64) ** 1.6 * (600 / max(f, 300)) ** 0.5)
        return out


# ---------------------------------------------------------------- a low note that breathes

class Drone:
    """One recorded piano note, held still: its spectrum is kept and its phases let go, so it never ends."""
    breath = 6.4          # seconds for one breath in and out

    def __init__(self, piano):
        self.piano = piano

    def _freeze(self, m, n, seed):
        r = np.random.default_rng(seed)
        x, lead = self.piano._pitch(m)
        size = 1 << 16
        a = int(lead + 0.5 * SR)
        seg = x[a:a + size * 3]
        win = np.hanning(size)
        mags = []
        for c in range(2):
            acc = 0
            for h in range(0, len(seg) - size + 1, size // 2):
                acc = acc + np.abs(np.fft.rfft(seg[h:h + size, c] * win)) ** 2
            mags.append(np.sqrt(acc))
        f = np.fft.rfftfreq(size, 1 / SR)
        tilt = 1 / (1 + (f / 420.0) ** 2) * f**2 / (f**2 + 45.0**2)
        hop = size // 4
        out = np.zeros((n + size * 2, 2))
        common = None
        for h in range(0, n + size, hop):
            common = r.uniform(0, 2 * np.pi, len(f))
            for c in range(2):
                ph = common + 1.1 * r.standard_normal(len(f))
                out[h:h + size, c] += np.fft.irfft(mags[c] * tilt * np.exp(1j * ph), size) * win
        out = out[size // 2:size // 2 + n]
        return out / np.sqrt((out**2).mean())

    def play(self, notes, pedal, n):
        out = np.zeros((n, 2))
        for i, nt in enumerate(notes):
            at, rel = nt.get("attack", 4.0), nt.get("release", 4.0)
            k = int((nt["dur"] + rel) * SR)
            t = np.arange(k) / SR
            x = self._freeze(nt["pitch"], k, 1200 + i)
            env = np.ones(k)
            a = min(int(at * SR), k // 2)
            env[:a] = ramp(a)
            b = int(nt["dur"] * SR)
            env[b:] *= ramp(k - b)[::-1]
            when = nt["t"] + t
            env *= 0.62 + 0.38 * np.sin(2 * np.pi * when / self.breath - 1.3)
            add(out, nt["t"], x * env[:, None] * 0.020 * (nt["vel"] / 64) ** 1.6)
        return out


# ---------------------------------------------------------------- the room

class Room:
    def __init__(self, seconds=2.9, seed=77):
        r = np.random.default_rng(seed)
        n = int((seconds + 1.2) * SR)
        t = np.arange(n) / SR
        centres = [125, 250, 500, 1000, 2000, 4000, 8000]
        t60 = seconds * np.array([0.72, 0.92, 1.0, 0.92, 0.70, 0.44, 0.25])
        level = [0.22, 0.65, 1.0, 0.95, 0.66, 0.32, 0.10]
        self.ir = np.zeros((n, 2, 2))
        self.seconds = n / SR
        for i in range(2):
            for o in range(2):
                h = np.zeros(n)
                for c, d, g in zip(centres, t60, level):
                    band = shape_noise(r, n, lambda f: bump(f, c, 0.62))
                    h += g * band / band.std() * np.exp(-6.9 * t / d) / np.sqrt(d)
                h *= (1 - np.exp(-t / 0.035)) * np.minimum(1, (t[-1] - t) / 0.6)
                h = np.concatenate([np.zeros(int(0.022 * SR)), h])[:n]
                h /= np.sqrt((h**2).sum())
                early = np.zeros(n)
                for d in r.uniform(0.009, 0.080, 10):
                    k = int(d * SR)
                    early[k:k + 44] += np.hanning(44) * r.choice([-1, 1]) * np.exp(-d / 0.05)
                early /= np.sqrt((early**2).sum())
                self.ir[:, i, o] = (0.94 * h + 0.30 * early) * (0.80 if i == o else 0.60)

    def __call__(self, x):
        out = np.zeros((len(x) + len(self.ir) - 1, 2))
        for i in range(2):
            for o in range(2):
                out[:, o] += convolve(x[:, i], self.ir[:, i, o])
        return out


# ---------------------------------------------------------------- files

def write_wav(path, x, seed=1):
    r = np.random.default_rng(seed)
    dither = (r.random(x.shape) - r.random(x.shape)) / 32768.0
    y = np.clip(np.round((x + dither) * 32767), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(y.tobytes())


def read_wav(path):
    with wave.open(path, "rb") as w:
        rate, n = w.getframerate(), w.getnframes()
        x = np.frombuffer(w.readframes(n), "<i2").reshape(-1, w.getnchannels()) / 32768.0
    return x, rate
