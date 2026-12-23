"""The cues that fit the scenes of story/SCRIPT_V2_DRAFT.md, as notes. Same tune, same rules as score.py.

The game already gives next door one note of its own (sfx.gd, ITS_NOTE = 587.3 Hz). That is D: home, the note your half of
the tune never reaches. So in STAY the music stops where that note is due, and in LEAVE the music never plays a D
once you are listening for it: the only one is the game's own.
"""
from score import Piece, LEAD, three, wide, lights, telling, next_door


def excerpt(p, first, last, name):
    """Bars first..last of a piece, as a piece of its own."""
    a, b = p.at(first), p.at(last + 1)
    q = Piece(name, last - first + 1, seed=61, beats=p.beats)
    q.notes = [{**n, "beat": n["beat"] - a} for n in p.notes if a <= n["beat"] < b]
    q.curves = {k: ([x - a for x in xs], ys) for k, (xs, ys) in p.curves.items()}
    q.arcs = [(x - a, n, lean) for x, n, lean in p.arcs if a <= x < b]
    q.stops = {x - a: s for x, s in p.stops.items() if a <= x < b}
    q.peds = [[x - a for x in c if a <= x <= b] for c in p.peds]
    q.peds = [c for c in q.peds if len(c) > 1]
    return q


def fit(p, beat, seconds):
    """Stretch the tempo so that `beat` falls exactly this long after the first note."""
    p._clock()
    k = (p.sec(beat) - p.sec(0)) / seconds
    p.tempo_points = [(b, v * k) for b, v in p.tempo_points]
    p.stops = {b: s / k for b, s in p.stops.items()}
    return p


# ====================================================================== STAY 16: first word

def both(p, bar):
    """The last five beats, the same in both versions: your second half over next door's first, then next door's
    second half with you playing it too. E, C#, and D would be next."""
    wide(p, bar, [("B5", "D5", "F#5"), ("D6", "F#5", "A5"), ("C#6", "F#5", "B5")])          # the D is next door's own note
    three(p, bar, "G2 D3 G3 B3 D4 B3 G3 D3 G#2 E3 B3 E4")
    p.put("piano", "bass", bar, "1 G1 1.9 -4; 3 G#1+G#2 0.95")
    a = "1 A3 1; 2 B3 1; 3 F#4 1"
    p.put("tine", "friend", bar, a.replace("F#4 1", "F#4 1 +3"))
    p.put("strings", "friend", bar, "1 A3 1 +16; 2 B3 1 +18; 3 F#4 1 +22", attack=0.10, release=0.45)

    n = bar + 1
    p.put("piano", "bass", n, "1 A0+A1 1.98")
    p.put("piano", "tune", n, "1 E5+E6 1; 2 C#5+C#6 0.98 +3")
    p.put("piano", "second", n, "1 G5+B5 1; 2 E5+G5 0.98")
    p.put("piano", "second", n, "1.25 E2 1; 1.5 A2 1; 1.75 E3 1; 2 A2+C#3+G3 0.98")
    for i, (lo, hi) in enumerate(zip("A2 C#3 E3 G3 B3 C#4 E4 G4 B4 C#5 E5 G5".split(), "E4 G4 B4 C#5 E5 G5 B5 C#6 E6 G6 B6 C#7".split())):
        push = -36 + 5.4 * i
        p.put("piano", "second", n, f"{2.16 + 0.069 * i:.3f} {lo} 0.06 {push:.1f}; {2.16 + 0.069 * i:.3f} {hi} 0.06 {push:.1f}")
    p.put("tine", "friend", n, "1 E4+E5 1; 2 C#4+C#5 0.98 +4")
    p.put("strings", "friend", n, "1 E4 1 +16", attack=0.10, release=0.4)
    p.put("strings", "friend", n, "2 C#4 0.99 +16", attack=0.10, release=0.3, swell=8.0)
    p.put("strings", "pad", n, "1 A2 1.99; 1 G3 1.99; 1 B4 1.99; 1 G5 1.99", attack=0.4, release=0.3, swell=8.0)
    p.put("glass", "pad", n, "1 E6 1.99", attack=0.6, release=0.3, swell=8.0)
    lights(p, f"{n} 1.25 E7; {n} 1.5 G7; {n} 1.75 B7; {n} 2.25 E7; {n} 2.4 G7; {n} 2.55 A7; {n} 2.7 C#8; {n} 2.85 B7")
    p.cut = p.at(n, 3)


def first_word():
    """One note. Then your half. Then both, and it stops one note early. Eleven beats, 9.7 seconds."""
    p = Piece("first word", 4, seed=71)
    p.tempo((1, 66), (2, 70), (3, 73), (3.9, 72), (4, 66), (4.4, 58), (5, 56))
    p.loud("piano", (1, 70), (2, 66), (2.9, 80), (3, 94), (3.7, 104), (4, 116), (5, 120))
    p.loud("tine", (1, 60), (3, 104), (4, 118), (5, 122))
    p.loud("strings", (1, 40), (2, 50), (3, 70), (3.7, 84), (4, 96), (5, 106))
    p.loud("glass", (1, 40), (2, 46), (3, 60), (4, 70), (5, 72))
    p.loud("light", (1, 40), (2, 52), (3, 76), (4, 88), (5, 88))
    p.put("piano", "tune", 1, "1 F#5 2.95")
    p.put("piano", "tune", 2, "1 F#5 1; 2 E5 1; 3 A4 1")
    p.put("piano", "second", 2, "3 E4 0.95 -6")
    three(p, 2, "F#2 C#3 A3 E4 C#4 A3", 0.5)
    p.put("glass", "pad", 1, "2 A5 5", attack=1.6, release=0.8)
    p.put("strings", "pad", 2, "1 F#3 3; 1 A3 3; 1 E4 3", attack=1.1, release=0.6)
    p.put("strings", "pad", 3, "1 G2 2; 3 G#2 1; 1 D4 2; 3 E4 1; 1 B4 3; 1 F#5 3", attack=0.35, release=0.5)
    p.put("glass", "pad", 3, "1 B5 3", attack=0.6, release=0.8)
    both(p, 3)
    p.pedal(1, 2, (2, 3), 3, (3, 3), 4, (4, 3))
    return fit(p, p.cut, 9.7)


def first_word_long():
    """The same ending with a little more road before it: next door answers once, and once it climbs. 25 seconds."""
    p = Piece("first word long", 10, seed=73)
    p.tempo((1, 64), (4, 67), (6, 70), (7, 74), (7.9, 70), (8, 71), (9, 73), (9.9, 72), (10, 66), (10.4, 58), (11, 56))
    p.phrase(2)
    p.phrase(4)
    p.loud("piano", (1, 66), (3, 62), (5, 62), (6, 67), (7, 76), (7.8, 88), (8, 94), (9, 98), (9.7, 106), (10, 116), (11, 120))
    p.loud("tine", (1, 60), (4, 74), (6, 74), (9, 106), (10, 118), (11, 122))
    p.loud("strings", (1, 40), (4, 46), (6, 56), (7, 64), (8, 74), (9, 74), (9.7, 86), (10, 96), (11, 106))
    p.loud("glass", (1, 40), (6, 50), (8, 62), (10, 70), (11, 72))
    p.loud("light", (1, 40), (5, 48), (7, 62), (8, 76), (10, 88), (11, 88))
    p.put("piano", "tune", 1, "1 F#5 2.95")
    p.put("piano", "tune", 2, "1 F#5 1; 2 E5 1 -2; 3 A4 1 -3")
    p.put("piano", "tune", 3, "1 B4 2 +2; 3 C#5 1.9 -3 @40")
    p.put("piano", "bass", 2, "1 D3+A3 2.8 -6")
    three(p, 3, "G2 D3 B3 A3 D3 B3", 0.5)
    # the answer, but what it lands on is not home: the floor has moved under it
    p.put("tine", "friend", 4, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put("tine", "friend", 5, "1 E4 2; 3 D4 1.5 -2 @40")
    three(p, 4, "B2 F#3 D4 F#4 D4 F#3", 0.5)
    three(p, 5, "Bb2 F3 A3 D4 A3 F3", 0.5)
    third = 1 / 3
    p.put("piano", "tune", 6, "1 Bb5 1; 2 A5 1; 3 D5 1")
    p.put("piano", "second", 6, "1 D5 0.9; 3 A4 0.9")
    p.put("piano", "tune", 7, "1 E6 1; 2 D6 1; 3 G5 0.5; 3.5 C#6 0.25; 3.75 E6 0.25")
    p.put("piano", "second", 7, "1 E5+B5 0.9; 2 D5 0.9; 3 B4 0.5")
    three(p, 6, "G2 D3 F3 Bb3 F3 D3 F3 Bb3 D4", third)
    three(p, 7, "A1 E2 A2 D3 G3 D3 G3 B3 D4 B3 D4 E4")
    wide(p, 8, [("F#6", "A5", "C#6"), ("E6", "A5", "C#6"), ("A5", "E5", "F#5")])
    three(p, 8, "F#2 C#3 F#3 A3 C#4 A3 F#3 C#3 F#2 E3 A3 C#4")
    p.put("piano", "bass", 8, "1 F#1 1.2 -6")
    p.line("strings", 4, "B2 Bb2 G2 A2 F#2", attack=0.7, release=0.8)
    p.line("strings", 4, "D4 = = = C#4", attack=0.8, release=0.8)
    p.line("strings", 5, "A3 G4 B4 A4", attack=0.7, release=0.8)
    p.line("strings", 8, "F#5", attack=0.4, release=0.6)
    p.line("glass", 2, "A5 B5 = A5 D6 E6 =", attack=1.0, release=1.2)
    p.put("strings", "pad", 9, "1 G2 2; 3 G#2 1; 1 D4 2; 3 E4 1; 1 B4 3; 1 F#5 3", attack=0.35, release=0.5)
    p.put("glass", "pad", 9, "1 B5 3", attack=0.6, release=0.8)
    both(p, 9)
    p.pedal(1, 2, 3, 4, 5, 6, 7, 8, (8, 3), 9, (9, 3), 10, (10, 3))
    return fit(p, p.cut, 25.0)


# ====================================================================== LEAVE 14: the walk

def walk():
    """Next door says its half, four times. After each one there are two bars where you would answer, and there are only your steps.
    One step a beat, never the tune, never a C#. Level all the way, so it can be cut anywhere. Sixteen bars, round and round."""
    p = Piece("walk", 16, seed=113)
    p.tempo((1, 68), (17, 68))
    for b in range(1, 16, 2):
        p.phrase(b, 2, 0.02)
    p.loud("tine", (1, 60), (17, 60))
    p.loud("piano", (1, 50), (17, 50))
    p.loud("drone", (1, 44), (17, 44))
    F = "tine"
    p.put(F, "friend", 1, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(F, "friend", 2, "1 E4 2; 3 D4 2 -3 @40")
    p.put(F, "friend", 5, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(F, "friend", 6, "1 E4 2; 3 D4 2 -3 @40")
    p.put(F, "friend", 9, "1 D4 1; 2 E4 1; 3 B4 1 +2")                 # the bravest one: a little higher
    p.put(F, "friend", 10, "1 A4 2; 3 G4 2 -3 @40")
    p.put(F, "friend", 13, "1 A3 1; 2 B3 1; 3 F#4 1 +2")
    p.put(F, "friend", 14, "1 E4 2; 3 D4 2 -4 @50")                     # home, but the floor under it is still on its way
    steps = ("D3 A2 D3", "G2 D3 B2", "F#2 A2 D3", "G2 B2 D3", "B2 F#3 D3", "E2 B2 G3", "F#2 D3 A3", "G2 D3 B3",
             "G2 D3 G3", "C3 G3 E3", "B2 D3 G3", "A2 E3 G3", "G2 B2 D3", "A2 E3 G3", "A2 D3 E3", "A2 E3 G3")
    foot = 0
    for bar, three_steps in enumerate(steps, 1):
        for beat, nm in enumerate(three_steps.split(), 1):
            p.put("piano", "bass", bar, f"{beat} {nm} 1.05 {(2, -5)[foot % 2]}")        # left, right, left, right
            foot += 1
    p.line("drone", 1, "F#3 G3 F#3 G3 F#3 G3 F#3 G3 G3 = = = = = = =", attack=1.0, release=1.4)
    p.line("drone", 1, "D3 = = = B2 = D3 = = E3 D3 = = = = =", attack=1.0, release=1.4)
    p.pedal(*range(1, 18))
    return p


# ====================================================================== LEAVE 15: behind you

def behind_open():
    """Four bars. Everything widens, and it stops asking for home."""
    p = Piece("behind you 1", 4, seed=79)
    p.tempo((1, 78), (2, 80), (3, 84), (4, 84), (4.9, 76), (5, 72))
    p.loud("piano", (1, 48), (2, 54), (3, 68), (4, 84), (4.9, 88))
    p.loud("strings", (1, 34), (2, 42), (3, 58), (4, 74), (5, 78))
    p.loud("glass", (1, 46), (4, 62), (5, 60))
    p.loud("light", (1, 50), (3, 62), (4, 74), (5, 60))
    third = 1 / 3
    p.put("piano", "tune", 1, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -2")
    p.put("piano", "tune", 2, "1 B4 2 +2; 3 C#5 1 @25")
    three(p, 1, "D3 A3 E4 D4 A3 D4", 0.5)
    three(p, 2, "G2 D3 B3 A3 D3 B3", 0.5)
    p.put("piano", "tune", 3, "1 A5 1 +2; 2 G5 1; 3 C5 1")
    p.put("piano", "second", 3, "1 A4+D5 0.95; 2 G4 0.95")
    p.put("piano", "tune", 4, "1 D6 2 +2; 3 E6 1 +3")                       # the second half thrown up an octave
    p.put("piano", "second", 4, "1 D5+G5 1.9; 3 E5+G5 1")
    three(p, 3, "Bb2 F3 C4 D4 F4 D4 C4 F4 D4", third)
    three(p, 4, "C2 G2 C3 E3 G3 E3 G3 C4 E4 C4 E4 G4")
    lights(p, "3 3.67 D7; 4 1.75 E7; 4 2.75 G7; 4 3.6 A7")
    p.line("strings", 1, "D3 G2 Bb2 C3", attack=0.7, release=0.9)
    p.line("strings", 1, "A3 B3 F4 E4", attack=0.7, release=0.9)
    p.line("strings", 2, "D4 = G4", attack=0.7, release=0.9)
    p.line("strings", 3, "A4 C5", attack=0.6, release=1.0)
    p.line("glass", 1, "A5 B5 C6 D6", attack=0.9, release=1.4)
    p.pedal(1, 2, 3, 4, 5)
    return p


def behind_thin():
    """The opening of the game backwards: four notes, three, two, one. One chord all the way, so it can be left at any moment.
    There is no D in it. The only D is next door's note, and that is not in the music."""
    p = Piece("behind you 2", 8, seed=83)
    p.tempo((1, 66), (3, 65), (6, 62), (9, 58))
    p.loud("piano", (1, 54), (3, 47), (5, 42), (7, 38), (9, 34))
    p.loud("strings", (1, 56), (2, 46), (4, 38), (6, 30), (9, 22))
    p.loud("glass", (1, 54), (3, 46), (5, 40), (9, 34))
    p.loud("light", (1, 46), (2, 40), (3, 36))
    p.put("piano", "tune", 1, "1 F#5 1 +4; 2 E5 1; 3 A4 1 -2")
    p.put("piano", "tune", 2, "1 B4 2.8 +1")
    p.put("piano", "tune", 3, "1 F#5 1; 2 E5 1 -1; 3 A4 3 -3")
    p.put("piano", "tune", 5, "1 F#5 1; 2 E5 3 -3")
    p.put("piano", "tune", 7, "1 F#5 5 -2")
    p.put("piano", "bass", 1, "1 E2+B2 2.9 +2")
    p.put("piano", "inner", 1, "2 G3 1.9; 3 B3 0.9 -4")
    p.put("piano", "bass", 2, "1 E3 2.8 -8")
    p.put("piano", "inner", 2, "2 G3 1.9 -4; 3 B3 0.9 -8")
    p.put("piano", "bass", 3, "1 E2+B2 5.8 -4")
    p.put("piano", "inner", 3, "2 G3 4 -6")
    p.put("piano", "bass", 5, "1 E2+B2 5.8 -6")
    p.put("piano", "bass", 7, "1 E3 5 -10")
    lights(p, "1 2.5 B6; 1 3.5 F#7 -4; 2 2.5 E7 -4")
    p.put("strings", "pad", 1, "1 E3 24", attack=0.5, release=2.5)
    p.put("strings", "pad", 1, "1 B3 17", attack=0.5, release=3.5)
    p.put("strings", "pad", 1, "1 G4 6; 1 B4 4", attack=0.4, release=2.5)
    p.put("glass", "pad", 1, "1 F#6 7", attack=0.6, release=3.0)
    p.put("glass", "pad", 3, "3 B5 9", attack=2.0, release=3.0)
    p.pedal(1, 2, 3, 5, 7, 9.5)
    return p


def behind_wiped():
    """Written in seconds from the moment you see the rooms. You play next door's half for it, and the last note does not come."""
    p = Piece("behind you 3", 1, seed=89, beats=11)
    p.tempo((1, 60), (2, 60))
    p.loud("piano", (1, 46), (1.5, 44), (2, 34))
    p.loud("strings", (1, 34), (1.4, 32), (2, 22))
    p.put("piano", "tune", 1, "1.35 A3 1.2 +8; 2.55 B3 1.2 +8; 3.75 F#4 3.2 +9")          # done before the flare at 4 s
    p.put("piano", "tune", 1, "7.3 E4 3.2 +4")                                            # while the yellow goes white
    p.put("piano", "bass", 1, "1.35 E2+B2 5 -8; 7.3 A2+E3 3.4 -8")                        # home would be at 9.0 s
    p.put("strings", "pad", 1, "1 E3 8", attack=0.8, release=1.8)
    p.put("strings", "pad", 1, "1 B3 6", attack=0.8, release=2.4)
    p.pedal((1, 1.3), (1, 7.3), (1, 10.6))
    return p


# ====================================================================== STAY 14: they read you, and 15: the one long note

def confession():
    """One round of the five layers of telling them (its third), so that each file is 18 seconds and not 90."""
    p = excerpt(telling(), 17, 24, "telling them")
    p.tempo((1, 80), (9, 80))
    return p


def step_back():
    """Next door's half the wrong way round: F#, B, A. It fits over any beat of the floor."""
    p = Piece("step back", 2, seed=97)
    p.tempo((1, 78), (1.8, 66), (3, 60))
    p.loud("tine", (1, 62), (3, 50))
    p.put("tine", "friend", 1, "1 F#4 1 +3; 2 B3 1; 3 A3 2.5 -2 @40")
    return p


def one_note():
    """A, and nothing else: the note that waits for D."""
    p = Piece("one note", 4, seed=101)
    p.tempo((1, 60), (5, 60))
    p.loud("strings", (1, 56), (5, 56))
    p.loud("glass", (1, 58), (5, 58))
    for nm in ("A2", "A3", "A4"):
        p.put("strings", "pad", 1, f"1 {nm} 6", attack=2.6, release=2.6)
        p.put("strings", "pad", 3, f"1 {nm} 6", attack=2.6, release=2.6)
    p.put("glass", "pad", 2, "1 A5 6", attack=2.6, release=2.6)
    p.put("glass", "pad", 4, "1 A5 6", attack=2.6, release=2.6)
    return p


# ====================================================================== 2, 5, 9, 12: catch

def catch():
    p = excerpt(next_door(), 1, 20, "next door")
    p.tempo((1, 92), (8, 94), (9.5, 98), (10, 86), (12, 90), (13, 93), (19, 92), (20.5, 87), (21, 90))
    return p


def catch_slow():
    """The same game with nobody in a hurry. Fourteen bars, round and round; the last two share one sentence."""
    p = Piece("catch slow", 14, seed=103)
    p.tempo((1, 58), (8, 59), (9, 61), (12, 58), (14, 56), (15, 58))
    for b in (1, 3, 5, 7, 9, 11, 13):
        p.phrase(b, 2, 0.045)
    p.loud("piano", (1, 46), (6, 48), (9, 53), (11, 50), (13, 45), (15, 46))
    p.loud("tine", (1, 56), (7, 58), (11, 58), (14, 50), (15, 54))
    p.loud("strings", (1, 28), (5, 30), (9, 40), (11, 38), (13, 28), (15, 28))
    P, F = "piano", "tine"
    p.put(P, "tune", 1, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -3")
    p.put(P, "tune", 2, "1 B4 2 +1; 3 C#5 1.9 -3 @50")
    p.put(F, "friend", 3, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(F, "friend", 4, "1 E4 2; 3 D4 0.95 -4 @50")
    p.put(P, "tune", 5, "1 F#5 1 +2; 2 E5 1; 3 A4 1 -2")
    p.put(P, "second", 5, "1 C#5 0.95 -8")
    p.put(P, "tune", 6, "1 B4 2 +2; 3 C#5 1.9 -2 @45")
    p.put(F, "friend", 7, "1 A3 1; 2 B3 1; 3 F#4 1 +3")
    p.put(F, "friend", 8, "1 E4 2; 3 D4 1.9 -4 @50")
    # another key: warmer, and further from home
    p.put(P, "tune", 9, "1 A5 1 +2; 2 G5 1; 3 C5 1 -2")
    p.put(P, "tune", 10, "1 D5 2 +2; 3 E5 1.9 -2 @40")
    p.put(F, "friend", 11, "1 C4 1; 2 D4 1; 3 A4 1 +2")
    p.put(F, "friend", 12, "1 G4 2; 3 F4 0.9 -4 @50")
    # you begin it, and next door finishes it
    p.put(P, "tune", 13, "1 F#5 1; 2 E5 1 -1; 3 A4 1 -3")
    p.put(F, "friend", 14, "1 E4 2; 3 D4 1.8 -5 @60")
    for bar, low, mid, top in ((1, "D3", "A3", "D4"), (2, "G2", "D3", "A3"), (3, "B2", "F#3", "D4"), (4, "E2", "B2", "G3"), (5, "F#2", "C#3", "A3"),
                               (6, "G2", "D3", "A3"), (7, "E2", "B2", "G3"), (8, "A2", "E3", "G3"), (9, "Bb2", "F3", "D4"), (10, "A2", "F3", "C4"),
                               (11, "G2", "D3", "Bb3"), (12, "F2", "D3", "A3"), (13, "E2", "B2", "G3"), (14, "A2", "E3", "G3")):
        p.put(P, "bass", bar, f"1 {low} 2.9 -4")
        p.put(P, "inner", bar, f"1.5 {mid} 2.3 -4; 2 {top} 1.9 -2")
    p.line("strings", 9, "Bb2 A2 G2 F2", attack=1.0, release=1.4)
    p.line("strings", 9, "D4 C4 Bb3 A3", attack=1.0, release=1.6)
    lights(p, "6 2.5 F#6 -26; 9 2.5 D6 -24; 10 2.5 A6 -26")
    p.pedal(*range(1, 16))
    return p


def comes_back():
    """In seconds. A throw that goes much too far, a stop, and it hurries back and lands on D, home, with the whole chord under it."""
    p = Piece("comes back", 1, seed=107, beats=10)
    p.tempo((1, 60), (2, 60))
    p.loud("tine", (1, 56), (1.1, 62), (1.2, 70), (1.3, 58), (1.42, 60), (1.5, 58))
    p.loud("piano", (1, 40), (2, 46))
    p.loud("strings", (1, 34), (2, 38))
    p.loud("glass", (1, 44), (2, 44))
    up = [(0.00, "A3"), (0.29, "B3"), (0.57, "F#4"), (0.84, "A4"), (1.09, "B4"), (1.32, "E5"), (1.53, "F#5"), (1.72, "A5")]
    down = [(3.20, "A5"), (3.35, "F#5"), (3.50, "E5"), (3.66, "B4"), (3.83, "A4"), (4.02, "F#4"), (4.25, "E4"), (4.58, "C#4")]
    for t, nm in up + down:
        p.put("tine", "friend", 1, f"{1 + t:.2f} {nm} 0.35")
    p.put("tine", "friend", 1, "2.92 B5 1.2 +5; 6.00 D4 4 +4")
    p.put("piano", "bass", 1, "2.92 G2+D3 1.25 +2; 4.20 A2+E3 1.75 -2; 6.00 D2+A2 4 +6")
    p.put("piano", "inner", 1, "6.00 D3 4; 6.35 A3 3.6; 6.7 E4 3.2 -3; 7.1 F#4 2.8 -2")
    p.put("strings", "pad", 1, "5.6 D3 2.6; 5.6 A3 2.6; 5.8 F#4 2.4", attack=1.0, release=1.8)
    p.put("glass", "pad", 1, "6.0 A5 2.2", attack=1.0, release=1.8)
    p.pedal((1, 2.9), (1, 4.2), (1, 6.0), (1, 10.5))
    return p


# ====================================================================== 7: mid-word

def forgetting_cue(who):
    """The catch tune losing notes. The hand still goes where they were. Cut it at 8.0 seconds: the next note is due at 8.2."""
    p = Piece("forgetting", 5, seed=109)
    p.tempo((1, 66), (6, 64))
    p.loud("piano", (1, 50), (3, 47), (6, 40))
    p.loud("tine", (1, 60), (3, 56), (6, 46))
    p.loud("strings", (1, 34), (3, 30), (6, 22))
    if who == "next door":
        part, voice, a, b = "tine", "friend", ("A3", "B3", "F#4"), ("E4", "D4")
    else:
        part, voice, a, b = "piano", "tune", ("F#5", "E5", "A4"), ("B4", "C#5")
    p.put(part, voice, 1, f"1 {a[0]} 1; 2 {a[1]} 1; 3 {a[2]} 1 +2")
    p.put(part, voice, 2, f"1 {b[0]} 2; 3 {b[1]} 1 -3 @30")
    p.put(part, voice, 3, f"1 {a[0]} 1 -2; 3 {a[2]} 1")
    p.thud("piano", 3, 2, a[1], -6)
    p.thud("piano", 4, 1, b[0], -10)
    p.put(part, voice, 4, f"3 {b[1]} 1 -8 @60")
    p.put(part, voice, 5, f"1 {a[0]} 2 -8 @90")
    low = (("G2", "D3", "B3"), ("E2", "B2", "B3")) if who == "next door" else (("D3", "A3", "D4"), ("G2", "D3", "B3"))
    for bar in (1, 2, 3):
        a, b, c = low[1 - bar % 2]
        p.put("piano", "bass", bar, f"1 {a} 2.8 {-4 if bar < 3 else -8}")
        p.line("strings", bar, a, attack=0.9, release=1.4)
        if bar < 3:
            p.put("piano", "bass", bar, f"2 {b} 1.8 -10")
            p.line("strings", bar, c, attack=1.0, release=1.2)
    p.pedal(1, 2, 3, 4, 6)
    return p


# ====================================================================== 1: the opening, and the lights

def opening():
    """A bed for the first minute. Four slow breaths, no tune, no D: every note a light can play agrees with every chord."""
    p = Piece("opening", 4, seed=120, beats=8)
    p.tempo((1, 60), (5, 60))
    p.loud("drone", (1, 60), (3, 60), (3.9, 50), (4, 48), (5, 48))
    for bar, chord in enumerate(("A2 E3 B3", "A2 F#3 C#4", "B2 E3 B3", "C#3 E3 A3"), 1):
        for nm, push in zip(chord.split(), (4, -4, -14)):
            p.put("drone", "pad", bar, f"1 {nm} 8 {push}", attack=3.2, release=3.6)
    return p


# your half of the tune, in the two octaves above everything else in the room. No D: home is not yours to play.
LIGHTS = "A4 B4 C#5 E5 F#5 A5 B5 C#6 E6 F#6".split()
YELLOW = (("1_too_far", "E5"), ("2_back", "C#5"))


def light_note(name, part="piano"):
    p = Piece("light note", 1, seed=130, beats=4)
    p.tempo((1, 60), (2, 60))
    p.loud(part, (1, 46 if part == "piano" else 58), (2, 46))
    p.put(part, "tune" if part == "piano" else "friend", 1, f"1 {name} 1.7")
    return p


# ====================================================================== the endings of Part 16
#
# STAY 15 and LEAVE 15 wait for the player, so they are not pieces with a length but moments that can be laid over what is
# already sounding. In both of them next door's half of the tune comes once: whole and warm in STAY, by next door itself, and in
# LEAVE by the piano, in the voice every other light has, further away with every note. Neither ever gets its last note, and there
# is no D in any of these, in any part: D is what next door itself hums while it stands there (sfx.tall, ITS_NOTE).

def lines_going():
    """The game of catch, half a throw each (bars 13 to 16 of it), and less comes back every time. Three notes, two, one, one.
    The hand still goes where they were. Four bars, exactly eight seconds; what is left is the one long note."""
    p = Piece("lines going", 4, seed=137)
    p.tempo((1, 94), (3, 91), (4, 84), (5, 74))
    p.loud("piano", (1, 52), (3, 48), (5, 38))
    p.loud("tine", (1, 62), (3, 58), (4, 50), (5, 44))
    p.loud("strings", (1, 32), (3, 26), (5, 20))
    P, F = "piano", "tine"
    p.put(P, "tune", 1, "1 F#5 0.95 +2; 2 E5 0.95; 3 A4 0.9 -2")
    p.put(F, "friend", 2, "1 A3 1; 3 F#4 1 +3")
    p.thud(P, 2, 2, "B3", -4)
    p.put(P, "tune", 3, "1 B4 1.9 -2")
    p.thud(P, 3, 3, "C#5", -4)
    p.put(F, "friend", 4, "1 E4 2.6 -4 @40")                                # and where it would have come home, not even the hand
    p.put(P, "bass", 1, "1 F#3 0.9 -4; 2 A3 0.8 -14; 3 F#3 0.8 -14")
    p.put(P, "bass", 2, "1 B2 1.6 -8; 3 F#3 0.8 -14")
    p.put(P, "bass", 3, "1 G3 1.6 -10")
    p.put("strings", "pad", 1, "1 F#3 5.6", attack=0.9, release=1.4)
    p.put("strings", "pad", 2, "1 B3 4.8", attack=1.0, release=1.6)
    p.pedal((1, 1), (1, 3.8))
    p.pedal((3, 1), (4, 1))
    return fit(p, p.at(5), 8.0)


GOODBYE = (0.95, 2.35, 3.75, 5.30, 6.95, 8.55)          # its six places, in seconds. In the last one there is nothing


def goodbye():
    """Next door's half, whole, once. In seconds, from the moment it says its name.
    A, B, F#, E, and in the fifth place, which it has left empty for you all through the game, your one note: C#, on the piano. Then D
    would be next. Under it the plainest harmony there is, one low note to each: D/F#, B minor, G, E minor, A. Every one of
    the first four has a D in it, and it is left out, because next door is standing there humming it. In the fifth there is
    none, and by then it has gone."""
    p = Piece("goodbye", 1, seed=139, beats=17)
    p.tempo((1, 60), (2, 60))
    x = lambda t: 1 + (t - 1) / 17                                           # (loudness curves count in bars)
    p.loud("tine", (1, 74), (x(4.7), 84), (x(6.3), 78), (2, 70))
    p.loud("strings", (1, 46), (x(4.7), 58), (x(7.9), 52), (2, 40))
    p.loud("piano", (1, 46), (x(4.7), 52), (x(7.9), 50), (2, 40))
    a, b, c, d, e, _ = (1 + t for t in GOODBYE)
    voice = lambda at, nm, n, push="", late="": f"{at:.2f} {nm} {n} {push} {late}"
    p.put("tine", "friend", 1, "; ".join((voice(a, "A3", 1.5), voice(b, "B3", 1.5), voice(c, "F#4", 1.7, "+5"), voice(d, "E4", 3.4, "-1"))))
    # the strings say it with it, and hold it where a thumb piano cannot
    p.put("strings", "friend", 1, "; ".join((voice(a, "A3", 1.45, "+14"), voice(b, "B3", 1.45, "+16"), voice(c, "F#4", 1.60, "+30"))), attack=0.22, release=0.5)
    p.put("strings", "friend", 1, voice(d, "E4", 3.1, "+18"), attack=0.22, release=2.2)
    p.put("piano", "tune", 1, voice(e, "C#5", 5.0, "+4"))
    for at, low, inner, late in ((a, "F#2", "F#3", 0.70), (b, "B1", "F#3", 0.70), (c, "G2", "B3", 0.78), (d, "E2", "G3", 0.82), (e, "A1", "E3", 0.80)):
        p.put("piano", "bass", 1, f"{at:.2f} {low} {1.4 if at < e else 6.0} -2")
        p.put("piano", "inner", 1, f"{at + late:.2f} {inner} 1.2 -6")
    pad = lambda text, attack, release: p.put("strings", "pad", 1, text, attack=attack, release=release)
    pad("1.00 F#3 3.75", 1.1, 0.9)
    pad("1.00 A3 5.30", 1.1, 1.0)
    pad(f"{b - 0.1:.2f} B2 1.5 -6", 0.7, 0.7)
    pad(f"{c - 0.1:.2f} G2 1.65 -6; {d - 0.1:.2f} E3 1.75 -8", 0.6, 0.8)
    # it thins out: E goes, then G, and the C# last, and then only the long note is there
    pad(f"{c - 0.1:.2f} G3 4.7", 0.7, 1.2)
    pad(f"{d - 0.1:.2f} B3 1.75", 0.7, 1.0)
    pad(f"{e - 0.1:.2f} C#4 3.6", 0.9, 3.0)
    p.pedal((1, a - 0.05), (1, b), (1, c), (1, d), (1, e), (1, 15.5))
    return p


def home():
    """D. Soft, and nothing with it but itself an octave down: next door's thumb piano, the note its two yellow ones were
    on the way to. For the moment the yellow light becomes the word. Not switched on: the owner chooses between this and silence."""
    p = Piece("home", 1, seed=149, beats=6)
    p.tempo((1, 60), (2, 60))
    p.loud("tine", (1, 60), (2, 60))
    p.loud("piano", (1, 40), (2, 40))
    p.loud("strings", (1, 38), (2, 38))
    p.put("tine", "friend", 1, "1 D5 4 -2; 1 D4 4 -6 @25")
    p.put("piano", "bass", 1, "1 D3 4.5 -2 @40")
    p.put("strings", "pad", 1, "1 D4 3.0 +8", attack=0.9, release=2.0)
    p.pedal((1, 1), (1, 6))
    return p


def waits():
    """E, and nothing else. The place in next door's tune where it stops and waits for the two that are missing."""
    p = Piece("one note", 4, seed=151)
    p.tempo((1, 60), (5, 60))
    p.loud("strings", (1, 50), (5, 50))
    p.loud("glass", (1, 50), (5, 50))
    for nm in ("E3", "E4"):
        p.put("strings", "pad", 1, f"1 {nm} 6 {-6 if nm == 'E4' else 0}", attack=2.6, release=2.6)
        p.put("strings", "pad", 3, f"1 {nm} 6 {-6 if nm == 'E4' else 0}", attack=2.6, release=2.6)
    p.put("glass", "pad", 2, "1 E6 6", attack=2.6, release=2.6)
    p.put("glass", "pad", 4, "1 E6 6", attack=2.6, release=2.6)
    return p


AWAY = (12.3, 13.7, 15.1, 16.65)                          # seconds after you press


def behind_yes():
    """In seconds from the moment you ask. Your two notes, F# and A, under its one, at 0.4: that is the whole chord of home, once,
    and it takes both of you. Its note thins out and yours are left without it."""
    p = Piece("behind you yes", 1, seed=157, beats=20)
    p.tempo((1, 60), (2, 60))
    p.loud("piano", (1, 44), (2, 44))
    p.loud("strings", (1, 42), (2, 42))
    p.put("piano", "bass", 1, "1.35 F#2 5 -2")
    p.put("piano", "inner", 1, "1.35 F#3 5 -2 @20; 1.35 A3 5 @45")
    p.put("strings", "pad", 1, "1.15 A3 4.0", attack=0.8, release=2.0)
    p.put("strings", "pad", 1, "1.15 F#3 5.6", attack=0.8, release=2.6)
    p.pedal((1, 1.3), (1, 8.0))
    return p


def behind_away(i):
    """The rooms go, and next door's half goes with them, in the voice every light has: A, B, F#, E. One note at a time, because each
    is a room further off than the last (render_scene.py)."""
    p = Piece("behind you away", 1, seed=163 + i, beats=6)
    p.tempo((1, 60), (2, 60))
    p.loud("piano", (1, 50 - 5 * i), (2, 50 - 5 * i))
    p.put("piano", "tune", 1, f"1 {('A4', 'B4', 'F#5', 'E5')[i]} {(1.5, 1.5, 1.7, 2.6)[i]}")
    p.pedal((1, 1), (1, (2.6, 2.6, 2.8, 4.2)[i]))
    return p
