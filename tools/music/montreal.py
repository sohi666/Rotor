#!/usr/bin/env python3
"""
Montréal wing music: a 1920s Art Deco swing loop in B-flat, 120 BPM, 16 bars x2 (64 s).
Stride piano, walking upright bass, brushed drums, clarinet lead. Written as MIDI with mido,
played by FluidSynth through FluidR3_GM (MIT), looped seamlessly, saved as OGG.
  python3 tools/music/montreal.py  -> assets/music/montreal.ogg
"""
import random, subprocess, tempfile
from pathlib import Path
import mido

ROOT = Path(__file__).resolve().parents[2]
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
BPM, TPB = 120, 480
random.seed(1927)

NOTE = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
QUAL = {"6": [0, 4, 7, 9], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "dim": [0, 3, 6, 9], "maj": [0, 4, 7, 11]}
# two chords per bar
PROG = [("Bb", "6"), ("Bb", "6"), ("G", "7"), ("G", "7"), ("C", "m7"), ("F", "7"), ("Bb", "6"), ("F", "7"),
        ("Bb", "6"), ("Bb", "6"), ("G", "7"), ("G", "7"), ("C", "m7"), ("F", "7"), ("Bb", "6"), ("Bb", "6"),
        ("Eb", "6"), ("Eb", "6"), ("E", "dim"), ("E", "dim"), ("Bb", "6"), ("G", "7"), ("C", "7"), ("F", "7"),
        ("Bb", "6"), ("G", "7"), ("C", "m7"), ("F", "7"), ("Bb", "6"), ("Eb", "7"), ("Bb", "6"), ("F", "7")]

def chord(i):
    root, q = PROG[i % len(PROG)]
    return NOTE[root], QUAL[q]

BEAT = TPB
HALF = 2 * BEAT
def swing(t):            # eighth-note position -> ticks, 2:1 swing
    beat, off = divmod(t, 2)
    return beat * BEAT + (0 if off == 0 else BEAT * 2 // 3)

events = {k: [] for k in ["piano", "bass", "drums", "lead"]}
def add(track, start, dur, note, vel):
    events[track].append((start, dur, note, vel))

BARS = 32  # 16 bars x 2 passes (two chords per bar -> PROG covers 16 bars)
for half in range(BARS * 2):           # half-bar steps
    start = half * HALF
    root, iv = chord(half)
    # stride piano: bass note on beat 1 (and 3), chord on 2 (and 4)
    add("piano", start, BEAT - 60, 36 + (root + (0 if half % 2 == 0 else 7)) % 12 + (0 if root < 6 else -12) + 12, 78)
    for k in iv[1:]:
        add("piano", start + BEAT, BEAT - 120, 55 + (root + k) % 12, 62)
    # walking bass: root, then approach the next chord
    nroot, _ = chord(half + 1)
    walk = [root, (root + iv[1]) % 12]
    for b, pc in enumerate(walk):
        n = 28 + pc if pc >= 4 else 40 + pc
        add("bass", start + b * BEAT, BEAT - 40, n, 92 if b == 0 else 80)
    # brushed drums: ride swing pattern, pedal hi-hat on 2 and 4, brush swish
    for b in range(2):
        t = start + b * BEAT
        add("drums", t, 60, 51, 70)               # ride
        add("drums", t + BEAT * 2 // 3, 60, 51, 52)
        if b == 1:
            add("drums", t, 60, 44, 64)           # pedal hat on 2/4
        add("drums", t, BEAT, 38, 34 + random.randint(0, 8))  # brush on snare

# clarinet lead: phrases of swung eighths on chord tones with passing notes, rests between
scale = [0, 2, 4, 5, 7, 9, 10]  # Bb mixolydian-ish over the key
for bar in range(BARS):
    if bar % 4 == 3:
        continue                      # breathe every 4th bar
    root, iv = chord(bar * 2)
    tones = sorted({(NOTE["Bb"] * 0 + root + k) % 12 for k in iv})
    t8 = 0
    while t8 < 8:
        if random.random() < 0.18:
            t8 += 1
            continue
        pc = random.choice(tones) if t8 % 2 == 0 else (random.choice(tones) + random.choice([-1, 1, 2])) % 12
        note = 70 + (pc - 10) % 12
        length = random.choice([1, 1, 2, 2, 3])
        s = bar * 4 * BEAT + swing(t8)
        e = bar * 4 * BEAT + swing(min(8, t8 + length))
        add("lead", s, max(80, e - s - 30), note, 70 + random.randint(0, 14))
        t8 += length

PROGRAMS = {"piano": (0, 0, 0), "bass": (1, 32, 0), "lead": (2, 71, 0), "drums": (9, 40, 128)}
VOL = {"piano": 96, "bass": 110, "lead": 84, "drums": 88}
mid = mido.MidiFile(ticks_per_beat=TPB)
meta = mido.MidiTrack()
meta.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(BPM)))
mid.tracks.append(meta)
total = BARS * 4 * BEAT
for name, evs in events.items():
    ch, prog, bank = PROGRAMS[name]
    tr = mido.MidiTrack()
    if bank:
        tr.append(mido.Message("control_change", channel=ch, control=0, value=bank // 128 if bank < 128 else 1, time=0))
    tr.append(mido.Message("program_change", channel=ch, program=prog, time=0))
    tr.append(mido.Message("control_change", channel=ch, control=7, value=VOL[name], time=0))
    tr.append(mido.Message("control_change", channel=ch, control=91, value=40, time=0))
    tr.append(mido.Message("control_change", channel=ch, control=93, value=0, time=0))
    msgs = []
    # render two loops so the reverb tail of loop 1 can be folded into the start
    for rep in range(2):
        for s, d, n, v in evs:
            msgs.append((s + rep * total, "on", n, v))
            msgs.append((s + rep * total + d, "off", n, 0))
    msgs.sort(key=lambda m: (m[0], m[1] == "on"))
    now = 0
    for t, kind, n, v in msgs:
        tr.append(mido.Message("note_on" if kind == "on" else "note_off", channel=ch, note=max(0, min(127, n)), velocity=v, time=t - now))
        now = t
    mid.tracks.append(tr)

with tempfile.TemporaryDirectory() as td:
    mp = Path(td) / "m.mid"
    wav = Path(td) / "m.wav"
    mid.save(mp)
    subprocess.run(["fluidsynth", "-ni", "-g", "0.7", "-r", "44100", "-F", str(wav), SF2, str(mp)], check=True, capture_output=True)
    secs = total / TPB * 60 / BPM
    out = ROOT / "assets/music/montreal.ogg"
    # take the second pass (its start already carries the first pass's reverb tail): seamless loop
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-ss", f"{secs:.4f}", "-t", f"{secs:.4f}",
                    "-af", "loudnorm=I=-17:TP=-2:LRA=9", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "4", str(out)], check=True)
    print("wrote", out, f"{secs:.1f}s")
