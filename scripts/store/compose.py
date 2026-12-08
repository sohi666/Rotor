#!/usr/bin/env python3
"""
Captioned store screenshots for Rotor 2.0 from the raw captures (scripts/store/shots.sh), at the
exact sizes the stores take, where fastlane uploads them from:
  iPhone 6.9"  1320x2868 -> fastlane/screenshots/<locale>/iphone69-NN-name.png   (App Store)
  iPad 13"     2064x2752 -> fastlane/screenshots/<locale>/ipad13-NN-name.png     (App Store)
  Android      1242x2208 -> fastlane/metadata/android/<locale>/images/phoneScreenshots/N.png (Play)
Same layout as 1.0's (caption over a framed screen), in 2.0's Art Deco colours and title font.
Run: python3 scripts/store/compose.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "store-screenshots" / "raw"
FONT = ROOT / "assets/fonts/Limelight-Regular.ttf"

TOP, BOTTOM = (46, 26, 16), (12, 8, 6)          # dark walnut to near black
IVORY, BRASS, BRASS_LIGHT = (246, 236, 214), (201, 151, 58), (232, 196, 120)

# Store order: the first three are what most people see in search results.
SHOTS = [  # 8 at most: Play's limit (2.1.1, Dec 7: the story shows in 02 and 07)
    ("01-vault", "Can you open\nthe vault?", "Saurez-vous\nouvrir le coffre ?"),  # the Shorts' hook (Grow, Dec 7)
    ("02-story", "Follow Lucie\nand Tic", "Suivez Lucie\net Tic"),
    ("03-wings", "Six legendary vaults\naround the world", "Six coffres légendaires\nautour du monde"),
    ("04-twists", "Every vault has\nits own twist", "Chaque coffre a\nson propre secret"),
    ("05-safe", "Crack safes\nby feel", "Ouvrez des coffres-forts\nau toucher"),
    ("06-hall", "Fill your\nTreasure Hall", "Remplissez votre\nsalle des trésors"),
    ("07-notebook", "Find every page of\nGrandpa's notebook", "Trouvez chaque page\ndu carnet de grand-papa"),
    ("08-daily", "A new lock\nevery day", "Une nouvelle serrure\nchaque jour"),
]

# canvas size, screen width, caption font size, caption top margin, bottom margin
LAYOUT = {
    "iphone69": dict(size=(1320, 2868), screen_w=1080, font=96, top=170, bottom=70),
    "ipad13": dict(size=(2064, 2752), screen_w=1640, font=108, top=150, bottom=80),
    "android": dict(size=(1242, 2208), screen_w=960, font=80, top=110, bottom=60),
}


def background(size):
    w, h = size
    grad = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        grad.putpixel((0, y), tuple(round(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)))
    img = grad.resize((w, h))
    glow = Image.new("L", size, 0)
    ImageDraw.Draw(glow).ellipse((w * 0.05, h * 0.28, w * 0.95, h * 0.85), fill=80)
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.12))
    img.paste(Image.new("RGB", size, BRASS), (0, 0), glow)
    # thin Art Deco rule under the caption area
    d = ImageDraw.Draw(img)
    return img


def rounded(im, radius):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.size[0] - 1, im.size[1] - 1), radius=radius, fill=255)
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, 0), mask)
    return out, mask


def compose(raw_path, caption, device):
    L = LAYOUT[device]
    W, H = L["size"]
    canvas = background((W, H)).convert("RGBA")
    raw = Image.open(raw_path).convert("RGB")
    sw = L["screen_w"]
    sh = round(raw.height * sw / raw.width)
    screen = raw.resize((sw, sh), Image.LANCZOS)
    radius = round(sw * 0.06)
    screen, mask = rounded(screen, radius)
    x = (W - sw) // 2
    y = H - sh - L["bottom"]
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sm = Image.new("L", (W, H), 0)
    sm.paste(mask, (x, y + round(sw * 0.02)))
    sm = sm.filter(ImageFilter.GaussianBlur(sw * 0.03))
    shadow.putalpha(sm.point(lambda v: v * 0.6))
    canvas = Image.alpha_composite(canvas, shadow)
    canvas.alpha_composite(screen, (x, y))
    ImageDraw.Draw(canvas).rounded_rectangle((x - 4, y - 4, x + sw + 3, y + sh + 3), radius=radius + 4, outline=BRASS_LIGHT, width=max(4, sw // 260))
    size = L["font"]
    draw = ImageDraw.Draw(canvas)
    while True:
        font = ImageFont.truetype(str(FONT), size)
        lines = caption.split("\n")
        widths = [draw.textlength(t, font=font) for t in lines]
        lh = round(size * 1.2)
        block = lh * len(lines)
        if max(widths) <= W * 0.9 and L["top"] + block <= y - size * 0.6:
            break
        size -= 2
    ty = L["top"] + max(0, (y - size * 0.6 - L["top"] - block) // 2)
    for t, tw in zip(lines, widths):
        draw.text(((W - tw) / 2 + 3, ty + 4), t, font=font, fill=(0, 0, 0))   # soft drop
        draw.text(((W - tw) / 2, ty), t, font=font, fill=BRASS_LIGHT)
        ty += lh
    return canvas.convert("RGB")


def main():
    shots_dir = ROOT / "fastlane" / "screenshots"
    for locale in ("fr-CA", "en-US"):
        ios = shots_dir / locale
        ios.mkdir(parents=True, exist_ok=True)
        for old in ios.glob("*.png"):
            old.unlink()
        play = ROOT / "fastlane" / "metadata" / "android" / locale / "images" / "phoneScreenshots"
        play.mkdir(parents=True, exist_ok=True)
        for old in play.glob("*.png"):
            old.unlink()
        for i, (name, en, fr) in enumerate(SHOTS, start=1):
            caption = fr if locale == "fr-CA" else en
            for device in ("iphone69", "ipad13"):
                img = compose(RAW / device / locale / f"{name}.png", caption, device)
                assert img.size == LAYOUT[device]["size"]
                img.save(ios / f"{device}-{i:02d}-{name[3:]}.png", optimize=True)
            img = compose(RAW / "android" / locale / f"{name}.png", caption, "android")
            img.save(play / f"{i}.png", optimize=True)
        print(locale, "done")


if __name__ == "__main__":
    main()
