# Music for the scenes

Follows `story/SCRIPT_V2_DRAFT.md`. All files are already balanced against each other: play them at the same volume.
Everything is 16-bit wav, 22 050 Hz and mono, except the two versions of `first word` and `behind you 1` (stereo) and the
single notes in `lights/` (32 000 Hz, mono). Together 27.7 MB. The 10-second `first word` is the one in use.

**The idea.** Your half of the tune is F# E A B, a gap, C#. Next door's half is A B F# E, a gap, D. D is home, and only next
door has it. The game's own note for next door (`ITS_NOTE`, 587.3 Hz) is that same D.

## Three things to change in the game's sounds first

1. **The light sound.** `_light()` picks G A B D E at random. D gives home away and G rubs against F#. Let it play the same note as the
   piano, an octave higher, or E when there is no piano note.
2. **The room hum.** The `hum` layers sound F and C, which will sound sour against all of this, most of all in the quiet
   opening. At pitch 0.63 they become A and E, the same notes as `swell`, and fit everything here. The simple way
   out is to turn them down about 12 dB while music plays.
3. **Next door's note** must not sound in STAY 16 after the music stops. That missing note is the point.

## Cues

"Starts" is the moment to start the file. The first note is always 0.05 s into it. A cut means: stop the player in that frame, no fade.

| File | Scene | Length | Starts | Must end | Loops |
|---|---|---|---|---|---|
| `01_opening_loop` | chapter 1, the dark | 32.00 s | with the first light, faded in over 4 s | fade 3 s when the room draws itself (`swell`) | yes |
| `02_catch_loop` | 2 Catch | 39.00 s | when the first light rolls out | fade 1.5 s when the low hum starts at the fifth throw. `are you there` / `yes` have no music | yes |
| `05_12_catch_slow_loop` | 5 Good night | 42.63 s | when the light comes to rest, **20.0 s before the cut** if the timing allows: the cut then falls inside next door's phrase | **cut** with the white, on `so f` | yes |
| `05_12_catch_slow_loop` | 12 The last evening | 42.63 s | with the first throw | **cut** while the light is still rolling | yes |
| `07_forgetting_next_door` | 7, you said LAB 1 or nothing | 13 s | at 3.5 s in the script's table | **cut** at 11.5 s, which is 8.0 s into the file. The next note would be at 8.2 | no |
| `07_forgetting_you` | 7, you said LAB 2 | 13 s | at 6 s in the script's table | **cut** at 14 s, which is 8.0 s into the file | no |
| `09_it_comes_back` | 9, both versions | 10 s | the moment it throws, or the wall clears | rings out. Start `02_catch_loop` 7.6 s after it | no |
| `stay_14_layer1` to `5` | STAY 14 | 17.90 s each | all five in the same frame, see below | **cut** when you press 1 on `Us.` | yes |
| `stay_14_step_back` | STAY 14 | 5 s | each time next door steps back | rings out | no |
| `stay_15_one_note_loop` | STAY 15 | 12.00 s | the same frame as that cut | **cut** when the last letter goes. It goes on under the next two | yes |
| `stay_15_lines_going` | STAY 15 | 11.5 s, the notes 8.0 | with the first of the six lines that goes, over the one long note | rings out | no |
| `stay_15_goodbye` | STAY 15 | 16 s | with `next door`, over the one long note, at half of it (-12 dB) until 8.5 s | **cut** at any moment, or it thins out by itself | no |
| `stay_16_first_word_10s` | STAY 16 First word | 10.25 s | at 2.25 s | stops by itself at 12.0 s; the rest of the file is silence | no |
| `stay_16_first_word_25s` | not in use: the same, if the moment should be longer one day | 25.55 s | at 2.25 s | stops by itself 25.05 s after it starts | no |
| `leave_14_walk_1_next_door` and `_2_steps` | LEAVE 14 Go | 42.14 s each | both in the same frame, after `good`, as `Reading lab 1.` comes up. See below | **cut** both the moment you step over the edge. Any moment will do | yes |
| `leave_15_behind_you_1_opening` | LEAVE 15 | 14.89 s | at 1.45 s | rings out under part 2 | no |
| `leave_15_behind_you_2_thinning` | LEAVE 15 | 25 s | 8.89 s after part 1 starts | fade 1 s from the moment you see the rooms (T), wherever it is. If nobody turns, it ends in silence by itself | no |
| `leave_15_one_note_loop` | LEAVE 15 | 12.00 s | at T, up over 1 s | fade 1 s when you press 3 | yes |
| `leave_15_behind_you_3_yes` | LEAVE 15 | 20 s | when you press 3 the first time | ends in nothing | no |
| `stay_16_home` | STAY 16, **off** | 6 s | when the yellow light becomes `us` | rings out | no |
| `leave_15_behind_you_3_wiped` | not in use since Part 16 | 11.05 s | at T | ends in nothing at T+11 | no |

**9.** The small light should move with the file: thrown at 0, too far and stopped at 1.9 s, starts back at 3.2, lands at 5.0 on D,
with the whole home chord under it.

**STAY 15.** `lines_going`: the game of catch from the morning after, half a throw each, and each time less comes back. Three notes, two, one, one.
`goodbye`: next door's half, whole, once, A B F# E, in its own two instruments. In the place it has left empty for you all through the game
you play your one note, C#. Then D would be next. Under its half each chord has a D in it, and it is left out.

**LEAVE 15.** If T comes before part 2 has started, skip part 2. Part 2 has no D in it, so next door's note from behind you is the only
one. At T there is one held E, for as long as you wait. In `3_yes` the whole home chord sounds once, without its D, under next door's
own note, which is that D. Then nothing under `I like the tests.` From second 12 you play next door's half for it, one note at a
time, A B F# E, each further away than the one before. The last two places stay empty.

## STAY 14: which layer when

There are three things to say out loud and then the word, so five layers fit exactly. Keep all five running from the start and
only change their volume.

| Moment | What is heard |
|---|---|
| Their reading begins | 1, the floor. Fade in over half a second |
| A box opens, their light lifts, the wall closes | everything but 1 fades out over 1.5 s |
| You hide it, or wait, and next door steps back | 1 alone, and `step_back` once: the start of its phrase the wrong way round. It fits at any moment |
| You press 1 the first time | 1 and 2, your voice. Up in 0.3 s, together with their light |
| The second time | 1, 2 and 3, the strings. In the middle of the round they play next door's half |
| The third time | 1 to 4, running |
| Next door goes on after `i have not gone yet` | 1 to 5, the sky, over 1.5 s |
| The last box | 1 alone again |
| You press 1 on `Us.` | everything stops, and `stay_15_one_note_loop` is all there is. It is an A, so next door's note can land above it |

## LEAVE 14: the walk

Next door says its half of the tune, four times in a round. After each time there are two bars where you would answer, and there are
only your steps, one to a beat. The level is even all the way, so nothing is lost wherever it is cut.

- **Distance.** Turn `1_next_door` down as you walk: 0 dB where you start, about -10 dB at the edge. Leave `2_steps` alone. The echo
  of next door is in the steps file, so next door gets further away and not only quieter. If you walk back, turn it up again.
- **If you stop,** let it go round.
- **Its three lines out loud** sit best in the gaps, when the tune is not playing: 5.3 to 10.5, 15.8 to 21.1, 26.3 to 31.6 and 36.9 to
  42.1 s into the round. If a line is due and it is not in a gap, it can wait for the next one, which is never more than 5.3 s away.
- The game's own note for next door (D) fits every bar.

## Lights

`lights/you_*.wav`: your five notes in two octaves (`Cs` is C#, `Fs` is F#), 2.8 s each. There is no D.
`lights/next_door_yellow_*.wav`: two notes of next door's thumb piano, for the yellow light in STAY 16.

**In chapter 1**, so that it sounds like somebody finding the tune:

- Not every light plays. After a note, lights within the next 0.5 s are silent.
- Take the notes in this order. The player decides when, never which. `|` is a breath: wait until 1.5 s after the last note.
  `.` is the gap in the tune: wait 1 s instead of 0.5.

First, trying:

    F#5 | F#5 E5 | F#5 E5 A4 | F#5 E5 A4 B4 |

Then this, round and round. The whole half comes by twice in it:

    E5 F#5 E5 B4 | A4 B4 E5 C#5 | F#5 E5 A4 B4 . C#5 | E5 F#5 A5 F#5 | B5 A5 E5 F#5 C#5 |
    E5 B4 A4 C#5 B4 | F#6 E6 A5 B5 . C#6 | B5 A5 F#5 E5 C#5 |

- If nobody looks round for 4 seconds, the next light goes back to the last `|`.
- Vary the volume by 2 dB up or down. Never change the pitch.
- **All five notes may ring together**, in any octave: no two of them are a semitone apart. At most four at once; a fifth fades out the oldest in
  0.2 s.

**In the endings** the lights are faster and the harmony moves, so the time decides which notes are allowed. Play them 6 dB softer than in
chapter 1, at most one every 0.3 s, moving to a near note each time. Seconds count from the start of the music file.

| STAY 16, 10 s | Notes | STAY 16, 25 s | Notes | LEAVE 15 | Notes |
|---|---|---|---|---|---|
| 0 | none: the music's first note is that light | 0 | none, the same | 0 to 3.2 | F# E A B |
| 0.5 to 2.6 | F# E A | 0.5 to 2.7 | F# E A | 3.2 to 8.9 | E A |
| 2.6 to 4.2 | F# E A B C# | 2.7 to 7.0 | F# E A B C# | part 2, before you turn | F# E A B, very few |
| 4.2 to 6.4 | F# E A B | 7.0 to 9.5 | F# E A B | from T on | none |
| 6.4 to 8.6 | E B | 9.5 to 12.5 | E A | | |
| **8.6 to the stop** | **none** | 12.5 to 14.2 | E | | |
| | | 14.2 to 15.6 | E A | | |
| | | 15.6 to 18.1 | E A B | | |
| | | 18.1 to 21.7 | F# E A B | | |
| | | 21.7 to 23.9 | E B | | |
| | | **23.9 to the stop** | **none** | | |

- At the stop, cut every light note that is still ringing, in the same frame as the music (9.75 s or 25.05 s into the file).
- **The yellow light:** `1_too_far_E5` at 7.75 s into the 10-second file (23.08 s into the long one) and `2_back_Cs5` at 8.7 s
  (24.03 s). Those are next door's own two notes in the tune, so the light is seen to be what plays them.

The written bells in both endings have been taken out to make room for the lights, except in the last two beats of STAY and the second
half of LEAVE part 1. The opening bed fits all five notes all the way through.
