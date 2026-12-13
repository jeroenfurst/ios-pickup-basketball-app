"""Genereert het Court Split-appicoon (1024x1024) met Pillow.

De geometrie moet gelijk blijven aan CourtSplit/Design/CourtLogo.swift.
Gebruik: python scripts/make_app_icon.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4
NAVY = (20, 24, 31)
ORANGE = (245, 138, 60)
BLUE = (79, 163, 199)

# Zelfde verhoudingen als BallSeams in CourtLogo.swift (relatief aan de straal).
ARC_OFFSET = 1.35
ARC_RADIUS = 0.9
SEAM_WIDTH = 0.085


def arc_points(cx, cy, r, side):
    d = ARC_OFFSET * r
    ar = ARC_RADIUS * r
    x_int = (d * d + r * r - ar * ar) / (2 * d)
    y_int = math.sqrt(r * r - x_int * x_int)
    half = math.atan2(y_int, d - x_int)
    pts = []
    steps = 64
    for i in range(steps + 1):
        t = -half + 2 * half * i / steps
        x = ar * math.cos(t)
        y = ar * math.sin(t)
        # Middelpunt van de boog ligt buiten de bal; de boog buigt naar het midden.
        if side < 0:
            pts.append((cx - d + x, cy + y))
        else:
            pts.append((cx + d - x, cy + y))
    return pts


def stroke(draw, pts, width):
    draw.line(pts, fill=NAVY, width=width, joint="curve")
    for x, y in (pts[0], pts[-1]):
        draw.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=NAVY)


def main():
    s = SIZE * SCALE
    img = Image.new("RGB", (s, s), NAVY)
    cx = cy = s / 2
    r = s * 0.335

    ball = Image.new("RGB", (s, s), NAVY)
    bd = ImageDraw.Draw(ball)
    bd.rectangle((0, 0, cx, s), fill=ORANGE)
    bd.rectangle((cx, 0, s, s), fill=BLUE)
    w = int(r * SEAM_WIDTH)
    stroke(bd, [(cx, cy - r), (cx, cy + r)], w)
    stroke(bd, [(cx - r, cy), (cx + r, cy)], w)
    stroke(bd, arc_points(cx, cy, r, -1), w)
    stroke(bd, arc_points(cx, cy, r, +1), w)

    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    img.paste(ball, (0, 0), mask)

    out = img.resize((SIZE, SIZE), Image.LANCZOS)
    path = Path(__file__).resolve().parent.parent / "CourtSplit/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    out.save(path)
    print("geschreven:", path)


main()
