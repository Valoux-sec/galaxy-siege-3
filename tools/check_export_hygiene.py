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

Classe chaque fichier de assets/ par provenance : créations originales ou
projet (liste blanche : sprites top-level, kits turrets, icônes, exceptions
HD/décompilées, boutons HD du générateur original), licences établies (CC0, OFL 1.1), ressources héritées de
Galaxy Siege 3 (à remplacer). Tout chemin hors liste blanche est classé
« inconnu » et fait échouer --strict. Signale aussi les données Data/ encore
dérivées de l'étude, les archives et dossiers d'étude/outils suivis dans Git,
et l'historique Git qui les conserve. Le script ne modifie rien. Avec
--strict, la présence de ressources ou données héritées, de fichiers de
provenance inconnue, d'archives suivies ou de dossiers d'étude/outils suivis
fait échouer le contrôle (à utiliser avant toute publication).
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

WEB_PROTOTYPE_FILES = ("game.js", "index.html", "styles.css")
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
    *WEB_PROTOTYPE_FILES,
)
REQUIRED_INCLUDES = (
    "LICENSE",
    "THIRD_PARTY_NOTICES.md",
    "licenses/*",
    "assets/fonts/OFL-DaysOne.txt",
    "assets/sprites/turrets/manifest.json",
)
COMMERCIAL_DIRS = ("apk-work", "apk2-work", "space-arena-assets")
STUDY_TOOL_DIRS = ("tools/ffdec", "tools/jadx")
STUDY_TOOL_FILES = ("tools/apktool.jar",)
# Provenance des fichiers de assets/ (hors .import) : seules ces exceptions
# sont originales dans les dossiers d'extraction ; tout le reste est hérité.
ORIGINAL_DECOMPILED = {
    "assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png",
    "assets/sprites/decompiled/DefineSprite_626_Space_StarB_pic/1.png",
    "assets/sprites/decompiled/DefineSprite_628_Space_StarF_pic/1.png",
    "assets/sprites/decompiled/DefineSprite_630_Space_p1/1.png",
    "assets/sprites/decompiled/DefineSprite_632_Space_p2/1.png",
    "assets/sprites/decompiled/DefineSprite_634_Space_p3/1.png",
    "assets/sprites/decompiled/DefineSprite_655_Tiles_s1/1.png",
    "assets/sprites/decompiled/DefineSprite_684_Tiles_s2/1.png",
    "assets/sprites/decompiled/DefineSprite_706_Tiles_s3/1.png",
    "assets/sprites/decompiled/DefineSprite_724_Tiles_s4/1.png",
}
ORIGINAL_HD_PREFIXES = (
    "assets/sprites/hd/DefineSprite_568_Pic_mapStar/",
    "assets/sprites/hd/DefineSprite_626_Space_StarB_pic/",
    "assets/sprites/hd/DefineSprite_628_Space_StarF_pic/",
    "assets/sprites/hd/DefineSprite_630_Space_p1/",
    "assets/sprites/hd/DefineSprite_632_Space_p2/",
    "assets/sprites/hd/DefineSprite_634_Space_p3/",
    "assets/sprites/hd/DefineSprite_655_Tiles_s1/",
    "assets/sprites/hd/DefineSprite_684_Tiles_s2/",
    "assets/sprites/hd/DefineSprite_706_Tiles_s3/",
    "assets/sprites/hd/DefineSprite_724_Tiles_s4/",
)
# Fichiers produits par tools/build_module_plates.gd seulement.
GENERATED_PLATES = {
    f"assets/sprites/hd/{family}_l{level}/1.png"
    for family in ("cabin1", "cabin2", "cabin3", "gun50")
    for level in range(1, 21)
}
ORIGINAL_HD_FILES = GENERATED_PLATES | {
    "assets/sprites/hd/fonddujeu_hd.webp",
    "assets/sprites/hd/backgroundhangar_hd.webp",
    "assets/sprites/hd/manifest.json",
    "assets/sprites/hd/manifest-sprites.json",
}
# Données dérivées de l'étude encore à reformuler : liste vide depuis la
# reformulation des 13 fichiers JSON dans le schéma du projet.
LEGACY_DATA: tuple[str, ...] = ()
EXPECTED_TARGETS = {
    0: "./build/windows/GalaxySiege3.exe",
    1: "./build/android/GalaxySiegeReborn-0.10.1.apk",
    2: "./build/android/GalaxySiegeReborn-0.10.1.aab",
    3: "./GalaxySiege3.exe",
    4: "./build/android/GalaxySiegeReborn-0.10.1-release.aab",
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


def tracked_files(*patterns: str) -> list[str] | None:
    """Fichiers suivis pour ces motifs, ou None si git échoue."""
    try:
        result = subprocess.run(
            ["git", "ls-files", "--", *patterns],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return None
    if result.returncode != 0:
        return None
    return [line for line in result.stdout.splitlines() if line.strip()]


def dir_size_mb(path: Path) -> float:
    if not path.is_dir():
        return 0.0
    total = sum(item.stat().st_size for item in path.rglob("*") if item.is_file())
    return round(total / (1024 * 1024), 1)


def asset_category(relative: str) -> str:
    """Classe un fichier de assets/ (chemin POSIX) par provenance.

    Liste blanche stricte : hors des emplacements reconnus ci-dessous, un
    fichier est « unknown » (échec en --strict), jamais « original » par
    défaut.
    """
    if relative in ORIGINAL_DECOMPILED:
        return "original"
    if relative.startswith("assets/sprites/decompiled/"):
        return "legacy"
    if relative.startswith("assets/sprites/hd/"):
        if relative.startswith(ORIGINAL_HD_PREFIXES) or relative in ORIGINAL_HD_FILES:
            return "original"
        return "legacy"
    if relative.startswith("assets/sprites/hd_buttons/"):
        return "original"
    if relative.startswith("assets/audio/") or relative.startswith("assets/sprites/vfx/"):
        return "licensed"
    if relative.startswith("assets/fonts/"):
        return "licensed"
    # Originaux : sprites top-level (fichier directement dans assets/sprites/),
    # kit de calques des tourelles, icônes de l'application.
    if relative.startswith("assets/sprites/") and relative.count("/") == 2:
        return "original"
    # Sorties des générateurs originaux build_equipment et build_terrain.
    if re.fullmatch(r"assets/sprites/(equipment/(unit_[0-9]{2}\.png|sparks\.png|points\.json)|terrain/strata_[0-3]\.png)", relative):
        return "original"
    if relative.startswith("assets/sprites/turrets/"):
        return "original"
    if relative.startswith("assets/icons/"):
        return "original"
    return "unknown"


def asset_provenance() -> dict:
    """Compte les fichiers embarqués de assets/ par provenance et dossier."""
    counts = {"original": 0, "licensed": 0, "legacy": 0, "unknown": 0}
    legacy_dirs = {"decompiled": 0, "hd": 0, "hd_buttons": 0}
    unknown_files: list[str] = []
    assets = ROOT / "assets"
    if assets.is_dir():
        for item in sorted(assets.rglob("*")):
            if not item.is_file() or item.suffix == ".import":
                continue
            relative = item.relative_to(ROOT).as_posix()
            category = asset_category(relative)
            counts[category] += 1
            if category == "legacy":
                for folder in legacy_dirs:
                    if relative.startswith(f"assets/sprites/{folder}/"):
                        legacy_dirs[folder] += 1
            elif category == "unknown":
                unknown_files.append(relative)
    legacy_data = [name for name in LEGACY_DATA if (ROOT / name).is_file()]
    return {
        "counts": counts,
        "legacyDirs": legacy_dirs,
        "legacyData": legacy_data,
        "unknownFiles": unknown_files,
    }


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
    provenance = asset_provenance()
    counts = provenance["counts"]
    dirs = provenance["legacyDirs"]
    total_assets = sum(counts.values())
    print("\nProvenance des ressources embarquées (assets/, hors .import) :")
    print(f"  total : {total_assets} fichiers")
    print(f"  originales ou projet : {counts['original']}")
    print(f"  licence établie (CC0, OFL 1.1) : {counts['licensed']}")
    print(
        f"  héritées Galaxy Siege 3 : {counts['legacy']} "
        f"(decompiled {dirs['decompiled']}, hd {dirs['hd']}, "
        f"hd_buttons {dirs['hd_buttons']})"
    )
    unknown_files = provenance["unknownFiles"]
    print(f"  provenance inconnue (hors liste blanche) : {counts['unknown']}")
    for name in unknown_files[:12]:
        print(f"    INCONNU : {name}")
    if len(unknown_files) > 12:
        print(f"    ... et {len(unknown_files) - 12} autre(s)")
    legacy_data = provenance["legacyData"]
    print(f"  données Data/ encore dérivées de l'étude : {len(legacy_data)} fichier(s)")
    for name in legacy_data:
        print(f"    {name}")
    raw_archives = tracked_files(
        "*.apk", "*.aab", "*.exe", "*.keystore", "*.jks", "*.p12",
        "export_credentials.cfg",
    )
    raw_commercial = tracked_files(
        "apk-work", "apk2-work", "space-arena-assets", *STUDY_TOOL_DIRS,
        *STUDY_TOOL_FILES,
    )
    git_failed = raw_archives is None or raw_commercial is None
    tracked_archives = raw_archives or []
    tracked_commercial = raw_commercial or []
    if counts["legacy"] or legacy_data or counts["unknown"]:
        print(
            "\nAVERTISSEMENT BLOQUANT POUR PUBLICATION : ces ressources "
            "restent soumises aux droits de leurs auteurs et ne sont pas "
            "redistribuables sans autorisation."
        )
        if legacy_data:
            print(
                "Les données Data/ encore dérivées doivent aussi être "
                "reformulées avant publication."
            )
    if (counts["legacy"] or legacy_data or counts["unknown"]
            or tracked_archives or tracked_commercial):
        print(
            "AVERTISSEMENT : l'historique Git conserve ces ressources et les "
            "dossiers d'étude ; un dépôt public les expose même après suppression."
        )
        print(
            "La version distribuable exige de remplacer ces ressources par des "
            "créations originales ou sous licence établie"
            + (", de reformuler les données dérivées" if legacy_data else "")
            + ", puis de repartir d'un historique Git propre."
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
            "apk2-work/, space-arena-assets/, tools/ffdec/, tools/jadx/ ou "
            "tools/apktool.jar (étude ou outils)."
        )
    if git_failed:
        print(
            "  ATTENTION : git ls-files a échoué ; les archives suivies "
            "n'ont pas pu être contrôlées."
        )
    if strict and (git_failed or tracked_archives or tracked_commercial
                   or counts["legacy"] or counts["unknown"] or legacy_data):
        errors.append(
            "mode --strict : archives ou dossiers d'étude/outils suivis, "
            f"ressources héritées ({counts['legacy']}), provenance inconnue "
            f"({counts['unknown']})"
            + (f" ou données dérivées ({len(legacy_data)})" if legacy_data else "")
            + " encore présentes dans le dépôt"
        )
        if git_failed:
            errors.append("mode --strict : git ls-files a échoué")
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
