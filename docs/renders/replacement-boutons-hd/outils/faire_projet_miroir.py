#!/usr/bin/env python3
"""Crée un projet miroir temporaire pour prévisualiser les boutons sans toucher assets/.

Le projet miroir copie Data/, scripts/, scenes/, project.godot, licenses/ et
.godot/ ; les assets autres que hd_buttons sont liés physiquement (ou copiés si
le système refuse le lien) ; hd_buttons reçoit les 53 PNG et le manifeste du
dossier de staging, plus les .import locaux actuels.

Affiche uniquement le chemin du projet miroir sur la sortie standard, pour
pouvoir l'utiliser ainsi dans Git Bash :

    SHADOW="$(python docs/renders/replacement-boutons-hd/outils/faire_projet_miroir.py)"
"""
from __future__ import annotations

import argparse
import os
import shutil
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
DEFAULT_STAGE = ROOT / "build" / "buttons-hd-plan" / "apres_assets"
DEFAULT_SHADOW = Path(tempfile.gettempdir()) / "gs3-buttons-preview"


def link_or_copy(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    try:
        os.link(src, dst)
    except OSError:
        shutil.copy2(src, dst)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--stage", type=Path, default=DEFAULT_STAGE,
                        help="dossier des 53 PNG + manifest.json de prévisualisation")
    parser.add_argument("--shadow", type=Path, default=DEFAULT_SHADOW,
                        help="dossier du projet miroir (supprimé et recréé)")
    args = parser.parse_args()
    stage = args.stage if args.stage.is_absolute() else ROOT / args.stage
    shadow = args.shadow if args.shadow.is_absolute() else ROOT / args.shadow
    if not (stage / "manifest.json").is_file():
        raise SystemExit(f"ERREUR : manifeste de staging absent : {stage / 'manifest.json'}")
    if stage.resolve() == (ROOT / "assets" / "sprites" / "hd_buttons").resolve():
        raise SystemExit("ERREUR : le staging ne peut pas être assets/sprites/hd_buttons")
    if shadow.exists():
        shutil.rmtree(shadow)
    shadow.mkdir(parents=True)
    for name in ("Data", "scripts", "scenes"):
        shutil.copytree(ROOT / name, shadow / name)
    for name in ("project.godot", "icon.svg", "icon.svg.import"):
        if (ROOT / name).is_file():
            shutil.copy2(ROOT / name, shadow / name)
    if (ROOT / "licenses").is_dir():
        shutil.copytree(ROOT / "licenses", shadow / "licenses")
    for folder in ("audio", "fonts", "icons", "sprites", "vfx"):
        base = ROOT / "assets" / folder
        if not base.exists():
            continue
        for src in base.rglob("*"):
            if not src.is_file():
                continue
            rel = src.relative_to(ROOT)
            if rel.parts[:3] == ("assets", "sprites", "hd_buttons"):
                continue
            link_or_copy(src, shadow / rel)
    source_buttons = ROOT / "assets" / "sprites" / "hd_buttons"
    target_buttons = shadow / "assets" / "sprites" / "hd_buttons"
    target_buttons.mkdir(parents=True, exist_ok=True)
    for src in stage.rglob("*"):
        if src.is_file():
            relative = src.relative_to(stage)
            if not relative.name.endswith((".png", ".json")):
                continue
            dst = target_buttons / relative
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
    for imp in source_buttons.rglob("*.png.import"):
        relative = imp.relative_to(source_buttons)
        dst = target_buttons / relative
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(imp, dst)
    godot_cache = ROOT / ".godot"
    if godot_cache.is_dir():
        shutil.copytree(godot_cache, shadow / ".godot")
    print(shadow.as_posix())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
