"""Makes the scene cues in scene/ from score_scene.py.

    python render_scene.py                    everything
    python render_scene.py first_word catch   only those

They are 16-bit files at 22 050 samples a second (the single notes in lights/ at 32 000), because the game runs in a browser.
Hardly anything in this music lies above what that can hold; `small()` prints how much was left behind. Only the endings are stereo.
Every file is already balanced against the others: play them all at the same volume.
"""
import os
import sys
import wave
import numpy as np
import score_scene as S
import render
from check import loudness, blocks
from instruments import SR, Drone, ramp
from render import Band, clean, whole, fade_out

RATE = SR // 2
render.CHANGES.update({
    "first word": render.CHANGES.get("us", {}),
    "behind you 2": {"piano": (0.0, -9.0)},
    "behind you 3": {"piano": (0.0, -8.0), "strings": (-8.0, -5.0)},
    "step back": {"tine": (-3.5, -8.0)},
    "one note": {"strings": (-8.0, -4.0)},
    "catch slow": {"piano": (0.0, -12.0), "tine": (-3.0, -11.0), "strings": (-9.0, -5.0)},
    "comes back": {"piano": (0.0, -13.0), "tine": (-3.0, -12.0), "strings": (-9.0, -5.0)},
    "forgetting": {"piano": (0.0, -13.0), "tine": (-3.0, -12.0)},
    "opening": {"drone": (0.0, -6.0)},
    "walk": {"piano": (0.0, -13.0), "drone": (-2.0, -10.0)},
    "light note": {"piano": (0.0, -10.0), "tine": (0.0, -10.0)},
    "lines going": {"piano": (0.0, -13.0), "tine": (-3.0, -12.0)},
    "goodbye": {"piano": (0.0, -11.0), "tine": (-2.0, -9.0), "strings": (-6.0, -6.0)},
    "home": {"piano": (0.0, -9.0), "tine": (0.0, -8.0), "strings": (-9.0, -4.0)},
    "behind you yes": {"piano": (0.0, -8.0), "strings": (-7.0, -5.0)},
})


def small(x, mono, name="", rate=RATE):
    """44 100 to a lower rate. The file is treated as a circle, so a loop still closes."""
    step = SR // np.gcd(SR, rate)
    x = x[:len(x) // step * step]
    if mono:
        x = x.mean(axis=1, keepdims=True)
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    top = rate / 2
    keep = 0.5 + 0.5 * np.cos(np.pi * np.clip((f - 0.93 * top) / (0.07 * top), 0, 1))
    lost = np.fft.irfft(X * (1 - keep)[:, None], len(x), axis=0)
    n = len(x) // step * (rate // np.gcd(SR, rate))
    y = np.fft.irfft(X[:n // 2 + 1] * keep[:n // 2 + 1, None], n, axis=0) * n / len(x)
    if name:
        print(f"    {name}: loudest moment of what was left behind {20 * np.log10(np.abs(lost).max() + 1e-9):.0f} dB")
    return y


def write(name, y, seed=1, rate=RATE):
    r = np.random.default_rng(seed)
    dither = (r.random(y.shape) - r.random(y.shape)) / 32768.0 * (y != 0)          # true silence stays true silence
    q = np.clip(np.round((y + dither) * 32767), -32768, 32767).astype("<i2")
    path = os.path.join("scene", *name.split("/")) + ".wav"
    with wave.open(path, "wb") as w:
        w.setnchannels(q.shape[1])
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(q.tobytes())
    print(f"  {name}.wav  {len(q) / rate:.2f} s  {os.path.getsize(path) / 1e6:.2f} MB")


def gain(x, lufs, mono, peak=-1.0):
    heard = np.repeat(x.mean(axis=1, keepdims=True), 2, axis=1) if mono else x
    return min(10 ** ((lufs - loudness(heard)) / 20), 10 ** (peak / 20) / np.abs(heard).max())


def shot(band, piece, name, lufs, mono, seconds, fade=1.5):
    """Plays once and rings out."""
    perf, x = whole(band, piece, 8.0)
    x = clean(x)[:int(seconds * SR)]
    write(name, small(fade_out(x * gain(x, lufs, mono), fade), mono, name))
    return perf


def hard(band, piece, name, lufs, mono):
    """Stops dead. What follows in the file is digital silence."""
    perf, x = whole(band, piece, 2.0)
    at = piece.sec(piece.cut)
    x = fade_out(clean(x)[:int((at + 1.0) * SR)], 0.8)
    x = x * gain(x[:int(at * SR)], lufs, mono)
    y = small(x, mono, name)
    k = int(at * RATE)
    y[k - 110:k] *= ramp(110)[::-1][:, None]
    y[k:] = 0
    write(name, y[:k + RATE // 2])
    print(f"    stops at {at:.2f} s in the file")


def rounds(x, length):
    """The ring of the ending laid over the beginning, on a length that halves evenly."""
    n = int(round(length * RATE)) * 2
    y = x[:n].copy()
    tail = x[n:2 * n]
    y[:len(tail)] += tail
    return y


def do_first_word(band):
    hard(band, S.first_word(), "stay_16_first_word_10s", -16.0, False)


def do_first_word_long(band):
    hard(band, S.first_word_long(), "stay_16_first_word_25s", -16.5, False)


def do_behind(band):
    p = S.behind_open()
    perf = shot(band, p, "leave_15_behind_you_1_opening", -19.0, False, p_len(p) + 6.0, 3.0)
    print(f"    part 2 starts {perf['length']:.2f} s after part 1")
    p = S.behind_thin()
    perf = shot(band, p, "leave_15_behind_you_2_thinning", -27.0, True, p_len(p) + 2.0, 3.0)
    print("    bars at", ", ".join(f"{p.sec(p.at(b)) - 0.05:.2f}" for b in range(1, 10)))
    shot(band, S.behind_wiped(), "leave_15_behind_you_3_wiped", -34.5, True, 11.05, 2.6)


def do_walk(band):
    """Two layers. The first is next door itself; the echo it leaves in the hall is in the second. So when the game turns the first one
    down, next door does not only get quieter, it gets further away."""
    p = S.walk()
    perf = p.perform()
    voice = [q for q in perf["notes"] if q["part"] == "tine"]
    n = int((perf["length"] + 7.0) * SR)
    dry = band.of["tine"].play(voice, perf["pedal"], n)
    echo = band.room(dry)[:n]
    rest = band.part(perf, "piano", 7.0) + band.part(perf, "drone", 7.0)
    heard = lambda x: loudness(np.repeat(x.mean(axis=1, keepdims=True), 2, axis=1))
    dry *= 10 ** ((heard(rest) + 4.0 - heard(dry)) / 20)                            # the voice 4 dB over the steps
    rest[:len(echo)] += echo * 10 ** ((heard(dry) - 12.0 - heard(echo)) / 20)       # its echo 12 dB under the voice
    one, two = (rounds(clean(x), perf["length"]) for x in (dry, rest))
    g = gain(one + two, -25.0, True)
    write("leave_14_walk_1_next_door", small(one * g, True, "next door"))
    write("leave_14_walk_2_steps", small(two * g, True, "steps"))
    print("    bars at", ", ".join(f"{p.sec(p.at(b)) - 0.05:.2f}" for b in range(1, 18)))


def p_len(p):
    p._clock()
    return p.sec(p.end) - 0.05


def do_confession(band):
    p = S.confession()
    perf = p.perform()
    out = []
    for i in range(5):
        parts = sorted({q["part"] for q in perf["notes"] if q["part"].endswith(str(i + 1))})
        out.append(rounds(clean(sum(band.part(perf, q, 7.0) for q in parts)), perf["length"]))
    full = sum(out).mean(axis=1, keepdims=True)
    g = min(gain(sum(out), -19.0, True), 0.86 / np.abs(full).max())
    for x, name in zip(out, ("1_floor", "2_your_voice", "3_strings", "4_running", "5_sky")):
        write("stay_14_layer" + name, small(x * g, True, name))
    shot(band, S.step_back(), "stay_14_step_back", -26.0, True, 5.0)


def do_one_note(band):
    p = S.one_note()
    perf, x = whole(band, p, 7.0)
    y = rounds(clean(x), perf["length"])
    write("stay_15_one_note_loop", small(y * gain(y, -26.0, True), True, "one note"))


def looped(band, p, name, lufs):
    perf, x = whole(band, p, 7.0)
    y = rounds(clean(x), perf["length"])
    write(name, small(y * gain(y, lufs, True), True, name))
    print("    bars at", ", ".join(f"{p.sec(p.at(b)) - 0.05:.2f}" for b in range(1, p.bars + 1)))


def do_catch(band):
    looped(band, S.catch(), "02_catch_loop", -24.0)


def do_catch_slow(band):
    looped(band, S.catch_slow(), "05_12_catch_slow_loop", -26.0)


def do_comes_back(band):
    shot(band, S.comes_back(), "09_it_comes_back", -22.0, True, 10.0, 2.5)


def do_forgetting(band):
    shot(band, S.forgetting_cue("next door"), "07_forgetting_next_door", -25.0, True, 13.0, 3.0)
    shot(band, S.forgetting_cue("you"), "07_forgetting_you", -25.0, True, 13.0, 3.0)


def do_opening(band):
    """The drone breathes 10 dB in and out, which is too much for a bed: here it breathes 3."""
    p = S.opening()
    perf, x = whole(band, p, 7.0)
    wave_ = np.sin(2 * np.pi * np.arange(len(x)) / SR / Drone.breath - 1.3)
    x *= ((0.85 + 0.15 * wave_) / (0.62 + 0.38 * wave_))[:, None]
    y = rounds(clean(x), perf["length"])
    write("01_opening_loop", small(y * gain(y, -35.0, True), True, "opening"))


def do_lights(band):
    """Every note as loud to the ear as the others, halfway between how hard it speaks and how it holds."""
    os.makedirs(os.path.join("scene", "lights"), exist_ok=True)
    todo = [("lights/you_" + n.replace("#", "s"), n, "piano", -27.0) for n in S.LIGHTS]
    todo += [(f"lights/next_door_yellow_{a}_" + n.replace("#", "s"), n, "tine", -24.0) for a, n in S.YELLOW]
    for path, note, part, level in todo:
        _, x = whole(band, S.light_note(note, part), 3.0)
        x = clean(x)[int(0.03 * SR):int(2.83 * SR)]                                 # speaks 0.02 s into the file
        x[:200] *= ramp(200)[:, None]
        heard = np.repeat(x.mean(axis=1, keepdims=True), 2, axis=1)
        struck, held = blocks(heard, 0.1, 0.01).max(), blocks(heard, 0.4, 0.05).max()
        x = fade_out(x * 10 ** ((level + 1.2 - (struck + held) / 2) / 20), 1.4)
        write(path, small(x, True, "", 32000), rate=32000)


# ---- Part 16: moments that are laid over what is already sounding, because the player decides when they come

def some(perf, which):
    """The same performance with only some of its notes."""
    return {**perf, "notes": [q for q in perf["notes"] if which(q)]}


def heard(x):
    return loudness(np.repeat(x.mean(axis=1, keepdims=True), 2, axis=1))


def without_d(x, down=14.0):
    """A low G has a D among its overtones, and loud enough to hear when it is held. Not here: 14 dB less of just that."""
    n = len(x) + SR
    f = np.fft.rfftfreq(n, 1 / SR)
    less = np.ones(len(f))
    for d in (293.66, 587.33, 1174.7):
        near = 12 * np.log2(np.maximum(f, 1.0) / d)                        # semitones
        less *= 1 - (1 - 10 ** (-down / 20)) * np.exp(-0.5 * (near / 0.3) ** 4)
    return np.fft.irfft(np.fft.rfft(x, n, axis=0) * less[:, None], n, axis=0)[:len(x)]


def do_lines_going(band):
    """Ends in nothing: the one long note is another file, and has been there all the time."""
    p = S.lines_going()
    shot(band, p, "stay_15_lines_going", -23.5, True, 11.5, 2.0)
    print("    notes at", ", ".join(f"{p.sec(p.at(b, k)) - 0.05:.2f}" for b in range(1, 5) for k in (1, 2, 3)), "| D would be", f"{p.sec(p.at(4, 3)) - 0.05:.2f}")


def do_goodbye(band):
    """The thumb piano says each note of next door's and the strings hold it; the rest stays 8 dB under the two of them."""
    p = S.goodbye()
    perf = p.perform()
    of = lambda name, *voices: band.part(some(perf, lambda q: q["part"] == name and q["voice"] in voices), name, 2.0)
    a, b = int(1.0 * SR), int(8.6 * SR)
    to = lambda x, level: x * 10 ** ((level - heard(x[a:b])) / 20)
    line = to(of("tine", "friend"), -3.5) + to(of("strings", "friend"), 0.0)
    rest = to(without_d(to(of("piano", "bass", "inner"), 0.0) + to(of("strings", "pad"), 0.0)), heard(line[a:b]) - 8.0)
    yours = of("piano", "tune")
    k = int((S.GOODBYE[4] + 0.05) * SR)
    yours *= 10 ** ((blocks(line[a:b]).max() - 3.0 - blocks(yours[k:k + SR]).max()) / 20)          # your one note, not louder than any of its own
    x = fade_out(clean(line + yours + rest)[:int(16.0 * SR)], 2.0)
    write("stay_15_goodbye", small(x * gain(x[:b], -20.5, False), False, "goodbye"))


def do_home(band):
    """As loud as the two yellow notes: it is the third of them."""
    _, x = whole(band, S.home(), 3.0)
    x = clean(x)[int(0.03 * SR):int(6.0 * SR)]
    x[:200] *= ramp(200)[:, None]
    both = np.repeat(x.mean(axis=1, keepdims=True), 2, axis=1)
    x = fade_out(x * 10 ** ((-24.0 + 1.2 - (blocks(both, 0.1, 0.01).max() + blocks(both, 0.4, 0.05).max()) / 2) / 20), 2.5)
    write("stay_16_home", small(x, True, "home"))


def do_waits(band):
    p = S.waits()
    perf, x = whole(band, p, 7.0)
    y = rounds(clean(x), perf["length"])
    write("leave_15_one_note_loop", small(y * gain(y, -31.0, True), True, "one note"))


def do_behind_yes(band):
    """Twenty seconds from the moment you ask, and then there is nothing at all. The four notes of the end are each 4.5 dB further off
    than the one before, and only 2 dB further off in the room: what is left of them in the end is mostly the place they are in."""
    n = int(20.0 * SR)
    x = np.zeros((n, 2))
    _, first = whole(band, S.behind_yes(), 1.0)
    first = clean(first)[:n]
    x[:len(first)] += first * 10 ** ((-30.0 - loudness(first[int(0.2 * SR):int(5.0 * SR)])) / 20)
    for i, at in enumerate(S.AWAY):
        perf = S.behind_away(i).perform()
        dry = band.of["piano"].play(perf["notes"], perf["pedal"], int(8.0 * SR))
        wet = band.room(dry)[:len(dry)]
        dry *= 10 ** ((-28.0 - 4.5 * i - blocks(dry).max()) / 20)
        wet *= 10 ** ((-35.0 - 2.0 * i - blocks(wet).max()) / 20)
        one = clean(dry + wet)
        a = int((at + 0.05 - S.LEAD) * SR)
        m = min(len(one), n - a)
        x[a:a + m] += one[:m]
    write("leave_15_behind_you_3_yes", small(fade_out(x, 1.6), False, "behind you yes"))


ALL = {k[3:]: v for k, v in list(globals().items()) if k.startswith("do_")}

if __name__ == "__main__":
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    os.makedirs("scene", exist_ok=True)
    band = Band()
    for name in sys.argv[1:] or ALL:
        print(name)
        ALL[name](band)
