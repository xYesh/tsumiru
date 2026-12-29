#!/usr/bin/env python3
"""Regenerate the Tsumiru PWA icons from web/icons/icon-source.jpg.

Run from anywhere: the helper script lives in the pwa-app-icons skill.
Badge circle on a white margin + pale lavender square: the auto circle-fit is
fooled by the lavender square, so cx/cy/r are passed explicitly (dark-ring bbox).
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
        "--prefix", "Icon", "--version", "v2",
        "--cx", "1028.0", "--cy", "1016.5", "--r", "861",
        "--fill-any", "0.94",
        "--ext-color", "#EBDEF0",   # lavender sampled from the artwork
        "--no-art",
    ],
    check=True,
)
