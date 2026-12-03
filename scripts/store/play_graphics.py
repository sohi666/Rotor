#!/usr/bin/env python3
"""Google Play listing graphics for Rotor: World Vaults (Play does not take these from the app):
icon.png 512x512 (from assets/icon.png) and featureGraphic.png 1024x500 per language, written to
fastlane/metadata/android/<locale>/images/. Nothing is stretched: art is scaled uniformly and cropped.
  python3 scripts/store/play_graphics.py"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
TITLE = ROOT / "assets/fonts/Limelight-Regular.ttf"
BODY = ROOT / "assets/fonts/JosefinSans[wght].ttf"
IVORY, BRASS_LIGHT = (246, 236, 214), (236, 200, 124)
SUB = {"en-US": "World Vaults", "fr-CA": "Coffres du monde"}


def cover(im, w, h, focus_y=0.5):
    """Scale uniformly to cover w x h, then crop (never stretch)."""
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x = (im.width - w) // 2
    y = int((im.height - h) * focus_y)
    return im.crop((x, y, x + w, y + h))


def font(path, size, weight=None):
    f = ImageFont.truetype(str(path), size)
    if weight:
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
    return f


def feature(locale):
    W, H = 1024, 500
    bg = cover(Image.open(ROOT / "assets/art/montreal_entrance.jpg").convert("RGB"), W, H, 0.45)
    bg = bg.filter(ImageFilter.GaussianBlur(3))
    shade = Image.new("L", (W, H))
    d = ImageDraw.Draw(shade)
    for x in range(W):   # dark on the left (icon) and right (words), lighter in the middle
        d.line((x, 0, x, H), fill=int(150 + 70 * abs(x - W * 0.5) / (W * 0.5)))
    im = Image.composite(Image.new("RGB", (W, H), (10, 6, 3)), bg, shade).convert("RGBA")
    icon = Image.open(ROOT / "assets/icon.png").convert("RGBA").resize((300, 300), Image.LANCZOS)
    m = Image.new("L", (300, 300))
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 299, 299), radius=66, fill=255)
    d = ImageDraw.Draw(im)
    ix, iy = 80, (H - 300) // 2
    glow = Image.new("L", (W, H))
    ImageDraw.Draw(glow).rounded_rectangle((ix - 20, iy - 20, ix + 320, iy + 320), radius=80, fill=120)
    im.paste(Image.new("RGBA", (W, H), (236, 200, 124, 255)), (0, 0), glow.filter(ImageFilter.GaussianBlur(24)))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((ix - 6, iy - 6, ix + 306, iy + 306), radius=72, outline=BRASS_LIGHT, width=6)
    im.paste(icon, (ix, iy), m)
    cx = (ix + 330 + W) // 2
    for text, f, fill, y in (("ROTOR", font(TITLE, 150), BRASS_LIGHT, 135), (SUB[locale], font(BODY, 58, 700), IVORY, 310)):
        tw = d.textlength(text, font=f)
        d.text((cx - tw / 2 + 4, y + 5), text, font=f, fill=(0, 0, 0, 200))
        d.text((cx - tw / 2, y), text, font=f, fill=fill)
    return im.convert("RGB")


if __name__ == "__main__":
    for locale in SUB:
        out = ROOT / "fastlane/metadata/android" / locale / "images"
        out.mkdir(parents=True, exist_ok=True)
        Image.open(ROOT / "assets/icon.png").convert("RGB").resize((512, 512), Image.LANCZOS).save(out / "icon.png", optimize=True)
        feature(locale).save(out / "featureGraphic.png", optimize=True)
        print(out)
