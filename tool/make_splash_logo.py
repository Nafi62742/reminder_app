"""Builds the splash screen's pictures from the app icon (needs Pillow).

    python3 tool/make_splash_logo.py
    dart run flutter_native_splash:create

splash_mark.png       the bell and check, white on transparent (watermark)
splash_logo.png       the mark in blue on a white disc, 768 px = 192 dp
splash_android12.png  the same disc with the free margin Android 12 needs
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ICONS = Path(__file__).resolve().parent.parent / "assets" / "icon"
BLUE = (12, 64, 163)  # SplashColors.launch
DISC = (243, 245, 247)  # SplashColors.logoBack
S = 1024


def bell(icon):
    """The icon's bell: its pixels are the light ones without much color."""
    r, _, b = icon.split()[:3]
    mask = r.point(lambda v: 255 if v > 165 else 0)
    # Only the bell; not the corners outside the tile, nor the badge.
    keep = Image.new("L", icon.size, 0)
    ImageDraw.Draw(keep).rectangle((200, 160, 760, 860), fill=255)
    mask = ImageChops.multiply(mask, keep)
    ImageDraw.Draw(mask).ellipse((590, 573, 850, 833), fill=0)
    # Smooths the edge.
    return mask.filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(1.5))


def badge():
    big = Image.new("L", (S * 4, S * 4), 0)
    d = ImageDraw.Draw(big)
    d.ellipse([v * 4 for v in (610, 593, 830, 813)], fill=255)
    points = [(672, 700), (709, 740), (776, 668)]
    d.line([(x * 4, y * 4) for x, y in points], fill=0, width=26 * 4, joint="curve")
    for x, y in (points[0], points[-1]):
        d.ellipse([v * 4 for v in (x - 13, y - 13, x + 13, y + 13)], fill=0)
    return big.resize((S, S), Image.LANCZOS)


def main():
    icon = Image.open(ICONS / "app_icon.png").convert("RGB")
    mask = ImageChops.lighter(bell(icon), badge())
    box = mask.getbbox()
    art = mask.crop(box)

    side = max(art.size)
    square = Image.new("L", (side, side), 0)
    square.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
    square = square.resize((768, 768), Image.LANCZOS)
    mark = Image.new("RGBA", square.size, (255, 255, 255, 0))
    mark.putalpha(square)
    mark.save(ICONS / "splash_mark.png", optimize=True)

    disc = Image.new("L", (3072, 3072), 0)
    ImageDraw.Draw(disc).ellipse((0, 0, 3071, 3071), fill=255)
    logo = Image.new("RGBA", (768, 768), DISC + (0,))
    logo.putalpha(disc.resize((768, 768), Image.LANCZOS))
    small = square.resize((430, 430), Image.LANCZOS)
    logo.paste(Image.new("RGBA", small.size, BLUE + (255,)), (169, 169), small)
    logo.save(ICONS / "splash_logo.png", optimize=True)

    padded = Image.new("RGBA", (1152, 1152), DISC + (0,))
    padded.paste(logo, (192, 192))
    padded.save(ICONS / "splash_android12.png", optimize=True)


main()
