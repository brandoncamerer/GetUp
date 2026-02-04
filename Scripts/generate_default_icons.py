#!/usr/bin/env python3
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


def _radial_gradient(size: int, inner_rgb: tuple[int, int, int], outer_rgb: tuple[int, int, int]) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cx = cy = (size - 1) / 2
    max_r = math.hypot(cx, cy)

    px = img.load()
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - cx, y - cy) / max_r
            r = min(1.0, max(0.0, r))
            # Slight easing for smoother center glow
            t = r * r
            rr = int(inner_rgb[0] * (1 - t) + outer_rgb[0] * t)
            gg = int(inner_rgb[1] * (1 - t) + outer_rgb[1] * t)
            bb = int(inner_rgb[2] * (1 - t) + outer_rgb[2] * t)
            px[x, y] = (rr, gg, bb, 255)
    return img


def make_icon_png(size: int) -> Image.Image:
    # Background: deep indigo -> teal radial
    bg = _radial_gradient(size, inner_rgb=(34, 211, 238), outer_rgb=(17, 24, 39))

    # Rounded squircle mask
    mask = Image.new("L", (size, size), 0)
    mdraw = ImageDraw.Draw(mask)
    radius = int(size * 0.22)
    mdraw.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)

    # Subtle highlight ring
    ring = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rdraw = ImageDraw.Draw(ring)
    inset = int(size * 0.06)
    rdraw.rounded_rectangle(
        [inset, inset, size - 1 - inset, size - 1 - inset],
        radius=max(1, radius - inset),
        outline=(255, 255, 255, 35),
        width=max(1, int(size * 0.01)),
    )
    bg = Image.alpha_composite(bg, ring)

    # Main glyph: upward arrow + small clock dot
    glyph = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    g = ImageDraw.Draw(glyph)

    # Arrow geometry
    cx = size / 2
    top = size * 0.26
    bottom = size * 0.72
    shaft_w = size * 0.10
    head_w = size * 0.34
    head_h = size * 0.18

    # Shaft
    g.rounded_rectangle(
        [cx - shaft_w / 2, top + head_h * 0.7, cx + shaft_w / 2, bottom],
        radius=int(size * 0.05),
        fill=(255, 255, 255, 230),
    )

    # Head (triangle)
    g.polygon(
        [
            (cx, top),
            (cx - head_w / 2, top + head_h),
            (cx + head_w / 2, top + head_h),
        ],
        fill=(255, 255, 255, 245),
    )

    # Clock dot (accent)
    dot_r = size * 0.045
    dot_x = size * 0.72
    dot_y = size * 0.30
    g.ellipse(
        [dot_x - dot_r, dot_y - dot_r, dot_x + dot_r, dot_y + dot_r],
        fill=(255, 214, 102, 255),
    )

    # Soft drop shadow for glyph
    shadow = glyph.convert("RGBA")
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=size * 0.018))
    shadow = Image.eval(shadow.split()[-1], lambda a: int(a * 0.35))
    shadow_img = Image.new("RGBA", (size, size), (0, 0, 0, 140))
    shadow_img.putalpha(shadow)

    composed = Image.alpha_composite(bg, shadow_img)
    composed = Image.alpha_composite(composed, glyph)

    # Apply squircle mask
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(composed, (0, 0), mask)
    return out


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    assets = root / "Assets"
    desktop_assets = root / "desktop" / "GetUp.Desktop" / "Assets"

    assets.mkdir(parents=True, exist_ok=True)
    desktop_assets.mkdir(parents=True, exist_ok=True)

    # mac source png
    png_path = assets / "icon-1024.png"
    img = make_icon_png(1024)
    img.save(png_path, format="PNG", optimize=True)

    # windows .ico with multiple sizes
    ico_path = desktop_assets / "GetUp.ico"
    ico_base = make_icon_png(256)
    ico_base.save(
        ico_path,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )

    print(f"Created: {png_path}")
    print(f"Created: {ico_path}")


if __name__ == "__main__":
    main()
