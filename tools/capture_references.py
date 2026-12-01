#!/usr/bin/env python3
"""Capture les 11 scènes du viewer HTML en PNG 820 x 480.

Prérequis : serveur local à la racine du projet.
    python -m http.server 8765 --bind 127.0.0.1

Utilise Edge ou Chrome en mode headless. Écrit docs/renders/reference/*.png.

Usage :
    python tools/capture_references.py
    python tools/capture_references.py --browser "C:/.../msedge.exe" --base-url http://127.0.0.1:8765
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUTPUT_DIR = ROOT / "docs" / "renders" / "reference"
STAGE_SIZE = (820, 480)

BROWSER_CANDIDATES = [
    Path(os.environ.get("PROGRAMFILES(X86)", r"C:\Program Files (x86)"))
    / "Microsoft" / "Edge" / "Application" / "msedge.exe",
    Path(os.environ.get("PROGRAMFILES", r"C:\Program Files"))
    / "Microsoft" / "Edge" / "Application" / "msedge.exe",
    Path(os.environ.get("PROGRAMFILES", r"C:\Program Files"))
    / "Google" / "Chrome" / "Application" / "chrome.exe",
    Path(os.environ.get("LOCALAPPDATA", "")) / "Google" / "Chrome" / "Application" / "chrome.exe",
]


def find_browser(explicit: str | None) -> Path | None:
    if explicit:
        candidate = Path(explicit)
        return candidate if candidate.exists() else None
    for candidate in BROWSER_CANDIDATES:
        if candidate.exists():
            return candidate
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--browser", default=None)
    parser.add_argument("--base-url", default="http://127.0.0.1:8765")
    parser.add_argument("--scene", default="")
    args = parser.parse_args()

    browser = find_browser(args.browser)
    if browser is None:
        print("Navigateur introuvable : passer --browser <chemin/msedge.exe>", file=sys.stderr)
        return 1

    try:
        with urllib.request.urlopen(args.base_url + "/Data/control/index.html", timeout=5):
            pass
    except OSError as error:
        print(f"Serveur local inaccessible ({args.base_url}) : {error}\n"
              "Lancer : python -m http.server 8765 --bind 127.0.0.1", file=sys.stderr)
        return 1

    scenes_data = json.loads((ROOT / "Data" / "scenes.json").read_text(encoding="utf-8"))
    scenes = list(scenes_data["scenes"].keys())
    if args.scene:
        scenes = [scene for scene in scenes if scene == args.scene]

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    failures = 0

    for scene_name in scenes:
        output = OUTPUT_DIR / f"{scene_name}.png"
        url = (f"{args.base_url}/Data/control/index.html"
               f"?render=1&scene={scene_name}")
        if output.exists():
            output.unlink()
        message = ""
        with tempfile.TemporaryDirectory(prefix="gs3-capture-") as profile:
            command = [
                str(browser),
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                "--force-device-scale-factor=1",
                "--user-data-dir=" + profile,
                "--window-size=820,480",
                "--virtual-time-budget=5000",
                f"--screenshot={output}",
                url,
            ]
            try:
                result = subprocess.run(command, capture_output=True, text=True, timeout=30)
                if result.returncode != 0:
                    message = f"code {result.returncode} {result.stderr.strip()[:160]}"
            except subprocess.TimeoutExpired:
                # Edge écrit la capture puis peut rester bloqué : on accepte le
                # fichier s'il est complet et à la bonne taille.
                message = "timeout du processus (capture vérifiée)"

        if not output.exists():
            print(f"{scene_name}: échec ({message or 'aucune capture'})", file=sys.stderr)
            failures += 1
            continue

        with Image.open(output) as image:
            size = image.size
        if size != STAGE_SIZE:
            print(f"{scene_name}: taille {size}, attendu {STAGE_SIZE}", file=sys.stderr)
            failures += 1
            continue
        if message:
            print(f"{scene_name}: note ({message})", file=sys.stderr)
        print(f"{scene_name}: {output.relative_to(ROOT)} ({size[0]}x{size[1]})")

    print(f"\n{len(scenes) - failures}/{len(scenes)} capture(s) valide(s).")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
