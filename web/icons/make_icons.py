#!/usr/bin/env python3
"""Regenerate the Tsumiru PWA icons from web/icons/icon-source.jpg.

Run from anywhere: the renderer lives in the pwa-app-icons skill.
The art is a full-bleed purple square with a black ring around the badge, so
it is used whole (--full-bleed): no circle fit, no outside fill — the ring and
the corner sparkles stay exactly where they were drawn.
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
        "--prefix", "Icon", "--version", "v4",
        "--full-bleed",
    ],
    check=True,
)
