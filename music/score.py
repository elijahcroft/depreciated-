"""The music, as notes. Nothing here makes a sound; render.py hands this to the instruments.

THE THEME is two short phrases, one for each side of the wall.

    you          F#  E   A   | B  (D)  C#
    next door    A   B   F#  | E  (C#) D

Next door's phrase is yours seen in a mirror: every step you take down, it takes up. Each phrase has six
places, and through most of the game the fifth is left empty: one two three four, nothing, six.
The note missing from each is the note the other one ends on. Yours never gets home (it stops on C#, the note
just under home). Home is the last note of next door's. So the tune can only finish if both of you are there.

Everything is in 3/4 and around D, so any piece can follow any other.

HOW TO READ IT.  p.put(part, voice, bar, "beat notes length; beat notes length ...")
    beats count from 1; notes joined with + sound together; +8 or -8 after the length makes one note louder
    or softer; @40 makes it 40 thousandths of a second late.
Timing is not random. Each phrase leans forward and settles (p.phrase), some notes are deliberately placed late,
the melody speaks a hair before what is under it, and only then is there a very small slow drift.
"""
import re
import numpy as np

STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    m = re.fullmatch(r"([A-G])([#b]?)(\d)", name)
    return 12 * (int(m[3]) + 1) + STEP[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]


# how loud each voice is beside the tune, and how early or late it speaks (seconds)
VOICE = {"tune": (1.00, -0.012), "second": (0.74, 0.0), "inner": (0.56, 0.006), "bass": (0.74, -0.006),
         "light": (0.62, 0.0), "pad": (1.0, 0.0), "friend": (1.0, 0.0)}


LEAD = 0.05        # a breath of nothing before the first note, so that its attack is whole


class Piece:
    def __init__(self, name, bars, seed, beats=3):
        self.name, self.bars, self.beats = name, bars, beats
        self.notes, self.peds, self.arcs, self.stops, self.curves = [], [], [], {}, {}
        self.tempo_points = []
        self.rng = np.random.default_rng(seed)
        self.end = bars * beats

    def at(self, bar, beat=1.0):
        return (bar - 1) * self.beats + beat - 1

    # ---- time
    def tempo(self, *pts):
        """(bar, beats per minute), joined by straight lines."""
        self.tempo_points = [(self.at(b), v) for b, v in pts]

    def phrase(self, bar, bars=2, lean=0.05):
        """A phrase that starts a little under tempo, moves, and settles again."""
        self.arcs.append((self.at(bar), bars * self.beats, lean))

    def breath(self, bar, beat, seconds):
        self.stops[self.at(bar, beat)] = seconds

    def _clock(self):
        grid = np.arange(0, self.end + 60, 1 / 96)
        bpm = np.interp(grid, [p[0] for p in self.tempo_points], [p[1] for p in self.tempo_points])
        for a, n, lean in self.arcs:
            x = (grid - a) / n
            on = (x >= 0) & (x < 1)
            bpm[on] *= 1 - lean + 2.0 * lean * np.sin(np.pi * np.clip(x[on] * 1.08, 0, 1)) ** 0.8
        sec = np.concatenate([[0], np.cumsum(60 / bpm / 96)])[:-1]
        self._grid, self._sec = grid, sec

    def sec(self, beat):
        t = np.interp(beat, self._grid, self._sec)
        return float(LEAD + t + sum(s for b, s in self.stops.items() if beat >= b - 1e-9))

    # ---- loudness: one curve per part, (bar, level 1-127)
    def loud(self, part, *pts):
        self.curves[part] = ([self.at(b) for b, _ in pts], [v for _, v in pts])

    # ---- notes
    def put(self, part, voice, bar, text, **extra):
        for item in filter(None, (s.strip() for s in text.split(";"))):
            w = item.split()
            beat, names, length = float(w[0]), w[1].split("+"), float(w[2])
            push, late = 0.0, 0.0
            for o in w[3:]:
                if o[0] == "@":
                    late = float(o[1:]) / 1000
                else:
                    push = float(o)
            for nm in names:
                self.notes.append(dict(part=part, voice=voice, beat=self.at(bar, beat), pitch=midi(nm), len=length,
                                       push=push, late=late, **extra))

    def run(self, part, voice, bar, names, step, start=1.0, length=None, **extra):
        """Even notes, one after another. '-' is a rest."""
        beat = start
        for nm in names.split():
            if nm != "-":
                self.put(part, voice, bar, f"{beat} {nm} {length or step * 1.15}", **extra)
            beat += step

    def line(self, part, bar, names, voice="pad", each=None, over=0.10, **extra):
        """Long notes, one a bar. '=' holds the note before it; '-' is silence."""
        each = each or self.beats
        beat, got = self.at(bar), None
        out = []
        for nm in names.split():
            if nm == "=":
                out[-1][2] += each
            elif nm != "-":
                out.append([beat, nm, each])
            beat += each
        for b, nm, n in out:
            self.notes.append(dict(part=part, voice=voice, beat=b, pitch=midi(nm), len=n + over, push=0.0, late=0.0, **extra))

    def thud(self, part, bar, beat, name, push=0.0):
        self.notes.append(dict(part=part, voice="tune", beat=self.at(bar, beat), pitch=midi(name), len=0.3, push=push,
                               late=0.0, ghost=True))

    # ---- pedal: down at the first beat given, changed at each one after, up at the last
    def pedal(self, *beats):
        b = [self.at(*x) if isinstance(x, tuple) else self.at(x) for x in beats]
        self.peds.append(b)

    # ---- from the page to the hands
    def perform(self):
        self._clock()
        out, drift = [], {}
        for nt in sorted(self.notes, key=lambda q: (q["beat"], q["pitch"])):
            part, voice = nt["part"], nt["voice"]
            scale, lead = VOICE[voice]
            xs, ys = self.curves.get(part, ([0], [60]))
            level = float(np.interp(nt["beat"], xs, ys))
            vel = level * scale + nt["push"]
            if voice in ("tune", "friend"):
                vel += (nt["pitch"] - (69 if voice == "tune" else 62)) * 0.25
            t = self.sec(nt["beat"]) + nt["late"]
            off = self.sec(nt["beat"] + nt["len"])
            if part in ("piano", "tine", "light"):
                hand = (part, "low" if voice in ("bass", "inner") else "high")
                d = 0.86 * drift.get(hand, 0.0) + self.rng.normal(0, 0.0028)      # slow drift, about 5 ms wide
                drift[hand] = d
                t += lead + d
                vel += self.rng.normal(0, 1.1)
                same = [o for o in out if o["part"] == part and abs(o["score_beat"] - nt["beat"]) < 1e-6 and o["voice"] == voice]
                t += 0.007 * len(same)                                            # chords are laid down from the bottom
            q = dict(part=part, voice=voice, score_beat=nt["beat"], t=max(t, 0.0), dur=max(off - t, 0.08), pitch=nt["pitch"],
                     vel=float(np.clip(vel, 6, 124)))
            for k in ("attack", "release", "ghost", "swell"):
                if k in nt:
                    q[k] = nt[k]
            out.append(q)
        pedal = []
        for chain in self.peds:
            for a, b in zip(chain[:-1], chain[1:]):
                pedal.append((self.sec(a) + (0.12 if a != chain[0] else -0.02), self.sec(b) + 0.03))
        return dict(name=self.name, notes=out, pedal=pedal, length=self.sec(self.end) - LEAD)


def three(p, bar, names, step=0.25, low=None):
    """A bar of running notes for the left hand; the first is the bass and is held."""
    first, rest = names.split(None, 1)
    p.put("piano", "bass", bar, f"1 {first} 1.2")
    p.run("piano", "inner", bar, rest, step, start=1 + step)


def wide(p, bar, beats):
    """The right hand at its widest: the tune in octaves on the beat, two inner notes shimmering between."""
    for i, (top, a, b) in enumerate(beats):
        low = top[:-1] + str(int(top[-1]) - 1)
        p.put("piano", "tune", bar, f"{i + 1} {top} 0.95")
        p.put("piano", "second", bar, f"{i + 1} {low} 0.95")
        p.run("piano", "inner", bar, f"{a} {b} {a}", 0.25, start=i + 1.25)


def lights(p, text):
    """bar.beat note, scattered by hand."""
    for item in filter(None, (s.strip() for s in text.split(";"))):
        w = item.split()
        p.put("light", "light", int(w[0]), f"{w[1]} {w[2]} 2 {w[3] if len(w) > 3 else ''}")


# ====================================================================== us (the ending: STAY)

def us(ending=False):
    p = Piece("us", 38 if ending else 30, seed=4)
    p.tempo((1, 60), (5, 60), (6, 62), (10, 66), (14, 69), (18, 72), (21, 74), (21.9, 66), (22.01, 70), (26, 72), (28, 69),
            (29.5, 63), (30, 58), (30.6, 50), (31, 45), (31.05, 50), (36, 48), (38, 40))
    for b in (6, 8, 10, 12, 14, 16, 22, 24, 26):
        p.phrase(b)
    p.breath(2, 1, 0.9)
    p.breath(3, 1, 1.0)
    p.breath(6, 1, 0.5)
    p.breath(22, 1, 0.10)
    p.breath(30, 2, 0.12)
    p.loud("piano", (1, 45), (4, 45), (6, 45), (10, 49), (13, 52), (14, 56), (17, 57), (18, 62), (20, 72), (21.7, 88), (22, 95),
           (23.9, 92), (24, 84), (25.9, 86), (27.5, 95), (29, 106), (30, 118), (31, 120), (31.1, 40), (38, 26))
    p.loud("tine", (8, 50), (12, 56), (16, 62), (23, 108), (24, 104), (28, 114), (30, 122), (31, 122), (31.1, 46), (38, 36))
    p.loud("strings", (7, 30), (10, 36), (13, 42), (14, 46), (17, 48), (20, 60), (22, 72), (24, 64), (26, 70), (29, 86), (30, 98), (31, 108), (31.1, 34), (38, 26))
    p.loud("glass", (5, 40), (10, 44), (20, 52), (22, 62), (30, 72), (31, 72), (31.1, 40))
    p.loud("light", (1, 40), (12, 48), (20, 58), (22, 74), (30, 88), (31, 88), (31.1, 44))
    p.loud("drone", (1, 48))

    # one light, and one more, and one more. The opening of the game again, note for note.
    p.put("piano", "tune", 1, "1 F#5 2.9")
    p.put("piano", "tune", 2, "1 F#5 1; 2 E5 2 -3")
    p.put("piano", "tune", 3, "1 F#5 1; 2 E5 1 -2; 3 A4 1 -3")
    p.put("piano", "tune", 4, "1 B4 2; 3 C#5 4 -4 @60")
    p.pedal(1, 2, 3, 6)
    p.line("drone", 3, "D2 = =", attack=3.0, release=3.0)
    p.line("glass", 5, "A5 = B5 = =")
    lights(p, "5 1.5 E6; 7 3.5 A6; 9 2.5 F#6; 9 3.5 B6 -4")

    # you, and for the first time an answer
    p.put("piano", "tune", 6, "1 F#5 1; 2 E5 1 -2; 3 A4 1 -3")
    p.put("piano", "tune", 7, "1 B4 2 +2; 3 C#5 3 -3 @45")
    p.put("piano", "bass", 7, "1 G2+D3 2.8 -4")
    p.put("tine", "friend", 8, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put("tine", "friend", 9, "1 E4 2 -1; 3 D4 2 -4 @50")
    p.put("piano", "bass", 8, "1 B2 2.8 -4")
    p.put("piano", "inner", 8, "2 F#3 2; 3 D4 1 -2")
    p.put("piano", "bass", 9, "1 E2+B2 2.8 -4")

    p.put("piano", "tune", 10, "1 F#5 1 +2; 2 E5 1 -1; 3 A4 1 -2")
    p.put("piano", "second", 10, "1 C#5 0.95 -6")
    p.put("piano", "tune", 11, "1 B4 2 +2; 3 C#5 3 -2 @40")
    three(p, 10, "F#2 C#3 A3 E4 C#4 A3", 0.5)
    three(p, 11, "G2 D3 A3 B3 F#4 B3", 0.5)
    p.put("tine", "friend", 12, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put("tine", "friend", 13, "1 E4 2; 3 D4 3 -2 @40")
    three(p, 12, "E2 B2 D3 G3 D3 B2", 0.5)
    three(p, 13, "A1 E2 A2 D3 G3 D3", 0.5)
    lights(p, "11 3.5 F#7 -4; 12 2.5 B6; 13 1.5 E6; 13 2.5 B6; 13 3.5 D7")

    # somewhere warmer: the same words in another key
    p.put("piano", "tune", 14, "1 A5 1 +2; 2 G5 1; 3 C5 1")
    p.put("piano", "second", 14, "1 D5 0.95")
    p.put("piano", "tune", 15, "1 D5 2 +4; 3 E5 3 +2 @35")
    third = 1 / 3
    three(p, 14, "Bb2 F3 C4 D4 F4 D4 C4 A3 F3", third)
    three(p, 15, "A2 F3 A3 C4 F4 C4 A3 C4 F4", third)
    p.put("tine", "friend", 16, "1 C4 1; 2 D4 1; 3 A4 1 +2")
    p.put("tine", "friend", 17, "1 G4 2; 3 F4 1.2 -2 @35")
    three(p, 16, "G2 D3 F3 Bb3 F3 D3 F3 Bb3 D3", third)
    three(p, 17, "F2 D3 A3 C4 A3 D3 A3 C4 D4", third)
    lights(p, "15 3.5 C7; 16 1.67 D6; 16 2.67 G6; 16 3.33 A6; 17 1.67 C7; 17 2.67 A6; 17 3.33 F6")

    # it opens: your first three notes, each time one step higher
    p.put("piano", "tune", 18, "1 Bb5 1; 2 A5 1; 3 D5 1")
    p.put("piano", "second", 18, "1 D5 0.9")
    p.put("piano", "tune", 19, "1 C6 1; 2 Bb5 1; 3 E5 1")
    p.put("piano", "second", 19, "1 E5 0.9; 2 C5 0.9")
    p.put("piano", "tune", 20, "1 D6 1; 2 C6 1; 3 F5 1")
    p.put("piano", "second", 20, "1 D5+A5 0.9; 2 C5 0.9; 3 A4 0.9")
    p.put("piano", "tune", 21, "1 E6 1; 2 D6 1; 3 G5 0.5; 3.5 C#6 0.25; 3.75 E6 0.25")
    p.put("piano", "second", 21, "1 E5+B5 0.9; 2 D5 0.9; 3 B4 0.5")
    three(p, 18, "E2 Bb2 D3 G3 Bb3 G3 D3 G3 Bb3 D4 Bb3 G3")
    three(p, 19, "G2 C3 E3 Bb3 C4 Bb3 E3 Bb3 C4 E4 C4 Bb3")
    three(p, 20, "Bb1 F2 D3 F3 A3 F3 D3 F3 A3 C4 D4 C4")
    three(p, 21, "A1 E2 A2 D3 G3 D3 G3 B3 D4 B3 D4 E4")
    lights(p, "18 1.5 D7; 18 2.75 G6; 18 3.5 Bb6; 19 1.5 E7; 19 2.25 C7; 19 3.25 G6; 20 1.75 F7; 20 2.5 D7; 20 3.25 A6; "
              "21 1.5 B6; 21 2.25 E7; 21 2.75 B6; 21 3.25 A6")

    # home, and nothing missing. From bar 23 both of you are speaking at once.
    wide(p, 22, [("F#6", "A5", "D6"), ("E6", "A5", "B5"), ("A5", "D5", "F#5")])
    wide(p, 23, [("B5", "D5", "F#5"), ("D6", "F#5", "A5"), ("C#6", "F#5", "A5")])
    wide(p, 24, [("F#6", "A5", "C#6"), ("E6", "A5", "C#6"), ("A5", "E5", "F#5")])
    wide(p, 25, [("B5", "D5", "F#5"), ("D6", "F#5", "A5"), ("C#6", "F#5", "A5")])
    wide(p, 26, [("F#6", "B5", "D6"), ("E6", "A5", "C#6"), ("A5", "D5", "F#5")])
    wide(p, 27, [("B5", "D5", "G5"), ("D6", "G5", "B5"), ("C#6", "F#5", "B5")])
    wide(p, 28, [("F#6", "B5", "D6"), ("E6", "A5", "C#6"), ("A5", "D5", "G5")])
    wide(p, 29, [("B5", "E5", "G5"), ("D6", "G5", "B5"), ("C#6", "G5", "A5")])
    for bar, low, names in ((22, "D1", "D2 A2 D3 F#3 A3 D4 A3 F#3 D3 A2 D3 F#3"), (23, "G1", "G2 D3 G3 B3 D4 B3 G3 D3 G2 D3 B3 D4"),
                            (24, "F#1", "F#2 C#3 F#3 A3 C#4 A3 F#3 C#3 F#2 D3 A3 D4"), (25, None, "B1 F#2 B2 D3 F#3 A3 F#3 D3 B2 F#3 A3 D4"),
                            (26, "G1", "G2 D3 B3 D4 F#4 C#4 B3 D3 G2 D3 B3 D4"), (27, "E1", "E2 B2 G3 B3 D4 B3 G3 B2 E2 B2 G3 D4"),
                            (28, "A0", "A1 E2 A2 E3 G3 C#4 G3 E3 A2 G3 B3 D4"), (29, "A0", "A1 E2 A2 E3 G3 B3 G3 E3 A2 E3 G3 C#4")):
        three(p, bar, names)
        if low:
            p.put("piano", "bass", bar, f"1 {low} 1.2 -6")
    a, b = "1 A3 1; 2 B3 1; 3 F#4 1 +3", "1 E4 1; 2 C#4 1; 3 D4 1"
    for bar in range(23, 30):
        tx = a if bar % 2 else b
        p.put("tine", "friend", bar, tx)
        p.put("strings", "friend", bar, tx.replace(" 1;", " 1 +22;").replace("+3", "+26") + ("" if bar % 2 else " +22"), attack=0.10, release=0.45)
    lights(p, "22 1.5 D7; 22 2.25 F#7; 22 3.25 A6; 22 3.75 E7; 23 1.5 B6; 23 2.5 A6; 23 3.25 F#7; 23 3.5 E7; 24 1.75 C#7; 24 2.25 A6; "
              "24 2.75 E7; 24 3.5 F#7; 25 1.25 B6; 25 1.75 F#7; 25 2.5 E7; 25 3.25 A7; 25 3.75 C#7; 26 1.5 B6; 26 1.75 F#7; 26 2.5 E7; "
              "26 3.25 A7; 26 3.75 D7; 27 1.25 E7; 27 1.75 B6; 27 2.25 A7; 27 2.75 B6; 27 3.5 E7; 28 1.25 E7; 28 1.5 A7; 28 2.25 C#7; "
              "28 2.75 E7; 28 3.25 G7; 28 3.5 B7; 29 1.25 E7; 29 1.5 G7; 29 1.75 B7; 29 2.25 E7; 29 2.5 A7; 29 3 E7; 29 3.25 G7; "
              "29 3.5 C#8; 30 1.25 E7; 30 1.5 G7; 30 1.75 B7; 30 2.25 E7; 30 2.4 G7; 30 2.55 A7; 30 2.7 C#8; 30 2.85 B7")
    # next door's last bar: E, C#, and home would be next
    p.put("piano", "bass", 30, "1 A0+A1 1.98")
    p.put("piano", "tune", 30, "1 E5+E6 1; 2 C#5+C#6 0.98 +3")
    p.put("piano", "second", 30, "1 G5+B5 1; 2 E5+G5 0.98")
    p.put("piano", "second", 30, "1.25 E2 1; 1.5 A2 1; 1.75 E3 1; 2 A2+C#3+G3 0.98")
    # and on the C# everything opens at once: both hands climb the whole keyboard, louder the higher they get
    for i, (lo, hi) in enumerate(zip("A2 C#3 E3 G3 B3 C#4 E4 G4 B4 C#5 E5 G5".split(), "E4 G4 B4 C#5 E5 G5 B5 C#6 E6 G6 B6 C#7".split())):
        push = -36 + 5.4 * i
        p.put("piano", "second", 30, f"{2.16 + 0.069 * i:.3f} {lo} 0.06 {push:.1f}; {2.16 + 0.069 * i:.3f} {hi} 0.06 {push:.1f}")
    p.put("tine", "friend", 30, "1 E4+E5 1; 2 C#4+C#5 1.5 +4")
    p.put("strings", "friend", 30, "1 E4 1 +16; 2 C#4 1.2 +16", attack=0.10, release=0.4)

    p.line("strings", 7, "G2 B2 E3 F#3 G3 E3 A2 Bb2 A2 G2 F2 E2 G2 Bb2 A2 D2 G2 F#2 B2 G2 E2 A2 = =", attack=0.7, release=0.9)
    p.line("strings", 7, "B3 = = A3 B3 = = A3 = Bb3 A3 G3 Bb3 A3 D4 = = A3 D4 B3 E4 = = =", attack=0.8, release=0.9)
    p.line("strings", 7, "D4 = = E4 D4 = E4 D4 C4 D4 = = E4 F4 G4 A4 = = = B4 = G4 A4 =", attack=0.8, release=0.9)
    p.line("strings", 13, "G4 F4 = = = G4 = A4 B4", attack=0.8, release=0.8)
    p.line("strings", 22, "D5 B4 C#5 F#5 = E5 = = G5", attack=0.5, release=0.8)
    p.line("glass", 10, "C#6 B5 = = A5 = = = G5 = A5 B5 D6 B5 A5 F#6 = = E6 = =", attack=1.0, release=1.4)
    p.pedal(6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, (24, 1), (24, 3), 25, (26, 1), 27, 28, 29, 30, 31.0)

    p.cut = p.at(30, 3)
    for q in p.notes:                                       # everything lets go together, on the beat where home should be
        if q["part"] in ("strings", "glass") and q["beat"] < p.cut < q["beat"] + q["len"]:
            q["len"] = p.cut - q["beat"]
            q["swell"] = 9.0
        if q["part"] == "strings" and q["voice"] == "friend" and q["beat"] == p.at(30, 2):
            q["swell"] = 8.0
    if ending:
        # after the size of it, nothing, and then one small note, late, and it is next door's
        p.peds[-1][-1] = p.at(30, 3)
        p.breath(30, 3, 0.15)
        p.put("tine", "friend", 31, "2 D4 4 +4")
        p.put("piano", "tune", 31, "2 D4 4 -2")
        p.put("piano", "tune", 33, "1 F#5 1; 2 E5 1 -2; 3 A4 1 -2")
        p.put("piano", "tune", 34, "1 B4 1 +2; 2 D5 1; 3 C#5 1.5 -2 @50")
        p.put("piano", "bass", 33, "1 D3+A3 2.8")
        p.put("piano", "bass", 34, "1 G2+D3 2.8")
        p.put("tine", "friend", 35, "1 E4 1; 2 C#4 1 -2; 3 D4 6 -4 @120")
        p.put("piano", "bass", 35, "1 A2+G3 1.9; 3 D2+A2 6 -2 @130")
        p.put("light", "light", 36, "2 A5 4; 3 F#6 4 -3")
        p.line("strings", 32, "D3 = G2 A2 D3 = =", attack=1.2, release=2.0)
        p.line("strings", 32, "F#3 = B3 G3 F#3 = =", attack=1.2, release=2.0)
        p.line("glass", 34, "B5 A5 = = =", attack=1.6, release=2.5)
        p.pedal((30, 3.1), 33, 34, 35, (35, 3), 39)
    return p


# ====================================================================== outside (the ending: LEAVE)

def outside():
    """The same harmony, the same tune. Where next door would answer there is a place kept for it, and nobody in it."""
    p = Piece("outside", 24, seed=9)
    p.tempo((1, 64), (3, 66), (9, 69), (13, 71), (16, 73), (16.9, 67), (17.01, 69), (19, 68), (21, 62), (23, 56), (24, 52), (25, 50))
    for b in (1, 3, 5, 7, 9, 11, 17, 19, 21):
        p.phrase(b)
    p.breath(17, 1, 0.08)
    p.breath(21, 1, 0.12)
    p.loud("piano", (1, 42), (5, 47), (8, 50), (9, 55), (12, 56), (13, 60), (16.7, 84), (17, 88), (18.9, 84), (19, 74), (20.9, 60), (21, 52),
           (22.9, 42), (25, 34))
    p.loud("strings", (1, 30), (5, 36), (8, 44), (9, 46), (12, 48), (15, 60), (17, 72), (19, 66), (21, 50), (23, 40), (25, 34))
    p.loud("glass", (1, 44), (12, 48), (17, 60), (21, 54), (23, 52), (25, 46))
    p.loud("light", (1, 48), (9, 54), (17, 70), (20, 64), (22, 48), (25, 40))

    p.put("piano", "tune", 1, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -2")
    p.put("piano", "tune", 2, "1 B4 2 +2; 3 C#5 4 -2 @45")
    three(p, 1, "D3 A3 E4 D4 A3 D4", 0.5)
    three(p, 2, "G2 D3 B3 A3 D3 B3", 0.5)
    # its place: the hands keep time and leave the middle of the keyboard empty
    p.put("piano", "bass", 3, "1 B2 2.8 -3; 2 F#3 1.9 -10")
    p.put("piano", "bass", 4, "1 E2+B2 2.8 -4")
    lights(p, "2 2.5 A6 -4; 3 2.5 F#6; 3 3.5 C#7; 4 1.5 B6; 4 3.5 E7")

    p.put("piano", "tune", 5, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -2")
    p.put("piano", "second", 5, "1 C#5 0.95 -6")
    p.put("piano", "tune", 6, "1 B4 2 +2; 3 C#5 4 -2 @45")
    three(p, 5, "F#2 C#3 A3 E4 C#4 A3", 0.5)
    three(p, 6, "G2 D3 A3 B3 F#4 B3", 0.5)
    three(p, 7, "E2 B2 D3 G3 D3 B2", 0.5)
    three(p, 8, "A1 E2 A2 D3 G3 D3", 0.5)
    lights(p, "6 2.5 A6; 7 1.5 F#6; 7 2.5 B6; 7 3.5 F#7; 8 1.5 E7; 8 2.5 B6; 8 3 G6")

    p.put("piano", "tune", 9, "1 A5 1 +2; 2 G5 1; 3 C5 1")
    p.put("piano", "second", 9, "1 D5 0.95")
    p.put("piano", "tune", 10, "1 D5 2 +4; 3 E5 4 +2 @35")
    third = 1 / 3
    three(p, 9, "Bb2 F3 C4 D4 F4 D4 C4 A3 F3", third)
    three(p, 10, "A2 F3 A3 C4 F4 C4 A3 C4 F4", third)
    three(p, 11, "G2 D3 F3 Bb3 F3 D3 F3 Bb3 D3", third)
    three(p, 12, "F2 D3 A3 C4 A3 D3 A3 C4 D4", third)
    lights(p, "10 1.67 A6; 10 3.67 C7; 11 1.67 D6; 11 2.67 G6; 11 3.33 A6; 12 1.67 C7; 12 2.67 A6; 12 3.33 F7")

    p.put("piano", "tune", 13, "1 Bb5 1; 2 A5 1; 3 D5 1")
    p.put("piano", "second", 13, "1 D5 0.9")
    p.put("piano", "tune", 14, "1 C6 1; 2 Bb5 1; 3 E5 1")
    p.put("piano", "second", 14, "1 E5 0.9; 2 C5 0.9")
    p.put("piano", "tune", 15, "1 D6 1; 2 C6 1; 3 F5 1")
    p.put("piano", "second", 15, "1 D5+A5 0.9; 2 C5 0.9; 3 A4 0.9")
    p.put("piano", "tune", 16, "1 E6 1; 2 D6 1; 3 G5 0.5; 3.5 C#6 0.25; 3.75 E6 0.25")
    p.put("piano", "second", 16, "1 E5+B5 0.9; 2 D5 0.9; 3 B4 0.5")
    three(p, 13, "E2 Bb2 D3 G3 Bb3 G3 D3 G3 Bb3 D4 Bb3 G3")
    three(p, 14, "G2 C3 E3 Bb3 C4 Bb3 E3 Bb3 C4 E4 C4 Bb3")
    three(p, 15, "Bb1 F2 D3 F3 A3 F3 D3 F3 A3 C4 D4 C4")
    three(p, 16, "A1 E2 A2 D3 G3 D3 G3 B3 D4 B3 D4 E4")
    lights(p, "13 1.5 D7; 13 2.75 G6; 13 3.5 Bb6; 14 1.5 E7; 14 2.25 C7; 14 3.25 G6; 15 1.75 F7; 15 2.5 D7; 15 3.25 A6; "
              "16 1.5 B6; 16 2.25 E7; 16 2.75 B6; 16 3.25 A6")

    # as wide as it gets, and still the fifth note is missing
    wide(p, 17, [("F#6", "A5", "D6"), ("E6", "A5", "B5"), ("A5", "D5", "F#5")])
    p.put("piano", "tune", 18, "1 B5 2; 3 C#6 5 @40")
    p.put("piano", "second", 18, "1 B4 1.9; 3 C#5 3")
    p.run("piano", "inner", 18, "D5 F#5 D5 - F#5 D5 F#5 - F#5 A5 F#5", 0.25, start=1.25)
    three(p, 17, "D2 A2 D3 F#3 A3 D4 A3 F#3 D3 A2 D3 F#3")
    p.put("piano", "bass", 17, "1 D1 1.2 -6")
    three(p, 18, "G2 D3 G3 B3 D4 B3 G3 D3 G2 D3 G3 B3")
    p.put("piano", "bass", 18, "1 G1 1.2 -6")
    # everything is lit and waiting. Nobody.
    three(p, 19, "F#2 C#3 E3 A3 E3 C#3 E3 A3 E3 C#3 E3 A3")
    three(p, 20, "B1 F#2 D3 F#3 D3 F#2", 0.5)
    lights(p, "17 1.5 D7; 17 2.25 F#7; 17 3.25 A6; 17 3.75 E7; 18 1.5 B6; 18 2.5 A6; 18 3.25 F#7; 18 3.5 E7; 19 1.5 C#7; 19 2 E7; "
              "19 2.75 A6; 19 3.25 C#7; 20 1.5 F#7; 20 2.25 E7; 20 3 A6; 20 3.5 B6")

    p.put("piano", "tune", 21, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -2")
    p.put("piano", "tune", 22, "1 B4 2 +2; 3 C#5 7 -1 @70")
    p.put("piano", "bass", 21, "1 G2 2.8 -4; 2 D3 1.9 -8; 3 B3 1 -12")
    p.put("piano", "bass", 22, "1 E2+B2 2.8 -5")
    p.put("piano", "bass", 23, "1 A1+E2 6 -6")
    lights(p, "21 2.5 B6; 22 2 F#6 -4; 23 2.5 E6 -3")

    p.line("strings", 1, "D3 G2 B2 E3 F#3 G3 E3 A2 Bb2 A2 G2 F2 E2 G2 Bb2 A2 D2 G2 F#2 B2 G2 E2 A2 =", attack=0.7, release=0.9)
    p.line("strings", 1, "A3 B3 = = A3 B3 = = A3 = Bb3 A3 G3 Bb3 A3 D4 = = E4 D4 = E4 = =", attack=0.8, release=0.9)
    p.line("strings", 2, "D4 = = E4 D4 = E4 D4 C4 D4 = = E4 F4 G4 A4 G4 A4 = B4 G4 = =", attack=0.8, release=0.9)
    p.line("strings", 8, "G4 F4 = = = G4 = A4 B4 D5 B4 C#5 F#5 - - - -", attack=0.7, release=1.0)
    p.line("glass", 1, "A5 B5 = = C#6 B5 = = A5 = = = G5 = A5 B5 D6 F#6 E6 F#6 = E6 = =", attack=1.0, release=1.4)
    p.pedal(*range(1, 23), 23, 26)
    p.cut = p.at(24, 3)
    return p


# ====================================================================== next door (the night, catch)

def next_door():
    """Two voices and a ball. You are the piano, next door is the small warm one. Bar 9 is the throw that goes too far."""
    p = Piece("next door", 37, seed=17)
    p.tempo((1, 92), (8, 94), (9.5, 98), (10, 86), (12, 90), (13, 93), (20, 91), (21, 84), (26, 80), (28, 84), (29, 91), (34, 90), (36, 84), (37, 82), (38, 86))
    for b in (1, 3, 5, 7, 13, 15, 17, 19, 21, 23, 25, 29, 31, 33):
        p.phrase(b, 2, 0.035)
    p.breath(10, 3, 0.15)
    p.breath(21, 1, 0.20)
    p.breath(27, 2, 0.15)
    p.loud("piano", (1, 48), (9, 50), (13, 52), (17, 56), (20, 52), (21, 42), (24, 45), (28, 44), (29, 50), (33, 47), (36, 42), (37, 42))
    p.loud("tine", (1, 60), (8, 60), (9.6, 57), (10, 48), (13, 62), (18, 68), (21, 52), (26, 48), (29, 60), (35, 52), (37, 46))
    P, F = "piano", "tine"

    # a throw, and it comes back
    p.put(P, "tune", 1, "1 F#5 0.95 +2; 2 E5 0.95; 3 A4 0.9 -2")
    p.put(P, "tune", 2, "1 B4 0.9 +1; 3 C#5 2.6 -2 @25")
    p.put(F, "friend", 1, "1 D4 2 -24")
    p.put(F, "friend", 2, "1 G3 0.8 -22; 3 A3 1 -22")
    p.put(F, "friend", 3, "1 A3 1; 2 B3 1; 3 F#4 1 +4")
    p.put(F, "friend", 4, "1 E4 0.9; 3 D4 1.8 -4 @25")
    p.put(P, "second", 4, "1 G4 0.8 -6; 3 F#4 1.5 -8")
    # again, a little further
    p.put(P, "tune", 5, "1 F#5 0.95 +3; 2 E5 0.95; 3 A4 0.9 -1")
    p.put(P, "tune", 6, "1 B4 0.9 +2; 3 C#5 1.7 @20")
    p.put(F, "friend", 5, "1 B3 2 -22")
    p.put(F, "friend", 6, "1 E3 0.8 -18; 3 A3 1 -22")
    p.put(F, "friend", 7, "1 A3 1; 2 B3 1; 3 F#4 1 +5")
    # much too far
    p.put(F, "friend", 8, "1 E4 0.9; 3 A4 0.5; 3.5 B4 0.5")
    p.put(F, "friend", 9, "1 E5 0.5; 1.5 F#5 0.5; 2 A5 0.5 +2; 2.5 B5 2.4 +5")
    p.put(F, "friend", 10, "3 A3 0.8")
    p.put(F, "friend", 11, "1 G3 0.9 -3; 2 F#3 1.6 -8 @30")
    # you go and get it
    p.put(P, "tune", 11, "3 B5 0.35 -8; 3.5 A5 0.35 -8")
    p.put(P, "tune", 12, "1 F#5 0.4 -5; 1.5 E5 0.4 -5; 3 B4 0.45 -4; 3.5 C#5 0.45 -2")

    # quicker now, half a throw each
    p.put(P, "tune", 13, "1 F#5 0.95 +2; 2 E5 0.95; 3 A4 0.9 -2")
    p.put(F, "friend", 14, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(P, "tune", 15, "1 B4 0.9 +2; 3 C#5 2 @20")
    p.put(F, "friend", 16, "1 E4 0.9; 3 D4 1.8 -2 @20")
    p.put(P, "bass", 13, "1 D3 0.9; 2 A3 0.8 -12; 3 F#3 0.8 -12")
    p.put(P, "bass", 14, "1 B2 0.9; 3 F#3 0.8 -10")
    p.put(P, "bass", 15, "1 G2 0.8; 3 E3 0.9 -6")
    p.put(P, "bass", 16, "1 A2 0.8; 3 D3 1.5 -3")
    p.put(P, "tune", 17, "1 B5 0.95 +2; 2 A5 0.95; 3 D5 0.9 -2")
    p.put(F, "friend", 18, "1 D4 1; 2 E4 1; 3 B4 1 +3")
    p.put(P, "tune", 19, "1 E5 0.9 +2; 3 F#5 2 @20")
    p.put(F, "friend", 20, "1 A4 0.9; 3 G4 0.9 -4 @30")
    p.put(P, "bass", 17, "1 G3 0.9; 2 D4 0.8 -12; 3 B3 0.8 -12")
    p.put(P, "bass", 18, "1 E3 0.9; 3 B3 0.8 -10")
    p.put(P, "bass", 19, "1 C3 0.8; 3 A3 0.9 -6")
    p.put(P, "bass", 20, "1 D3 0.8; 3 G2 0.9 -3")

    # it goes quiet. Somebody was here before.
    p.put(F, "friend", 21, "1 A3 1; 2 B3 1; 3 F#4 1 +2")
    p.put(F, "friend", 22, "1 E4 1.9; 3 D4 2 -4 @50")
    p.put(P, "bass", 21, "1 B2+F#3 2.8 -4")
    p.put(P, "second", 21, "1 A4 2.9 -4")
    p.put(P, "bass", 22, "1 Bb2+G3 2.8 -4")
    p.put(P, "second", 22, "1 Bb4 2.9 -2")
    p.put(P, "tune", 23, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -3")
    p.put(P, "tune", 24, "1 B4 1.9 +2; 3 C#5 2 -2 @40")
    p.put(P, "bass", 23, "1 A2 2.8 -2; 2 F#3 1.9 -12")
    p.put(P, "bass", 24, "1 G#2 1.9 -2; 3 D3 1 -8")
    p.put(F, "friend", 25, "1 A3 1; 2 B3 1; 3 F#4 1 +2")
    p.put(F, "friend", 26, "1 E4 1.9; 3 D4 2 -5 @60")
    p.put(P, "bass", 25, "1 G2+D3 2.8 -4")
    p.put(P, "second", 25, "1 B4 2.9 -5")
    p.put(P, "bass", 26, "1 A2 2.8 -4")
    p.put(P, "second", 26, "1 G4 2.9 -6")
    # a knock: are you there
    p.put(F, "friend", 27, "2 A3 1 -6")
    p.put(F, "friend", 28, "1 A3 1 -3")
    p.put(P, "tune", 28, "3 B4 0.45 -4; 3.5 C#5 0.45 -2")

    # yes
    p.put(P, "tune", 29, "1 F#5 0.95 +3; 2 E5 0.95; 3 A4 0.9 -2")
    p.put(P, "tune", 30, "1 B4 0.9 +2; 3 C#5 2.6 -1 @25")
    p.put(F, "friend", 29, "1 A3 1.6 -18; 3 F#4 1 -22")
    p.put(F, "friend", 30, "1 G3 0.8 -20; 3 E4 1 -22")
    p.put(P, "bass", 29, "1 D3 1.6 -4")
    p.put(P, "bass", 30, "1 G2 0.9 -4")
    p.put(F, "friend", 31, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(F, "friend", 32, "1 E4 0.9; 3 D4 1.8 -3 @25")
    p.put(P, "bass", 31, "1 B2 1.6 -4")
    p.put(P, "bass", 32, "1 E3 0.8 -6; 3 B2 1.5 -8")
    p.put(P, "second", 32, "1 G4 0.8 -6; 3 F#4 1.5 -8")
    p.put(P, "tune", 33, "1 F#5 0.95 +1; 2 E5 0.95; 3 A4 0.9 -2")
    p.put(P, "tune", 34, "1 B4 0.9; 3 C#5 2.4 -3 @30")
    p.put(P, "bass", 33, "1 F#3 1.6 -8")
    p.put(P, "bass", 34, "1 G3 0.8 -10; 3 A3 0.9 -12")
    p.put(F, "friend", 35, "1 A3 1; 2 B3 1; 3 F#4 1 +1")
    p.put(F, "friend", 36, "1 E4 0.9; 3 D4 1.5 -5 @40")
    p.put(P, "bass", 35, "1 G2+D3 2 -8")
    p.put(P, "bass", 36, "1 A2 0.9 -8")
    for b in (13, 14, 17, 18, 29, 31, 35):
        p.pedal((b, 1), (b, 3.6))
    p.pedal(21, 22, 23, 24, (24, 3), 25, 26, (27, 1.5))
    return p


# ====================================================================== telling them (five layers)

LAYERS = ("1_floor", "2_your_voice", "3_strings", "4_running", "5_sky")


def telling():
    """Eight bars, five times round. All five layers play the whole way; the game lets them in one at a time."""
    p = Piece("telling them", 40, seed=23)
    p.tempo((1, 80), (41, 80))
    for c in range(5):
        for b in (1, 3, 5, 7):
            p.phrase(c * 8 + b, 2, 0.022)
    p.loud("piano1", (1, 44), (41, 44))
    p.loud("piano2", (1, 50), (17, 54), (33, 62), (41, 60))
    p.loud("piano4", (1, 60), (25, 62), (33, 74), (41, 74))
    p.loud("piano5", (1, 72), (41, 72))
    p.loud("strings3", (1, 45), (17, 47), (33, 56), (41, 54))
    p.loud("strings5", (1, 66), (41, 66))
    p.loud("glass5", (1, 58), (41, 58))
    p.loud("light5", (1, 60), (41, 60))
    p.loud("drone1", (1, 62), (41, 62))
    bass = "B1 A1 G1 G1 E2 F#2 G2 A2".split()
    fifth = "F#2 F#2 D2 D2 B2 A2 D3 E3".split()
    for c in range(5):
        o = c * 8
        # 1: the floor. A slow double knock, like something with a pulse.
        for i in range(8):
            p.put("piano1", "bass", o + i + 1, f"1 {bass[i]} 2.6 +8; 2.5 {fifth[i]} 1.4 -8")
        # 2: you, saying it out loud. Your half, then a line that climbs back up to where it starts.
        p.put("piano2", "tune", o + 1, "1 F#5 1 +3; 2 E5 1; 3 A4 1 -2")
        p.put("piano2", "tune", o + 2, "1 B4 2 +2; 3 C#5 4 -2 @35")
        p.put("piano2", "second", o + 1, "1 D5 1 -4")
        p.put("piano2", "second", o + 2, "1 D4 2; 3 F#4 3")
        p.put("piano2", "tune", o + 5, "1 B4 2.9 -4")
        p.put("piano2", "tune", o + 6, "1 A4 2.9 -3")
        p.put("piano2", "tune", o + 7, "1 B4 2.9 -1")
        p.put("piano2", "tune", o + 8, "1 D5 2 +2; 3 C#5 1 -1 @25")
        p.put("piano2", "second", o + 7, "2 F#4 1.9 -4")
        # 3: the strings, and in bars 5 and 6 they say next door's half for it
        p.put("strings3", "friend", o + 5, "1 A3 1 +4; 2 B3 1 +5; 3 F#4 1 +8", attack=0.15, release=0.5)
        p.put("strings3", "friend", o + 6, "1 E4 2 +5; 3 D4 1.1 +3", attack=0.15, release=0.7)
        # 4: running underneath
        third = 1 / 3
        runs = ("B2 F#3 B3 D4 F#4 D4 B3 D4 F#3", "A2 F#3 B3 D4 F#4 D4 B3 D4 F#3", "G2 D3 B3 D4 F#4 D4 B3 D4 D3", "G2 D3 A3 B3 F#4 B3 A3 B3 D3",
                "E3 B3 D4 G4 B4 G4 D4 B3 D4", "F#3 A3 D4 F#4 A4 F#4 D4 F#4 A3", "G3 B3 D4 F#4 B4 F#4 D4 F#4 B3", "A3 D4 E4 G4 B4 G4 E4 G4 D4")
        for i, r in enumerate(runs):
            p.run("piano4", "inner", o + i + 1, r, third)
        # 5: the sky. Your half an octave up with the missing note put back.
        p.put("piano5", "tune", o + 1, "1 F#6 1; 2 E6 1; 3 A5 1")
        p.put("piano5", "tune", o + 2, "1 B5 1; 2 D6 1 +2; 3 C#6 4")
        p.put("piano5", "second", o + 1, "1 F#5 1; 2 E5 1; 3 A4 1")
        p.put("piano5", "second", o + 2, "1 B4 1; 2 D5 1; 3 C#5 4")
        lights_in = ("3 1.67 B6", "3 2.67 F#7", "4 1.33 A6", "4 2.33 D7", "4 3.33 B6", "5 1.67 E7", "5 2.67 B6", "5 3.33 E7", "6 1.67 F#7", "6 2.33 A6",
                     "6 3.33 D7", "7 1.67 B6", "7 2.33 F#7", "7 3 D7", "8 1.33 E7", "8 2 G7", "8 2.67 B6", "8 3.33 E7")
        for it in lights_in:
            b, beat, nm = it.split()
            p.put("light5", "light", o + int(b), f"{beat} {nm} 1.5")
    five = lambda s: " ".join([s] * 5)
    p.line("drone1", 1, five("B1 A1 G1 = E2 F#2 G1 A1"), attack=0.9, release=1.0)
    p.line("strings3", 1, five("F#3 = G3 = = A3 B3 ="), attack=0.7, release=0.8)
    p.line("strings3", 1, five("D4 = = F#4 - - D4 E4"), attack=0.7, release=0.8)
    p.line("strings3", 1, five("B2 A2 G2 = E3 F#3 G3 A3"), attack=0.7, release=0.8)
    p.line("strings3", 1, five("A4 = B4 = = A4 F#4 G4"), attack=0.9, release=0.9)
    p.line("strings5", 1, five("F#5 = B5 = = A5 B5 ="), attack=0.7, release=0.9)
    p.line("strings5", 1, five("B4 = = D5 = = D5 E5"), attack=0.7, release=0.9)
    p.line("glass5", 1, five("F#6 = B5 = E6 F#6 = E6"), attack=0.9, release=1.2)
    p.pedal(*range(1, 42))
    return p


# ====================================================================== forgetting

def forgetting():
    """The same four bars, five times. Each time some of the notes are gone. The hands still go to where they were."""
    p = Piece("forgetting", 19, seed=29)
    p.tempo((1, 74), (12, 73), (16, 70), (20, 66))
    for b in range(1, 17, 2):
        p.phrase(b, 2, 0.04)
    p.loud("piano", (1, 52), (8, 49), (13, 45), (20, 40))
    p.loud("tine", (1, 58), (8, 54), (13, 48), (20, 44))
    p.loud("strings", (1, 38), (9, 34), (13, 28), (20, 22))
    p.loud("drone", (1, 40))
    you = [(1, 1, "F#5", 1), (1, 2, "E5", 1), (1, 3, "A4", 1), (2, 1, "B4", 2), (2, 3, "C#5", 1.6)]
    door = [(3, 1, "A3", 1), (3, 2, "B3", 1), (3, 3, "F#4", 1), (4, 1, "E4", 2), (4, 3, "D4", 1.6)]
    # which notes are left each time round; what is missing is a key going down and no sound
    left = [("F#5 E5 A4 B4 C#5", "A3 B3 F#4 E4 D4"),
            ("F#5 E5 - B4 C#5", "A3 - F#4 E4 D4"),
            ("F#5 - - B4 -", "A3 - F#4 - D4"),
            ("F#5 - - - -", "- - F#4 - -")]
    for k, (a, b) in enumerate(left):
        for part, row, keep in (("piano", you, a.split()), ("tine", door, b.split())):
            for (bar, beat, nm, n), has in zip(row, keep):
                late = " @30" if beat == 3 and bar % 2 == 0 else ""
                if has != "-":
                    p.put(part, "tune" if part == "piano" else "friend", k * 4 + bar, f"{beat} {nm} {n}{late}")
                else:
                    p.thud("piano", k * 4 + bar, beat, nm)
    p.put("piano", "tune", 17, "1 F#5 3 -6 @90")
    p.thud("piano", 17, 2, "E5", -4)
    p.thud("piano", 17, 3, "A4", -8)
    p.thud("piano", 18, 1, "B4", -14)
    low = [("G2", "D3", "B3"), ("G2", "E3", "B3"), ("F#2", "C#3", "A3"), ("B2", "D3", "F#3")]
    keep = [3, 2, 1, 1]
    for k in range(4):
        for i in range(4):
            if k == 3 and i > 1:
                continue
            for j in range(keep[k]):
                p.put("piano", "bass", k * 4 + i + 1, f"{1 + j} {low[i][j]} {2.8 - j} {-4 - 6 * j}")
    p.line("strings", 1, "G2 = F#2 B2 G2 = F#2 B2 G2 = F#2 B2 G2 = = =", attack=0.8, release=1.6)
    p.line("strings", 1, "D4 E4 C#4 B3 D4 E4 C#4 B3 D4 = - -", attack=0.8, release=1.6)
    p.line("strings", 1, "B3 = A3 F#3 B3 = - -", attack=0.8, release=1.6)
    p.pedal(*range(1, 18), 20)
    return p


# ====================================================================== waking

def waking():
    """Written in seconds: one bar of 60 is a minute. The tune is not there yet, only the start of it, tried again."""
    p = Piece("waking", 1, seed=37, beats=60)
    p.tempo((1, 60), (2, 60))
    p.loud("piano", (1, 34), (1.5, 36), (1.8, 42), (2, 36))
    p.loud("tine", (1, 34))
    p.loud("glass", (1, 38), (2, 44))
    p.loud("light", (1, 44), (2, 48))
    p.loud("drone", (1, 56), (2, 56))
    t = "tune"
    p.put("piano", t, 1, "2.5 F#5 4")                                              # one light
    p.put("piano", t, 1, "6.9 F#5 1.1; 8 E5 3 -3")
    p.put("piano", t, 1, "12 F#5 1.05; 13.05 E5 1.2 -2; 14.25 A4 4 -3")
    p.line("drone", 1, "D2", each=33, attack=6, release=5)
    for q in p.notes:                                                               # the floor arrives under the third try
        if q["part"] == "drone":
            q["beat"], q["len"] = 14.0, 20.0
    p.put("glass", "pad", 1, "19 A5 9; 33 D6 9 -2; 33.5 B5 8.5 -4; 43 A5 10", attack=2.6, release=3.0)
    p.put("light", "light", 1, "19.5 E6 4; 23.2 B6 4 -3; 26 F#6 3; 27.3 A6 3 -2; 28.2 C#7 3 -4; 36.5 A6 3; 37.8 E6 3 -2; 38.7 D7 3 -4; 49.8 E6 3 -4")
    p.put("piano", t, 1, "31 F#5 1; 32 E5 1.05 -1; 33.05 A4 1.1 -2; 34.15 B4 4.5 +1")   # four notes, and it stops
    p.put("piano", "bass", 1, "34.15 G2+D3 5 -2")
    p.put("piano", t, 1, "43 F#5 1; 44 E5 1; 45 A4 1.05 -1; 46.05 B4 2 +2; 48.2 C#5 5 -3")
    p.put("piano", "bass", 1, "43 D3+A3 2.8 -3; 46.05 G2+D3 6 -2")
    p.put("drone", "pad", 1, "41 G1 9 -4", attack=4, release=5)
    p.put("tine", "friend", 1, "54 A3 4")                                          # something, through the wall
    p.pedal((1, 2.4), (1, 6.8), (1, 11.9), (1, 30.9), (1, 34.15), (1, 42.9), (1, 46.05), (1, 53.5))
    return p
