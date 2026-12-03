#!/usr/bin/env python3
"""
Rotor 2.0 ad reel (vertical 1080x1920, 30 fps, ~28.6 s) from gameplay clips rendered by the game
(scripts/store/reel_shots.sh), Sohrab's recorded voice, the game's music and sound effects.
Nothing is ever scaled to a different aspect ratio: clips are native 1080x1920, art is 1080x1920.
The music stops with a vault-door hit just before "Free on iPhone and Android", so the end is
voice only.
  python3 scripts/store/reel.py CLIPS_DIR VOICE_WAV OUT.mp4 [--lang en|fr]
Storyboard: project doc rotor/REEL_2.0.md.
"""
import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
TITLE = ROOT / "assets/fonts/Limelight-Regular.ttf"
BODY = ROOT / "assets/fonts/JosefinSans[wght].ttf"
W, H, FPS = 1080, 1920, 30
END = 28.6
MUSIC_STOP = 25.35          # the music ends here, on the vault-door hit
# Levels (Sohrab, Dec 3: effects were too loud for the voice, music should be louder). v1 had music
# 0.55 under a sidechain duck and effects 0.7 with none. Now both glide down around every line.
MUSIC_VOL, FX_VOL = 0.85, 0.35
MUSIC_UNDER_VOICE, FX_UNDER_VOICE = 0.3, 0.3
IVORY, BRASS, BRASS_LIGHT = (246, 236, 214), (201, 151, 58), (236, 200, 124)

# Video: (source clip or "art:<file>" or "end:a|b", clip in, clip out). Cut lengths add up to END.
CUTS = [
    ("hook", 2.40, 4.70),          # 0.0  last turns, burst, coins
    ("finale", 8.50, 11.40, 1.26), # 2.3  Grand Vault: door swings open, the egg rises (x1.26 speed)
    ("art:montreal_entrance.jpg", 0, 1.70),   # 4.6  the bank doors in the snow
    ("cairo", None, 1.0), ("kyoto", None, 1.0), ("prague", None, 1.0),
    ("venice", None, 1.0), ("cusco", None, 1.0),             # 6.3 .. 11.3
    ("safe", None, 2.0),           # 11.3
    ("orrery", None, 1.8),         # 13.3
    ("hall", 0.45, 3.25),          # 15.1  pan past the six treasures
    ("venice", 3.40, 8.50),        # 17.9  big win: last turn, burst, coins, 3 stars
    ("end:a", 0, 2.35),            # 23.0
    ("end:b", 0, END - 25.35),     # 25.35 (music stops) .. END
]

# Voice: (name, start, end in the recording, place at), English recording of Dec 2, 2026.
VOICE_EN = [
    ("four", 0.70, 2.95, 0.15), ("crack", 3.25, 4.20, 2.65), ("six", 5.05, 6.55, 4.75),
    ("cairo", 7.30, 7.98, 6.40), ("kyoto", 8.38, 9.12, 7.40), ("prague", 9.76, 10.32, 8.40),
    ("venice", 10.87, 11.56, 9.40), ("cusco", 12.55, 13.28, 10.40),
    ("safes", 14.22, 15.78, 11.45), ("planets", 16.37, 17.55, 13.45), ("hall", 18.17, 19.44, 15.30),
    ("600", 20.15, 21.50, 18.10), ("lives", 22.05, 22.95, 19.65), ("timers", 23.10, 24.12, 20.75),
    ("ads", 24.20, 25.10, 21.95), ("rotor", 25.65, 26.35, 23.30), ("world", 26.78, 27.95, 24.05),
    ("free", 29.00, 31.20, 25.70),
]

# On-screen captions for people watching muted: (text, from, to, style)
CAPS = {
    "en": [("Four turns. One vault.", 0.15, 2.3, "cap"), ("Can you crack it?", 2.6, 4.6, "cap"),
           ("Six legendary vaults", 4.75, 6.3, "cap"),
           ("Cairo", 6.3, 7.3, "city"), ("Kyoto", 7.3, 8.3, "city"), ("Prague", 8.3, 9.3, "city"),
           ("Venice", 9.3, 10.3, "city"), ("Cusco", 10.3, 11.3, "city"),
           ("Crack safes by feel", 11.4, 13.3, "cap"), ("Line up the planets", 13.4, 15.1, "cap"),
           ("Fill your Treasure Hall", 15.25, 17.9, "cap"), ("600 levels", 18.05, 19.6, "cap"),
           ("No lives · No timers · No ads", 19.6, 23.0, "cap")],
}
END_TEXT = {
    "en": dict(sub="World Vaults", free="Free on iPhone & Android", bio="Link in bio"),
    "fr": dict(sub="Coffres du monde", free="Gratuit sur iPhone et Android", bio="Lien dans la bio"),
}


def font(path, size, weight=None):
    f = ImageFont.truetype(str(path), size)
    if weight:
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
    return f


def centred(d, y, text, f, fill, shadow=5):
    tw = d.textlength(text, font=f)
    x = (W - 140 - tw) / 2 + 70          # centred in the Reels safe width (right 140 px kept clear)
    for dx, dy in ((0, shadow), (shadow // 2, shadow // 2), (-shadow // 2, shadow // 2)):
        d.text((x + dx, y + dy), text, font=f, fill=(0, 0, 0, 180))
    d.text((x, y), text, font=f, fill=fill)


def caption_png(text, style, path):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    size = 128 if style == "city" else 80
    f = font(TITLE, size)
    d = ImageDraw.Draw(im)
    while d.textlength(text, font=f) > W - 220:
        size -= 4
        f = font(TITLE, size)
    top = 250
    band = Image.new("L", (W, H), 0)
    tw = d.textlength(text, font=f)
    cx = (W - 140) / 2 + 70                       # same centre as the text
    ImageDraw.Draw(band).rounded_rectangle((cx - tw / 2 - 70, top - 30, cx + tw / 2 + 70, top + size + 40), radius=40, fill=150)
    band = band.filter(ImageFilter.GaussianBlur(26))
    im.paste(Image.new("RGBA", (W, H), (10, 6, 2, 255)), (0, 0), band)
    centred(d, top, text, f, BRASS_LIGHT if style == "city" else IVORY)
    im.save(path)


def end_png(bg_frame, lang, stage, path):
    t = END_TEXT[lang]
    bg = Image.open(bg_frame).convert("RGB")
    assert bg.size == (W, H), bg.size                       # never rescale a frame to another shape
    bg = bg.filter(ImageFilter.GaussianBlur(22))
    bg = Image.blend(bg, Image.new("RGB", (W, H), (8, 5, 2)), 0.6)
    im = bg.convert("RGBA")
    d = ImageDraw.Draw(im)
    icon = Image.open(ROOT / "assets/icon.png").convert("RGBA").resize((300, 300), Image.LANCZOS)
    m = Image.new("L", icon.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 299, 299), radius=66, fill=255)
    ix = (W - 140 - 300) // 2 + 70
    d.rounded_rectangle((ix - 6, 330 - 6, ix + 306, 330 + 306), radius=72, outline=BRASS_LIGHT, width=6)
    im.paste(icon, (ix, 330), m)
    centred(d, 690, "ROTOR", font(TITLE, 190), BRASS_LIGHT, 8)
    centred(d, 910, t["sub"], font(BODY, 74, 700), IVORY, 4)
    if stage == "b":
        centred(d, 1080, t["free"], font(TITLE, 70 if lang == "en" else 62), BRASS_LIGHT, 5)
        f = font(BODY, 50, 700)
        pills = ["App Store", "Google Play"]
        widths = [d.textlength(p, font=f) + 90 for p in pills]
        gap = 36
        x = (W - 140 - (sum(widths) + gap)) / 2 + 70
        for p, pw in zip(pills, widths):
            d.rounded_rectangle((x, 1220, x + pw, 1320), radius=50, fill=(20, 13, 6, 235), outline=BRASS_LIGHT, width=5)
            d.text((x + 45, 1240), p, font=f, fill=IVORY)
            x += pw + gap
        centred(d, 1400, t["bio"], font(BODY, 48, 600), IVORY, 3)
    im.convert("RGB").save(path)


def duck_expr(lines, floor, lead=0.15, tail=0.25):
    """A volume expression that glides down to `floor` around every voice line and back up after
    it (ffmpeg volume filter, eval=frame), so music and effects never sit on top of a word."""
    w = "+".join(f"clip((t-{t0 - lead:.3f})/{lead},0,1)*clip(({t0 + (b - a) + tail:.3f}-t)/{tail},0,1)"
                 for _, a, b, t0 in lines)
    return f"1-{1 - floor}*min(1,{w})"


def run(args):
    subprocess.run(["ffmpeg", "-v", "error", "-y"] + [str(a) for a in args], check=True)


def build(clips: Path, voice: Path, out: Path, lang: str, starts: dict):
    work = out.parent / f"work_{lang}"
    work.mkdir(parents=True, exist_ok=True)
    enc = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "17", "-pix_fmt", "yuv420p", "-r", str(FPS), "-an"]
    # 1. video cuts, each exactly its length
    t = 0.0
    parts, sfx = [], []          # sfx: (clip, clip_in, length, reel_t)
    for i, cut in enumerate(CUTS):
        src, a, b = cut[:3]
        speed = cut[3] if len(cut) > 3 else 1.0
        if a is None:            # the cut's length is given; where it starts comes from --starts
            a = starts[src]
            b = a + b
        length = round((b - a) / speed, 3)   # length in the reel
        p = work / f"v{i:02d}.mp4"
        if src.startswith("art:"):
            art = ROOT / "assets/art" / src[4:]
            n = int(round(length * FPS))
            run(["-loop", 1, "-i", art, "-vf",
                 f"scale=2160:3840,zoompan=z='1+0.07*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{H}:fps={FPS},setsar=1",
                 "-frames:v", n, *enc, p])
        elif src.startswith("end:"):
            stage = src[4:]
            png = work / f"end_{stage}.png"
            end_png(work / "end_bg.png", lang, stage, png)
            vf = "setsar=1"
            if stage == "b":   # a quick brass flash and a small punch-in as the music stops
                vf = ("zoompan=z='if(lt(on,6),1.06-0.01*on,1)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=1080x1920:fps=30,"
                      "fade=in:st=0:d=0.25:color=0xF0D08A,setsar=1")
            run(["-loop", 1, "-t", length, "-i", png, "-vf", vf, "-t", length, *enc, p])
        else:
            run(["-ss", a, "-t", round(b - a, 3), "-i", clips / f"{src}.avi", "-vf", f"setpts=PTS/{speed},setsar=1",
                 "-t", length, *enc, p])
            sfx.append((src, a, round(b - a, 3), t, speed))
        parts.append(p)
        t += length
    (work / "list.txt").write_text("".join(f"file '{p.name}'\n" for p in parts))
    run(["-f", "concat", "-safe", 0, "-i", work / "list.txt", "-c", "copy", work / "video.mp4"])
    # 2. captions over the video
    caps = CAPS.get(lang, [])
    ins, chain, last = ["-i", work / "video.mp4"], [], "[0:v]"
    for k, (text, a, b, style) in enumerate(caps):
        png = work / f"cap{k:02d}.png"
        caption_png(text, style, png)
        ins += ["-i", png]
        chain.append(f"{last}[{k + 1}:v]overlay=0:0:enable='between(t,{a},{b})'[c{k}]")
        last = f"[c{k}]"
    if chain:
        run([*ins, "-filter_complex", ";".join(chain), "-map", last, *enc, work / "video_caps.mp4"])
    else:
        (work / "video_caps.mp4").write_bytes((work / "video.mp4").read_bytes())
    # 3. audio: voice on top; music under it; the clips' sound effects on one bus that drops well
    #    below the voice whenever it speaks (they must never cover a word); the music stops on the
    #    vault-door hit before the last line. Levels: Sohrab, Dec 3 (effects down, music up).
    ins = ["-i", voice, "-i", ROOT / "assets/music/cairo.ogg", "-i", ROOT / "assets/sfx/safeopen.wav"]
    hit_ms = int((MUSIC_STOP - 0.12) * 1000)
    flt = [f"[1:a]atrim=0:{MUSIC_STOP},volume={MUSIC_VOL},afade=t=in:d=0.3,afade=t=out:st={MUSIC_STOP - 0.35}:d=0.35,apad=whole_dur={END}[mus]",
           f"[mus]volume='{duck_expr(VOICE_EN, MUSIC_UNDER_VOICE)}':eval=frame[duck]",
           f"[2:a]volume=1.0,adelay={hit_ms}|{hit_ms},apad=whole_dur={END}[hit]"]
    fx = []
    for j, (src, a, raw, rt, speed) in enumerate(sfx):
        ins += ["-ss", a, "-t", raw, "-i", clips / f"{src}.avi"]
        ms = int(rt * 1000)
        length = raw / speed
        flt.append(f"[{3 + j}:a]atempo={speed},afade=t=in:d=0.03,afade=t=out:st={max(0, length - 0.06)}:d=0.06,adelay={ms}|{ms}[s{j}]")
        fx.append(f"[s{j}]")
    flt.append("".join(fx) + f"amix=inputs={len(fx)}:normalize=0:duration=longest,apad=whole_dur={END},volume={FX_VOL},"
               f"volume='{duck_expr(VOICE_EN, FX_UNDER_VOICE)}':eval=frame[fxd]")
    flt.append(f"[0:a][duck][hit][fxd]amix=inputs=4:normalize=0:duration=longest,atrim=0:{END},"
               "loudnorm=I=-14:TP=-1.5:LRA=9,alimiter=limit=0.84:level=false[a]")
    run([*ins, "-filter_complex", ";".join(flt), "-map", "[a]", "-ar", "48000", "-ac", "2", work / "audio.wav"])
    # 4. mux
    run(["-i", work / "video_caps.mp4", "-i", work / "audio.wav", "-map", "0:v", "-map", "1:a", "-c:v", "copy",
         "-c:a", "aac", "-b:a", "192k", "-t", END, "-movflags", "+faststart", out])
    return out


def voice_track(recording: Path, segs, out: Path):
    """Clean the recording and place each phrase on its mark."""
    clean = out.with_name("clean.wav")
    run(["-i", recording, "-af", "pan=mono|c0=0.5*c0+0.5*c1,highpass=f=80,afftdn=nr=12:nf=-45,"
         "acompressor=threshold=-24dB:ratio=3:attack=5:release=120:makeup=4,equalizer=f=3500:t=q:w=1.2:g=2.5",
         "-ar", 48000, clean])
    ins, flt = [], []
    for i, (n, a, b, t) in enumerate(segs):
        ins += ["-ss", a, "-t", round(b - a, 3), "-i", clean]
        ms = int(t * 1000)
        flt.append(f"[{i}:a]afade=t=in:d=0.02,afade=t=out:st={round(b - a - 0.04, 3)}:d=0.04,adelay={ms}|{ms}[v{i}]")
    flt.append("".join(f"[v{i}]" for i in range(len(segs))) +
               f"amix=inputs={len(segs)}:normalize=0,apad=whole_dur={END},atrim=0:{END},loudnorm=I=-15:TP=-2:LRA=7[out]")
    run([*ins, "-filter_complex", ";".join(flt), "-map", "[out]", "-ar", 48000, out])
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("clips", type=Path)
    ap.add_argument("recording", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--lang", default="en")
    ap.add_argument("--starts", default="", help="clip=in,clip=in: where each 1-cut clip starts")
    ap.add_argument("--end-bg", type=Path, required=True, help="a native 1080x1920 frame for the end card")
    a = ap.parse_args()
    starts = {k: float(v) for k, v in (p.split("=") for p in a.starts.split(",") if p)}
    work = a.out.parent / f"work_{a.lang}"
    work.mkdir(parents=True, exist_ok=True)
    (work / "end_bg.png").write_bytes(a.end_bg.read_bytes())
    voice = voice_track(a.recording, VOICE_EN, work / "voice.wav")
    print(build(a.clips, voice, a.out, a.lang, starts))
