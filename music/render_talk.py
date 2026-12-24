"""The two small voices: yours and next door's. One touch for each syllable; scripts/sfx.gd puts them together (talk).

    python render_talk.py          writes scene/talk_1_you.wav, talk_1_next.wav and the same for 2 and 3

Three ways of speaking, one of them in use (TALK in sfx.gd):
    1  touched    you: the felt of the piano, hardly touching the string, and a breath. Next door: the first touch of its thumb piano
    2  hummed     both with the mouth closed
    3  whispered  you: only breath, with a note in it. Next door: a fingertip on the wood of its box

A file is a row of touches, 0.15 s each and silent before the next begins: the four notes of the half of the tune that is this
one's own, in the order of the tune, each in four takes, two for a syllable that is stressed and two softer ones for the others. Next
door's file has one more, for when it has forgotten you: its E, held straight, on and off, always one note short of home. There is
no D in it.
"""
import os
import sys
import wave

import numpy as np

from instruments import HERE, SR, Piano, Tine, bump, hz, ramp, shape_noise

RATE = 22050
FRAMES = 3308                       # one touch
SLOT = FRAMES / RATE
YOU = [66, 64, 69, 71]              # F# E A B, from E4 to B4: any lower and the hum of the hall is over it
NEXT = [81, 83, 78, 76]             # A B F# E, an octave over yours
LEVELS = [0.0, 0.0, -2.5, -2.5]     # the four takes, in decibels
LOUD = -20.0                        # the first two, to the ear, in their loudest 0.1 s; sfx.gd says how loud that is

n = FRAMES * 2
t = np.arange(n) / SR


def shape(rise, falls, end=0.143):
    """Up in `rise` seconds, falling to a third every `falls`, and nothing at all from `end` on."""
    e = np.exp(-np.maximum(t - rise, 0) / falls)
    a = int(rise * SR)
    e[:a] *= ramp(a)
    b, c = int((end - 0.05) * SR), int(end * SR)
    e[b:c] *= ramp(c - b)[::-1]
    e[c:] = 0
    return e


def breath(r, centre, octaves):
    x = shape_noise(r, n, lambda f: bump(f, centre, octaves))
    return x / np.sqrt((x**2).mean())


def part(x):
    """Cut or filled to one slot, at a level of its own."""
    x = np.pad(x[:n], (0, max(0, n - len(x))))
    return x / np.sqrt((x[:int(0.1 * SR)]**2).mean())


def touched(who, m, take, r):
    if who == "you":
        x, lead = PIANO.strike(m, [22, 26, 14, 17][take], 0.07)
        x = part(x.mean(axis=1)[max(0, int(lead * SR) - 90):])
        return (x + [0.14, 0.11, 0.17, 0.20][take] * breath(r, 950, 0.8) * np.exp(-t / 0.035)) * shape(0.011, 0.075)
    x = part(TINE.strike(m, [38, 42, 28, 32][take], 0.10, 900 + 10 * m + take))
    return x * shape(0.002, 0.085)


def hummed(who, m, take, r):
    f = float(hz(m))
    you = who == "you"
    # it is on its way to the note when it begins, and not quite still when it is there
    from_ = ([-0.9, -0.5, 0.4, -0.3] if you else [0.5, -0.4, 0.8, 0.3])[take]
    cents = from_ * np.exp(-t / 0.022) - 0.25 * np.maximum(t - 0.09, 0) / 0.05
    phase = 2 * np.pi * np.cumsum(f * 2 ** (cents / 12)) / SR
    x = np.zeros(n)
    for k in range(1, 9):
        # a closed mouth: a low hollow place, and a little nose
        a = (1 / k) / (1 + (k * f / (520 if you else 900)) ** 2) + 0.03 * np.exp(-((k * f - 1250) / 260) ** 2)
        x += a * np.sin(k * phase + 0.7 * k)
    x = part(x) + (0.16 if you else 0.05) * breath(r, 700 if you else 1500, 0.7)
    return x * shape(0.034 if you else 0.028, 0.2, 0.146)


def whispered(who, m, take, r):
    f = float(hz(m))
    if who == "you":
        # breath over the top of something hollow, so that it has a note
        note = sum(g * breath(r, k * f, w) for k, g, w in ((1, 1.0, 0.045), (2, 0.35, 0.05), (3, 0.12, 0.06)))
        return (note + 0.45 * breath(r, [1500, 2100, 1100, 1700][take], 0.5)) * shape(0.022, 0.05, 0.13)
    x = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t / d) for k, a, d in ((1, 1.0, 0.045), (2.7, 0.22, 0.010), (0.5, 0.35, 0.016)))
    return (part(x) + 0.5 * breath(r, 620, 0.7) * np.exp(-t / 0.006)) * shape(0.0015, 0.06, 0.11)


def straight(m):
    """The same height from beginning to end, like everything it does then (sfx.gd: _switched)."""
    count, edge = int(0.09 * SR), int(0.004 * SR)
    there = np.clip(np.minimum(np.arange(n), count - np.arange(n)) / edge, 0, 1)
    w = 2 * np.pi * float(hz(m)) * t
    return (np.sin(w) + 0.22 * np.sin(2 * w) + 0.07 * np.sin(3 * w)) * there


def ear(x):
    """How loud the loudest 0.1 s is, about as K-weighting hears it."""
    size = 1 << 15
    f = np.fft.rfftfreq(size, 1 / SR)
    w = (f**2 / (f**2 + 60.0**2)) * 10 ** (4.0 / 20 * (f**2 / (f**2 + 1500.0**2)))
    y = np.fft.irfft(np.fft.rfft(x, size) * w, size)[:n + 2000]
    k = int(0.1 * SR)
    return 10 * np.log10(np.convolve(y**2, np.ones(k) / k).max() + 1e-12)


def down(x):
    """To 22 050 Hz."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= np.clip((10500 - f) / 900, 0, 1)
    y = np.fft.irfft(X, len(x))[::2]
    y[-40:] = 0
    return y


def row(name, who, kind):
    r = np.random.default_rng(sum(map(ord, name)))
    slots = []
    for m in YOU if who == "you" else NEXT:
        for take in range(len(LEVELS)):
            slots.append((kind(who, m, take, r), LEVELS[take]))
    if who == "next":
        slots.append((straight(NEXT[3]), 0.0))
    out = np.concatenate([down(x * 10 ** ((LOUD + level - ear(x)) / 20)) for x, level in slots])
    assert np.abs(out).max() < 0.99, name
    path = os.path.join(HERE, "scene", name + ".wav")
    d = np.random.default_rng(5)
    dither = (d.random(len(out)) - d.random(len(out))) * (out != 0)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(np.round(out * 32767 + dither).astype("<i2").tobytes())
    print(f"{name}.wav  {len(slots)} touches of {SLOT:.2f} s, peak {np.abs(out).max():.2f}, {os.path.getsize(path) / 1000:.0f} kB")


if __name__ == "__main__":
    PIANO, TINE = Piano(), Tine()
    for i, kind in enumerate((touched, hummed, whispered)):
        for who in ("you", "next"):
            row(f"talk_{i + 1}_{who}", who, kind)
