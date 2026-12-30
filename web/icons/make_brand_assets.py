#!/usr/bin/env python3
"""Regenerate the in-app brand artwork from web/icons/icon-source.jpg.

make_icons.py renders the PWA/launcher icons (square, black corners, versioned
`Icon-*-v5.png`). This script renders everything that shows the badge *inside*
the app and on the Flutter web boot splash:

  assets/icons/dark_icon.png        in-app badge, transparent corners, 512
  assets/icons/logo_on_light.png    same file (light theme; names kept so Dart
                                    call sites / assets.gen.dart stay valid)
  web/splash/img/{light,dark}-Nx.png  boot splash, N = 1..4 (256..1024)
  assets/icons/launcher/splash_icon.png  native splash source, 1024
  assets/icons/launcher/tsumiru_icon*.png  launch icons, square badge 1024
  assets/icons/launcher/tsumiru_icon_fg.png  adaptive foreground (66% safe zone)
  assets/icons/launcher/tsumiru_icon_bg.png  adaptive background (purple)

The badge is circle-masked to the same 0.94 diameter as the PWA icons so its
black ring stays intact and the corners go transparent (works on light, dark
and coloured backgrounds alike). Same circle params as make_icons.py.

Run: python3 web/icons/make_brand_assets.py   (PIL required)
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parents[2]
ICON_SRC = REPO / "web/icons/icon-source.jpg"
RENDERER = Path(
    "/opt/data/profiles/tool-builder/skills/software-development/"
    "pwa-app-icons/scripts/make_pwa_icons.py"
)
FILL = 0.94  # badge diameter as fraction of the icon width (make_icons.py)
CIRCLE = ["--cx", "1023.5", "--cy", "1023.0", "--r", "845"]

CSS_SPLASH = {256: "1x", 512: "2x", 768: "3x", 1024: "4x"}


def circle_mask(size: int, ss: int = 4) -> Image.Image:
    mask = Image.new("L", (size * ss, size * ss), 0)
    radius = FILL * size * ss / 2.0
    centre = size * ss / 2.0
    ImageDraw.Draw(mask).ellipse(
        (centre - radius, centre - radius, centre + radius, centre + radius),
        fill=255,
    )
    return mask.resize((size, size), Image.LANCZOS)


def main() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(
            [
                sys.executable,
                str(RENDERER),
                str(ICON_SRC),
                "--out", tmp,
                "--prefix", "Badge",
                "--version", "v5",
                "--sizes", "1024",
                "--fill-any", str(FILL),
                "--ext-color", "#000000",
                "--no-art",
                *CIRCLE,
            ],
            check=True,
            stdout=subprocess.DEVNULL,
        )
        square = Image.open(Path(tmp) / "Badge-1024-v5.png").convert("RGB")

    def badge(px: int) -> Image.Image:
        im = square.resize((px, px), Image.LANCZOS).convert("RGBA")
        im.putalpha(circle_mask(px))
        return im

    icons = REPO / "assets/icons"
    launcher = icons / "launcher"
    splash = REPO / "web/splash/img"

    badge(512).save(icons / "dark_icon.png")
    badge(512).save(icons / "logo_on_light.png")

    for px, suffix in CSS_SPLASH.items():
        badge(px).save(splash / f"light-{suffix}.png")
        badge(px).save(splash / f"dark-{suffix}.png")

    badge(1024).save(launcher / "splash_icon.png")
    square.save(launcher / "tsumiru_icon.png")
    square.save(launcher / "tsumiru_icon_rounded.png")
    square.save(launcher / "tsumiru_icon_desktop.png")

    foreground = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    small = badge(676)
    foreground.alpha_composite(small, ((1024 - 676) // 2, (1024 - 676) // 2))
    foreground.save(launcher / "tsumiru_icon_fg.png")
    # purple sampled just inside the ring of the source artwork
    Image.new("RGB", (1024, 1024), (112, 62, 157)).save(
        launcher / "tsumiru_icon_bg.png"
    )
    print("brand assets written: assets/icons, web/splash/img, assets/icons/launcher")


if __name__ == "__main__":
    main()
