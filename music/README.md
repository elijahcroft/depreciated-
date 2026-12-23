# Music for Deprecated

Nothing here is wired into the game. `.gdignore` keeps Godot from importing this folder; to use a file, copy it into the
project (or delete `.gdignore`).

## The idea

One tune in two halves, one for each side of the wall.

    you          F#  E   A   | B  (D)  C#
    next door    A   B   F#  | E  (C#) D

- Next door's half is yours in a mirror: where you step down, it steps up.
- Each half has six places, and the fifth is left empty: one, two, three, four, nothing, six.
- The note missing from each half is the note the other half ends on. Yours stops just short of home, and home is the
  last note of next door's. The tune can only finish if both are there.
- Next door has its own sound, a small warm thumb-piano tone. You are the piano.

## Files

| File | Length | Use |
|---|---|---|
| `us.wav` | 82.3 s, then 1.5 s of silence | STAY ending. Both halves sound together from 61.8 s. Cut at 82.26 s, on the beat where home should land. |
| `us_with_quiet_ending.wav` | 122 s | The same performance, allowed to finish: silence, then the missing note arrives late and small at 84.9 s. Could suit credits. |
| `outside.wav` | 64.2 s, then 1.5 s of silence | LEAVE ending. Your last note is at 57.4 s, then a wait. Cut at 64.17 s. |
| `next_door_loop.wav` | 75 s, loops exactly | The night, catch. |
| `telling_them.wav` | 97 s | The five confessions, with a layer added about every 18 s (0, 18.0, 35.9, 53.8, 71.7). |
| `telling_them_layer1..5_*.wav` | 89.5 s each, loop exactly | The same piece in layers. |
| `forgetting.wav` | 49 s | Retraining. |
| `waking.wav` | 64 s | Opening darkness. `us.wav` begins with the same notes as its first three tries. |

**Using the layers.** Start all five at the same moment, looping, with 2 to 5 silent, and bring one up over about a second and
a half at each confession. They share one eight-bar round of harmony (17.9 s), so any layer can come in at any time, but it
sounds most natural just before a new round. A looping file already contains the ring of its own ending, so fade it in over
half a second the first time it starts.

## For the scenes

`scene/` has short versions made for the scenes of the script, small enough for a browser. `scene/cues.md` says where each one starts and stops.
They come from `score_scene.py` and `render_scene.py` (`python render_scene.py`), with the same instruments.

## Making it again

    python render.py            everything (several minutes)
    python render.py us         one piece: us outside next_door telling forgetting waking
    python check.py             measure the finished files

- `score.py` is the music, as notes. It makes no sound and knows no instrument.
- `instruments.py` is the instruments. Anything with the same `play(notes, pedal, n)` can replace one of them.
- `render.py` sets levels and room, and writes the files.

Only Python and numpy are needed.

## Credit the game must show

Piano: Salamander Grand Piano V3, recorded by Alexander Holm, CC-BY 3.0. The recordings were converted to wav, retuned slightly,
softened, and their ring evened out. See `samples/salamander/CREDIT.txt`. Every other sound is made by the scripts here, except the low drone, which is
made from the same piano recordings.
