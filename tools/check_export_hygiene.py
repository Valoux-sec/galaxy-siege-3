#!/usr/bin/env python3
"""Contrôle d'hygiène des exports et de la provenance des ressources.

Usage : python tools/check_export_hygiene.py

Vérifie que les 5 presets d'export :
- excluent les dossiers d'étude apk-work/, apk2-work/, space-arena-assets/
  ainsi que docs/, tools/, android/, build/, les APK/EXE sources et les
  fichiers web de développement ;
- incluent LICENSE, THIRD_PARTY_NOTICES.md, licenses/*, la licence OFL et le
  manifeste du kit de calques des tourelles 60/61/62 (JSON non ressource) ;
- gardent des cibles d'export distinctes, les icônes originales et le même
  identifiant Android pour les trois presets Android.

Signale aussi les ressources commerciales encore embarquées dans assets/
(elles restent soumises aux droits de leurs auteurs), les archives et clés
suivies dans Git, et l'historique Git qui les conserve. Le script ne modifie
rien. Avec --strict, la présence d'archives commerciales suivies ou de
ressources commerciales dans l'arbre fait échouer le contrôle (à utiliser
avant toute publication du dépôt).
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED_EXCLUDES = (
    "apk-work/*",
    "apk2-work/*",
    "space-arena-assets/*",
    "docs/*",
    "tools/*",
    "android/*",
    "build/*",
    "galaxy-siege-3.apk",
    "GalaxySiege3.exe",
    "game.js",
    "index.html",
    "styles.css",
)
REQUIRED_INCLUDES = (
    "LICENSE",
    "THIRD_PARTY_NOTICES.md",
    "licenses/*",
    "assets/fonts/OFL-DaysOne.txt",
    "assets/sprites/turrets/manifest.json",
)
COMMERCIAL_DIRS = ("apk-work", "apk2-work", "space-arena-assets")
EXPECTED_TARGETS = {
    0: "./build/windows/GalaxySiege3.exe",
    1: "./build/android/GalaxySiegeReborn-0.10.0.apk",
    2: "./build/android/GalaxySiegeReborn-0.10.0.aab",
    3: "./GalaxySiege3.exe",
    4: "./build/android/GalaxySiegeReborn-0.10.0-release.aab",
}


def parse_presets(text: str) -> dict[int, str]:
    presets: dict[int, str] = {}
    current: int | None = None
    chunks: list[str] = []
    for line in text.splitlines():
        match = re.match(r"^\[preset\.(\d+)\]\s*$", line)
        if match:
            if current is not None:
                presets[current] = "\n".join(chunks)
            current = int(match.group(1))
            chunks = [line]
        elif line.startswith("[") and not line.startswith("[preset."):
            if current is not None:
                presets[current] = "\n".join(chunks)
                current = None
                chunks = []
        elif current is not None:
            chunks.append(line)
    if current is not None:
        presets[current] = "\n".join(chunks)
    return presets


def filter_set(block: str, key: str) -> set[str]:
    match = re.search(rf'^{key}="([^"]*)"', block, flags=re.MULTILINE)
    if not match:
        return set()
    return {item for item in match.group(1).split(",") if item}


def tracked_count(path: str) -> int:
    try:
        result = subprocess.run(
            ["git", "ls-files", path],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return 0
    if result.returncode != 0:
        return 0
    return len([line for line in result.stdout.splitlines() if line.strip()])


def tracked_files(*patterns: str) -> list[str]:
    try:
        result = subprocess.run(
            ["git", "ls-files", "--", *patterns],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return []
    if result.returncode != 0:
        return []
    return [line for line in result.stdout.splitlines() if line.strip()]


def dir_size_mb(path: Path) -> float:
    if not path.is_dir():
        return 0.0
    total = sum(item.stat().st_size for item in path.rglob("*") if item.is_file())
    return round(total / (1024 * 1024), 1)


def main() -> int:
    errors: list[str] = []
    preset_path = ROOT / "export_presets.cfg"
    if not preset_path.is_file():
        print("ECHEC: export_presets.cfg absent", file=sys.stderr)
        return 1
    text = preset_path.read_text(encoding="utf-8")
    presets = parse_presets(text)
    print(f"Presets analysés : {len(presets)}")
    for index in sorted(EXPECTED_TARGETS):
        block = presets.get(index)
        if not block:
            errors.append(f"preset.{index} absent")
            continue
        name_match = re.search(r'^name="([^"]*)"', block, flags=re.MULTILINE)
        name = name_match.group(1) if name_match else "?"
        excludes = filter_set(block, "exclude_filter")
        missing_excludes = [item for item in REQUIRED_EXCLUDES if item not in excludes]
        if missing_excludes:
            errors.append(
                f"preset.{index} ({name}) omet les exclusions : {', '.join(missing_excludes)}"
            )
        includes = filter_set(block, "include_filter")
        missing_includes = [item for item in REQUIRED_INCLUDES if item not in includes]
        if missing_includes:
            errors.append(
                f"preset.{index} ({name}) omet les inclusions : {', '.join(missing_includes)}"
            )
        target_match = re.search(r'^export_path="([^"]*)"', block, flags=re.MULTILINE)
        target = target_match.group(1) if target_match else ""
        if target != EXPECTED_TARGETS[index]:
            errors.append(
                f"preset.{index} ({name}) : export_path {target!r} != {EXPECTED_TARGETS[index]!r}"
            )
        print(
            f"  preset.{index} {name}: exclusions OK" if not missing_excludes else
            f"  preset.{index} {name}: EXCLUSIONS MANQUANTES"
        )
        if index in (1, 2, 4):
            if 'package/unique_name="galaxysiegereborn.apk"' not in block:
                errors.append(f"preset.{index} : identifiant Android inattendu")
            if 'package/name="Galaxy Siege: Reborn"' not in block:
                errors.append(f"preset.{index} : nom affiché Android inattendu")
            if 'launcher_icons/main_192x192="res://assets/icons/icon_192.png"' not in block:
                errors.append(f"preset.{index} : icône principale absente")
        if index in (0, 3):
            if 'application/icon="res://assets/icons/icon.ico"' not in block:
                errors.append(f"preset.{index} : icône Windows absente")
    targets = [
        re.search(r'^export_path="([^"]*)"', block, flags=re.MULTILINE).group(1)
        for block in presets.values()
        if re.search(r'^export_path="([^"]*)"', block, flags=re.MULTILINE)
    ]
    if len(targets) != len(set(targets)):
        errors.append("deux presets partagent la même cible d'export")

    print("\nRessources commerciales conservées pour l'étude (hors exports) :")
    for directory in COMMERCIAL_DIRS:
        path = ROOT / directory
        if path.is_dir():
            print(
                f"  {directory}/ : {tracked_count(directory)} fichiers suivis, "
                f"{dir_size_mb(path)} Mo sur disque"
            )
        else:
            print(f"  {directory}/ : absent")
    runtime_assets = ROOT / "assets"
    runtime_files = (
        sum(1 for item in runtime_assets.rglob("*") if item.is_file())
        if runtime_assets.is_dir()
        else 0
    )
    print(
        f"\nAVERTISSEMENT : assets/ contient encore {runtime_files} fichiers "
        "(sprites, audio, polices extraits de Galaxy Siege 3) embarqués dans "
        "les builds. Ils ne sont pas redistribuables sans autorisation."
    )
    print(
        "AVERTISSEMENT : l'historique Git conserve ces ressources et les "
        "dossiers d'étude ; un dépôt public les expose même après suppression."
    )
    print(
        "La version distribuable exige de remplacer ces ressources par des "
        "créations originales ou sous licence établie, puis de repartir d'un "
        "historique Git propre."
    )
    tracked_archives = tracked_files(
        "*.apk", "*.aab", "*.exe", "*.keystore", "*.jks", "*.p12",
        "export_credentials.cfg",
    )
    tracked_commercial = tracked_files(
        "apk-work", "apk2-work", "space-arena-assets",
    )
    strict = "--strict" in sys.argv[1:]
    print("\nArchives et secrets suivis dans Git :")
    if tracked_archives:
        for item in tracked_archives[:12]:
            print(f"  SUIVI : {item}")
        if len(tracked_archives) > 12:
            print(f"  ... et {len(tracked_archives) - 12} autre(s)")
        print(
            "  AVERTISSEMENT BLOQUANT POUR PUBLICATION : ces fichiers ne "
            "doivent pas rester dans un dépôt public."
        )
    else:
        print("  aucun APK, AAB, EXE, keystore ou export_credentials.cfg suivi.")
    if tracked_commercial:
        print(
            f"  {len(tracked_commercial)} fichier(s) suivis dans apk-work/, "
            "apk2-work/ ou space-arena-assets/ (ressources commerciales)."
        )
    if strict and (tracked_archives or tracked_commercial or runtime_files):
        errors.append(
            "mode --strict : archives commerciales suivies ou ressources "
            "commerciales encore présentes dans le dépôt"
        )
    for preset_file in ("keystore/release", "keystore/release_user"):
        count = text.count(preset_file)
        if count:
            print(f"Signature : {count} preset(s) déclarent {preset_file}.")
    if errors:
        print("\nECHEC :", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1
    print("\nHygiène des exports : OK (5/5 presets).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
