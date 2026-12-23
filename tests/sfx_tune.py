"""The new music of Part 16, checked by pitch, because nobody who made it can hear: is each note of the tune there, at
its second, and is there no D anywhere but in stay_16_home?   python tests/sfx_tune.py     (needs numpy; four seconds)"""

import sys
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent.parent / "music" / "scene"
NAMES = "C C# D D# E F F# G G# A A# B".split()

# file: [(second, note), ...]: what the tune has there. The seconds are the ones the story sees, from its call.
# (each file begins 0.05 s before its first moment, and lines_going and goodbye are started 0.03 s into it)
TUNE = {
    "stay_15_lines_going": [(0.0, "F#5"), (0.62, "E5"), (1.25, "A4"), (1.88, "A3"), (3.14, "F#4"), (3.78, "B4"), (5.78, "E4")],
    "stay_15_goodbye": [(0.95, "A3"), (2.35, "B3"), (3.75, "F#4"), (5.30, "E4"), (6.95, "C#5")],
    "leave_15_behind_you_3_yes": [(12.3, "A4"), (13.7, "B4"), (15.1, "F#5"), (16.65, "E5")],
    "leave_15_one_note_loop": [(4.0, "E3"), (4.0, "E4"), (8.0, "E3")],
    "stay_16_home": [(0.0, "D5"), (0.0, "D4")],
}
HOME = "stay_16_home"
LOUDEST_D = -18.0          # dB under the loudest note there is at that moment. (some of what is struck has a D among its overtones,
QUIET_D = -42.0            # and between two notes there is the wood of the piano: that is nothing if it is as quiet as this)
failed = 0


def midi(note):
    return NAMES.index(note[:-1]) + 12 * (int(note[-1]) + 1)


def load(name):
    with wave.open(str(HERE / (name + ".wav")), "rb") as w:
        rate, n, c = w.getframerate(), w.getnframes(), w.getnchannels()
        return np.frombuffer(w.readframes(n), "<i2").reshape(-1, c).mean(axis=1) / 32768.0, rate


def notes(x, rate, second, seconds=0.4):
    """How loud each note of the piano is there, in dB."""
    n = int(seconds * rate)
    a = max(0, int(second * rate))
    part = np.pad(x[a:a + n], (0, max(0, n - len(x[a:a + n]))))
    size = 1 << 17
    f = np.abs(np.fft.rfft(part * np.hanning(n), size)) * 4 / n
    out = {}
    for m in range(40, 90):
        hz = 440 * 2 ** ((m - 69) / 12)
        lo, hi = int(hz * 2 ** (-0.35 / 12) * size / rate), int(hz * 2 ** (0.35 / 12) * size / rate) + 1
        out[m] = 20 * np.log10(f[lo:hi].max() + 1e-7)
    return out


def expect(ok, what):
    global failed
    if not ok:
        failed += 1
        print("FAILED:", what)


for name, tune in TUNE.items():
    x, rate = load(name)
    line = []
    for second, note in tune:
        there = notes(x, rate, second + 0.05 + 0.05)
        before = notes(x, rate, second + 0.05 - 0.42) if second > 0.5 and "loop" not in name else None
        m = midi(note)
        top = max(there.values())
        came = there[m] - before[m] if before else 99.0
        # it is the loudest thing there or near it, it has just begun, and the notes beside it are much quieter
        ok = there[m] > top - 9.0 and came > 6.0 and there[m] > max(there[m - 1], there[m + 1]) + 6.0
        line.append(f"{note} at {second:g}: {there[m]:.0f} dB, {top - there[m]:.0f} under the loudest")
        expect(ok, f"{name}: {note} at {second} s ({there[m]:.0f} dB, loudest {top:.0f}, before it {before[m] if before else 0:.0f})")
    print(name + ":", "; ".join(line))
    worst, where, which = -99.0, 0.0, 62
    for second in np.arange(0.0, len(x) / rate - 0.4, 0.2):
        there = notes(x, rate, second)
        top = max(there.values())
        if top > -55.0:
            # (only where there is a note, and not the slope of the one beside it)
            for m in (50, 62, 74, 86):
                if there[m] > max(there[m - 1], there[m + 1], QUIET_D) and there[m] - top > worst:
                    worst, where, which = there[m] - top, second, m
    print("    no D in it" if worst == -99.0 else f"    loudest D in it: {NAMES[which % 12]}{which // 12 - 1}, {worst:.0f} dB from the loudest note, at {where:.1f} s")
    expect((worst > -1.0) == (name == HOME) and (name == HOME or worst < LOUDEST_D), f"{name}: D belongs to next door")
print("SFX TUNE:", "ok" if failed == 0 else f"{failed} FAILED")
sys.exit(min(failed, 1))
