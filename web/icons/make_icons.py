#!/usr/bin/env python3
"""Regenerate the Tsumiru PWA icons from web/icons/icon-source.jpg.

Run from anywhere: the renderer lives in the pwa-app-icons skill.

House style (see the skill's references/house-icon-style.md): every app icon is
a circular badge with a solid black border ring at the outer edge. The artwork
is a purple square with the black ring drawn inside it, so it is circle-fitted
to the ring (explicit cx/cy/r — the purple background defeats the auto-fit)
at fill 0.94 with the outside filled black, which extends the ring out to the
icon edge (a purple rim there would look border-less next to the other icons).
"""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
RENDERER = (
    "/opt/data/profiles/tool-builder/skills/software-development/"
    "pwa-app-icons/scripts/make_pwa_icons.py"
)

subprocess.run(
    [
        sys.executable, RENDERER, str(HERE / "icon-source.jpg"),
        "--out", str(HERE),
        "--prefix", "Icon", "--version", "v5",
        "--cx", "1023.5", "--cy", "1023.0", "--r", "845",
        "--fill-any", "0.94",
        "--ext-color", "#000000",
        "--no-art",
    ],
    check=True,
)
