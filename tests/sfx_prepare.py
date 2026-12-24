"""Fetches the music the game uses from music/scene/ into audio/. Run it again whenever the composer has
changed a file, or another file is wanted, and then: --headless --path . --import

    python tests/sfx_prepare.py

Which files, and what is done to them, is read from scripts/sfx.gd:
- MUSIC_LATE: this many seconds of silence in front, so that the file can be started together with the
  rest of its moment and still come in where it should, to the sample.
- MUSIC_ROUND: it loops. Its own first 64 samples come once more at the end (MUSIC_WRAP): the engine looks
  a few samples past the place where a loop closes, and without them there is a click there, every time.
  If there is silence in front, the last hundredth of a second of that is the end of the loop, coming up.
- talk_*: the two small voices, music/render_talk.py. All three ways of speaking.
Nothing in music/ is changed.
"""
import array
import pathlib
import re
import wave

WRAP = 64
HOME = pathlib.Path(__file__).resolve().parent.parent
FROM, TO = HOME / "music" / "scene", HOME / "audio"

code = (HOME / "scripts" / "sfx.gd").read_text(encoding="utf-8")


def const(name, end):
    return re.search(r"const " + name + r" := (.*?)\n?" + end, code, re.S).group(1)


names = lambda text: re.findall(r'"(\w+)"', text)
table = const("MUSIC", r"\n\}")
used = {const(name, "\n").strip('"') for name in ("FIRST_WORD", "STEP_BACK", "HOME")}
for files in re.findall(r'"files": \[(.*?)\]', table, re.S) + re.findall(r'"(?:hold|go)": ("\w+")', table):
    used.update(names(files))
loops = set(names(const("MUSIC_ROUND", r"\]")))
late = {k: float(v) for k, v in re.findall(r'"(\w+)": ([\d.]+)', const("MUSIC_LATE", r"\n\}"))}
places = {p.stem: p for p in [*FROM.glob("*.wav"), *(FROM / "lights").glob("*.wav")]}
used.update(name for name in places if name.startswith(("you_", "talk_")))

TO.mkdir(exist_ok=True)
total = 0
for name in sorted(used):
    with wave.open(str(places[name])) as f:
        params, data = f.getparams(), f.readframes(f.getnframes())
    assert params.sampwidth == 2
    frame = 2 * params.nchannels
    lead = array.array("h", bytes(round(late.get(name, 0.0) * params.framerate) * frame))
    if name in loops:
        if lead:
            rise = params.framerate // 100
            end = array.array("h", data[-rise * frame:])
            for i, v in enumerate(end):
                lead[len(lead) - len(end) + i] = int(v * (i // params.nchannels) / rise)
        data += data[:WRAP * frame]
    with wave.open(str(TO / (name + ".wav")), "wb") as f:
        f.setparams(params)
        f.writeframes(lead.tobytes() + data)
    total += len(lead) * 2 + len(data)
    # sfx.gd cuts these into pieces, so they have to stay as they are: not squeezed
    note = TO / (name + ".wav.import")
    if name.startswith("talk_") and not note.exists():
        note.write_text('[remap]\n\nimporter="wav"\ntype="AudioStreamWAV"\n\n[params]\n\nedit/trim=false\nedit/normalize=false\n'
            "edit/loop_mode=0\ncompress/mode=0\n", encoding="utf-8", newline="\n")
print(f"{len(used)} files, {len(loops)} of them go round: {total / 1e6:.1f} MB")
unused = {p.stem for p in TO.glob("*.wav")} - used
if unused:
    print("in audio/ but not used:", ", ".join(sorted(unused)))
