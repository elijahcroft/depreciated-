"""Turns the notes in score.py into wav files with the instruments in instruments.py.

    python render.py                 everything
    python render.py us outside      only those

Each part has a level and an amount of room, in decibels. To try another piano, change PIANO.
"""
import sys
import numpy as np
import score
from instruments import SR, Piano, Tine, Strings, Glass, Drone, Room, write_wav, ramp
from check import loudness

PIANO = Piano

#              level  room            (room is how much of the part goes into the big dark space behind)
MIX = {
    "piano":   (0.0, -12.0),
    "tine":    (-3.5, -10.0),
    "strings": (-6.0, -6.0),
    "glass":   (1.0, -4.0),
    "light":   (-2.0, -3.0),
    "drone":   (2.0, -10.0),
}
CHANGES = {
    "next door": {"piano": (0.0, -16.0), "tine": (-3.0, -14.0)},
    "waking": {"piano": (0.0, -9.0), "tine": (-13.0, 1.0)},
    "forgetting": {"piano": (0.0, -13.0), "tine": (-5.0, -11.0)},
    "telling them": {"strings": (-7.0, -6.0), "drone": (3.0, -10.0)},
}


class Band:
    def __init__(self):
        piano = PIANO()
        self.of = {"piano": piano, "light": piano, "tine": Tine(), "strings": Strings(), "glass": Glass(), "drone": Drone(piano)}
        self.room = Room()

    def part(self, perf, name, tail):
        """One part of a performance, with its room, as heard. `name` may carry a layer number: piano2."""
        kind = name.rstrip("0123456789")
        notes = [q for q in perf["notes"] if q["part"] == name]
        n = int((perf["length"] + tail) * SR)
        dry = self.of[kind].play(notes, perf["pedal"], n)
        level, send = {**MIX, **CHANGES.get(perf["name"], {})}[kind]
        out = self.room(dry * 10 ** (send / 20))[:n]
        out[:n] += dry
        return out * 10 ** (level / 20)


def clean(x):
    """Take out what is too low to hear, and make sure the file starts from nothing."""
    size = 1 << int(np.ceil(np.log2(len(x) + SR)))
    f = np.fft.rfftfreq(size, 1 / SR)
    g = 1 / np.sqrt(1 + (30.0 / np.maximum(f, 1e-3)) ** 6)
    y = np.fft.irfft(np.fft.rfft(x, size, axis=0) * g[:, None], size, axis=0)[:len(x)]
    y[:220] *= ramp(220)[:, None]
    return y


def finish(x, lufs, peak=-1.0):
    """Set the level once for the whole file. Nothing is squashed: the quiet parts stay quiet."""
    g = 10 ** ((lufs - loudness(x)) / 20)
    return x * min(g, 10 ** (peak / 20) / np.abs(x).max())


def whole(band, piece, tail=7.0):
    perf = piece.perform()
    parts = sorted({q["part"] for q in perf["notes"]})
    return perf, sum(band.part(perf, name, tail) for name in parts)


def fade_out(x, seconds):
    n = int(seconds * SR)
    x = x.copy()
    x[-n:] *= ramp(n)[::-1][:, None]
    return x


def cut(x, at):
    """The hard cut: full sound, then nothing. Five thousandths of a second, only so that it does not click."""
    k = int(at * SR)
    y = x[:k].copy()
    y[-220:] *= ramp(220)[::-1][:, None]
    return np.concatenate([y, np.zeros((int(1.5 * SR), 2))])


def loop(x, length):
    """Lay the ring of the ending over the beginning, so that it can go round for ever."""
    n = int(round(length * SR))
    y = x[:n].copy()
    y[:len(x) - n] += x[n:]
    return y


def do_us(band):
    p = score.us(ending=True)
    perf, x = whole(band, p)
    x = finish(clean(x), -17.0)
    at = p.sec(p.cut) - p.stops[p.cut]
    print(f"us: both halves together from {p.sec(p.at(23)):.1f} s, cut at {at:.2f} s")
    write_wav("us.wav", cut(x, at))
    write_wav("us_with_quiet_ending.wav", fade_out(x, 4.0))


def do_outside(band):
    p = score.outside()
    perf, x = whole(band, p)
    at = p.sec(p.cut)
    x = x[:int((at + 1) * SR)]
    x = finish(clean(x), -19.0)
    print(f"outside: the last question ends at {p.sec(p.at(22, 3)):.1f} s, cut at {at:.2f} s")
    write_wav("outside.wav", cut(x, at))


def do_next_door(band):
    p = score.next_door()
    perf, x = whole(band, p)
    y = loop(clean(x), perf["length"])
    write_wav("next_door_loop.wav", finish(y, -22.0))


def do_telling(band):
    p = score.telling()
    perf = p.perform()
    layers = []
    for i, name in enumerate(score.LAYERS):
        parts = sorted({q["part"] for q in perf["notes"] if q["part"].endswith(str(i + 1))})
        layers.append(clean(sum(band.part(perf, q, 7.0) for q in parts)))
    t = np.arange(len(layers[0])) / SR
    entries = [p.sec(p.at(1 + 8 * i)) for i in range(5)]
    full = np.zeros_like(layers[0])
    for i, (x, e) in enumerate(zip(layers, entries)):
        full += x * (1.0 if i == 0 else np.interp(t, [e - 1.6, e], [0, 1]) ** 1.5)[..., None] if i else x
    loud = finish(full, -18.0)
    g = np.abs(loud).max() / np.abs(full).max()
    looped = [loop(x * g, perf["length"]) for x in layers]
    top = np.abs(sum(looped)).max()
    if top > 0.89:
        g *= 0.89 / top
        looped = [x * 0.89 / top for x in looped]
    write_wav("telling_them.wav", fade_out(full * g, 3.0))
    for x, name in zip(looped, score.LAYERS):
        write_wav(f"telling_them_layer{name}.wav", x)
    print("telling them: layers come in at", ", ".join(f"{e:.1f}" for e in entries), "s")


def do_forgetting(band):
    perf, x = whole(band, score.forgetting(), 1.5)
    write_wav("forgetting.wav", fade_out(finish(clean(x), -23.0), 3.0))


def do_waking(band):
    perf, x = whole(band, score.waking(), 4.0)
    write_wav("waking.wav", fade_out(finish(clean(x), -26.0), 4.0))


ALL = {"us": do_us, "outside": do_outside, "next_door": do_next_door, "telling": do_telling, "forgetting": do_forgetting, "waking": do_waking}

if __name__ == "__main__":
    import os
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    band = Band()
    for name in sys.argv[1:] or ALL:
        ALL[name](band)
