#!/usr/bin/env python3
"""
YouTube Shorts for Rotor 2.0, one per wing (1080x1920, about 21 s), cut from real gameplay recorded
with Godot's Movie Maker (scripts/store/shorts.sh) plus the wing's own picture and music:
  A 0-2.5 s     hook: the level's last turn and burst          (gameplay)
  B 2.5-5 s     the wing's entrance picture, slow push-in, name and year
  C 5-15 s      the level played from the start, one line on the wing's twist   (gameplay)
  D 15-17.5 s   the wing's treasure in the Treasure Hall
  E 17.5-21 s   end card: logo, "Free on the App Store and Google Play"
Captions stay inside the Shorts safe area (not in the top 220 px, bottom 320 px, right 140 px).
  python3 scripts/store/shorts.py stills <wing>   -> store-screenshots/shorts/<wing>/still_*.png
  python3 scripts/store/shorts.py video <wing>    -> store-screenshots/shorts/<wing>.mp4
"""
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "store-screenshots" / "shorts"
TITLE = ROOT / "assets/fonts/Limelight-Regular.ttf"
BODY = ROOT / "assets/fonts/JosefinSans[wght].ttf"
W, H = 1080, 1920
IVORY, BRASS_LIGHT, INK = (246, 236, 214), (236, 200, 124), (20, 12, 6)

WINGS = {
    "montreal": dict(name="Montréal", sub="The Art Deco bank vault, 1927", hook="Can you open\nthe bank vault?",
                     twist="Turn the rings until\nevery spoke lines up", level=12, treasure=0),
    "cairo": dict(name="Cairo", sub="The pharaoh's golden gate, 1323 BC", hook="Can you open\nthe pharaoh's vault?",
                  twist="In Cairo the marbles\nroll like sand", level=12, treasure=1),
    "kyoto": dict(name="Kyoto", sub="The lacquered puzzle-box vault, 1868", hook="Can you open\nthe puzzle-box vault?",
                  twist="Linked rings turn\ntogether", level=12, treasure=2),
    "prague": dict(name="Prague", sub="The astronomical clock vault, 1410", hook="Can you open\nthe clockmaker's vault?",
                   twist="Clock marbles move\nafter every turn", level=12, treasure=3),
    "venice": dict(name="Venice", sub="The hall of mirrors vault, 1756", hook="Can you open\nthe vault of mirrors?",
                   twist="Mirror marbles copy\nthe colour across", level=12, treasure=4),
    "cusco": dict(name="Cusco", sub="The temple of the sun vault, 1533", hook="Can you open\nthe sun temple vault?",
                  twist="Sun stones only count\nunder the sun", level=12, treasure=5),
}


def font(path, size, weight=None):
    f = ImageFont.truetype(str(path), size)
    if weight:
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
    return f


def text_block(draw, lines, f, y, color, shadow=6):
    """Centred lines, with a dark soft edge so they read over gameplay. Returns the bottom y."""
    lh = round(f.size * 1.2)
    for t in lines:
        tw = draw.textlength(t, font=f)
        x = (W - 140 - tw) / 2 + 70   # centred in the safe width (right 140 px kept clear)
        for dx, dy in ((0, shadow), (shadow // 2, shadow // 2), (-shadow // 2, shadow // 2)):
            draw.text((x + dx, y + dy), t, font=f, fill=(0, 0, 0, 170))
        draw.text((x, y), t, font=f, fill=color)
        y += lh
    return y


def caption_layer(text, top=300, size=86, color=BRASS_LIGHT):
    """A transparent 1080x1920 layer with a caption in the safe area (below the top 220 px)."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # a soft dark band behind the words
    band = Image.new("L", (W, H), 0)
    lines = text.split("\n")
    bh = round(size * 1.2) * len(lines) + 60
    ImageDraw.Draw(band).rounded_rectangle((40, top - 30, W - 140 - 20, top - 30 + bh), radius=40, fill=120)
    band = band.filter(ImageFilter.GaussianBlur(30))
    im.paste(Image.new("RGBA", (W, H), (0, 0, 0, 255)), (0, 0), band)
    text_block(d, lines, font(TITLE, size), top, color)
    return im


def title_layer(name, sub):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    band = Image.new("L", (W, H), 0)
    ImageDraw.Draw(band).rectangle((0, 1180, W, 1600), fill=170)
    band = band.filter(ImageFilter.GaussianBlur(60))
    im.paste(Image.new("RGBA", (W, H), (0, 0, 0, 255)), (0, 0), band)
    d = ImageDraw.Draw(im)
    y = text_block(d, [name], font(TITLE, 150), 1240, BRASS_LIGHT, 8)
    text_block(d, [sub], font(BODY, 50, 700), y + 10, IVORY, 4)
    return im


def end_card(background: Image.Image):
    bg = background.convert("RGB").resize((W, H)).filter(ImageFilter.GaussianBlur(18))
    bg = Image.blend(bg, Image.new("RGB", (W, H), (10, 6, 3)), 0.55)
    im = bg.convert("RGBA")
    d = ImageDraw.Draw(im)
    y = text_block(d, ["ROTOR"], font(TITLE, 210), 560, BRASS_LIGHT, 10)
    y = text_block(d, ["World Vaults"], font(BODY, 70, 700), y + 10, IVORY, 4)
    y = text_block(d, ["6 vaults · 600 levels", "6 bonus rounds"], font(BODY, 54, 600), y + 70, IVORY, 4)
    # store line in a brass-edged pill
    f = font(BODY, 50, 700)
    t = "Free on the App Store and Google Play"
    tw = d.textlength(t, font=f)
    x0 = (W - 140 - tw) / 2 + 70 - 40
    py = y + 90
    d.rounded_rectangle((x0, py, x0 + tw + 80, py + 100), radius=50, outline=BRASS_LIGHT, width=5, fill=(30, 20, 10, 200))
    d.text((x0 + 40, py + 22), t, font=f, fill=IVORY)
    return im


def stills(wing, frames):
    """frames: dict with 'hook', 'play', 'hall' (gameplay renders) and 'home' for the end card."""
    w = WINGS[wing]
    out = OUT / wing
    out.mkdir(parents=True, exist_ok=True)
    def fit(p):
        return Image.open(p).convert("RGBA").resize((W, H))
    a = fit(frames["hook"]); a.alpha_composite(caption_layer(w["hook"])); a.convert("RGB").save(out / "still_A_hook.png")
    art = Image.open(ROOT / f"assets/art/{wing}_entrance.jpg").convert("RGBA").resize((W, H))
    art.alpha_composite(title_layer(w["name"], w["sub"])); art.convert("RGB").save(out / "still_B_wing.png")
    c = fit(frames["play"]); c.alpha_composite(caption_layer(w["twist"], size=78, color=IVORY)); c.convert("RGB").save(out / "still_C_play.png")
    dd = fit(frames["hall"]); dd.convert("RGB").save(out / "still_D_treasure.png")
    end_card(Image.open(frames["home"])).convert("RGB").save(out / "still_E_end.png")
    return out


def _run(args):
    subprocess.run(["ffmpeg", "-v", "error", "-y"] + [str(x) for x in args], check=True)


def video(wing, play_avi, hall_avi, hook_at, play_from=0.3, play_len=10.0, hall_from=1.0):
    """Cut and mix the Short. hook_at: when the 2.5 s hook clip starts in play_avi (just before
    the last burst)."""
    w = WINGS[wing]
    work = OUT / wing
    work.mkdir(parents=True, exist_ok=True)
    caption_layer(w["hook"]).save(work / "ov_hook.png")
    title_layer(w["name"], w["sub"]).save(work / "ov_title.png")
    caption_layer(w["twist"], size=78, color=IVORY).save(work / "ov_twist.png")
    # the end card over a blurred home screen of the wing (a still from the gameplay clip)
    _run(["-ss", play_from, "-i", play_avi, "-frames:v", 1, work / "bg.png"])
    end_card(Image.open(work / "bg.png")).convert("RGB").save(work / "end.png")
    v = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", "-r", "30", "-an"]
    scale = "scale=1080:1920:flags=lanczos,setsar=1"
    # A hook: the last turn and burst, caption fades in
    _run(["-ss", hook_at, "-t", 2.5, "-i", play_avi, "-loop", 1, "-i", work / "ov_hook.png", "-filter_complex",
          f"[0:v]{scale}[g];[1:v]format=rgba,fade=in:st=0.2:d=0.3:alpha=1[o];[g][o]overlay=0:0:shortest=1", *v, work / "A.mp4"])
    # B the wing's picture: slow push-in, name and year
    art = ROOT / f"assets/art/{wing}_entrance.jpg"
    _run(["-loop", 1, "-t", 2.5, "-i", art, "-loop", 1, "-t", 2.5, "-i", work / "ov_title.png", "-filter_complex",
          "[0:v]scale=2160:3840,zoompan=z='1+0.06*on/75':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=75:s=1080x1920:fps=30[a];"
          "[1:v]format=rgba,fade=in:st=0.3:d=0.4:alpha=1[o];[a][o]overlay=0:0", "-t", 2.5, *v, work / "B.mp4"])
    # C the level from the start, the twist on screen for its first 4 s
    _run(["-ss", play_from, "-t", play_len, "-i", play_avi, "-loop", 1, "-i", work / "ov_twist.png", "-filter_complex",
          f"[0:v]{scale}[g];[1:v]format=rgba,fade=in:st=0.3:d=0.3:alpha=1,fade=out:st=4:d=0.5:alpha=1[o];[g][o]overlay=0:0:shortest=1",
          *v, work / "C.mp4"])
    # D the treasure
    _run(["-ss", hall_from, "-t", 2.5, "-i", hall_avi, "-vf", scale, *v, work / "D.mp4"])
    # E end card
    _run(["-loop", 1, "-t", 3.5, "-i", work / "end.png", "-vf", f"{scale},fade=in:st=0:d=0.4", *v, work / "E.mp4"])
    (work / "list.txt").write_text("".join(f"file '{x}.mp4'\n" for x in "ABCDE"))
    _run(["-f", "concat", "-safe", 0, "-i", work / "list.txt", "-c", "copy", work / "video.mp4"])
    # audio: the wing's music all along, the game's sound effects under the gameplay parts
    music = ROOT / f"assets/music/{wing}.ogg"
    total = 2.5 + 2.5 + play_len + 2.5 + 3.5
    _run(["-i", work / "video.mp4", "-i", music, "-ss", hook_at, "-t", 2.5, "-i", play_avi,
          "-ss", play_from, "-t", play_len, "-i", play_avi, "-filter_complex",
          f"[1:a]atrim=0:{total},volume=0.75,afade=t=in:d=0.4,afade=t=out:st={total - 1.6}:d=1.6[m];"
          "[2:a]volume=1.1[s1];"
          f"[3:a]volume=1.1,adelay=5000|5000[s2];"
          "[m][s1][s2]amix=inputs=3:normalize=0:duration=first,alimiter=limit=0.89:level=false[a]",
          "-map", "0:v", "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-t", total,
          "-movflags", "+faststart", OUT / f"{wing}.mp4"])
    return OUT / f"{wing}.mp4"


if __name__ == "__main__":
    cmd, wing = sys.argv[1], sys.argv[2]
    if cmd == "stills":
        frames = json.loads(sys.argv[3])
        print(stills(wing, frames))
    elif cmd == "video":
        print(video(wing, sys.argv[3], sys.argv[4], float(sys.argv[5])))
