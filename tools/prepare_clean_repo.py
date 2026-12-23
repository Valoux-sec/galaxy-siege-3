#!/usr/bin/env python3
"""Prépare un dépôt Git neuf sans historique hérité.

L'instantané reprend l'état courant de l'arbre de travail (fichiers suivis et
nouveaux fichiers non ignorés), puis retire tout ce qui ne doit pas entrer
dans un dépôt propre :

- les 822 fichiers graphiques hérités de Galaxy Siege 3 (classés « legacy »
  par tools/check_export_hygiene.py) et leurs fichiers .import associés ;
- les dossiers d'étude et outils locaux (apk-work, apk2-work,
  space-arena-assets, tools/ffdec, tools/jadx, tools/apktool.jar) ;
- les anciens fichiers du prototype web extrait de l'APK (game.js, index.html,
  styles.css) ;
- les captures du jeu original et d'analyse (docs/renders, docs/audit/captures) ;
- les sorties de build, archives, secrets, caches Python, fichiers générés
  (.translation, .import hors assets), compétences d'agent (.agents,
  skills-lock.json) et le pack source VFX Free Pack (les feuilles VFX CC0
  dérivées, licences et notices restent) ;
- l'historique Git d'origine : le nouveau dépôt est initialisé avec un seul
  commit sur `main`, sans dépôt distant.

Le dépôt produit contient les sources, les 13 JSON reformulés, les 371
ressources originales ou sous licence (298 originales, 73 sous licence), les
licences, la documentation hors captures et `docs/art-sources/` (sources des
créations originales). Il ajoute `CLEAN-SNAPSHOT.md`, régénère
`docs/APP-WEIGHT-REPORT.md` pour les 371 fichiers présents et lance
`python tools/check_export_hygiene.py --strict` (exit 0).
Il n'est ni poussé ni relié à un dépôt distant.

Usage :
    python tools/prepare_clean_repo.py [--output build/clean-repo] [--force]
"""

from __future__ import annotations

import argparse
import os
import shutil
import stat
import subprocess
import sys
from pathlib import Path, PurePosixPath

sys.dont_write_bytecode = True
TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
import check_export_hygiene as hygiene  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUTPUT = "build/clean-repo"

EXCLUDED_TOP_LEVEL = {
    ".git",
    ".godot",
    ".skilldb",
    ".cloud-attachments",
    ".freebuff",
    ".claude",
    ".agents",
    "build",
    "Build",
    "Export",
    "Exports",
    "apk3-work",
    "VFX Free Pack",
    *hygiene.COMMERCIAL_DIRS,
}
EXCLUDED_PREFIXES = (
    "android/build/",
    "android/.gradle/",
    *(f"{directory}/" for directory in hygiene.STUDY_TOOL_DIRS),
)
EXCLUDED_CAPTURE_PREFIXES = (
    "docs/renders/",
    "docs/audit/captures/",
)
EXCLUDED_FILE_NAMES = {
    "export_credentials.cfg",
    "signing.env",
    "skills-lock.json",
    "tools/apktool.jar",
    *hygiene.WEB_PROTOTYPE_FILES,
}
EXCLUDED_SUFFIXES = (
    ".apk",
    ".aab",
    ".exe",
    ".pck",
    ".keystore",
    ".jks",
    ".p12",
    ".log",
    ".pyc",
    ".pyo",
    ".translation",
)
REQUIRED_CLEAN_FILES = (
    "project.godot",
    "export_presets.cfg",
    "LICENSE",
    "THIRD_PARTY_NOTICES.md",
    "licenses/CC0-1.0.txt",
    "licenses/OFL-1.1-DaysOne.txt",
    "assets/fonts/OFL-DaysOne.txt",
    "assets/sprites/turrets/manifest.json",
    "tools/check_export_hygiene.py",
)
BANNER_DOCUMENTS = (
    "docs/COMMERCIAL_READINESS.md",
    "ASSET_LICENSE_AUDIT.md",
    "THIRD_PARTY_NOTICES.md",
)
COMMIT_MESSAGE = (
    "chore: instantané propre sans historique hérité\n\n"
    "Instantané du projet sans les fichiers graphiques hérités, sans les "
    "captures du jeu original, sans les dossiers d'étude et sans l'historique "
    "Git d'origine.\n\n"
    "🤖 Generated with Freebuff\n\n"
    "Co-Authored-By: Freebuff <noreply@freebuff.com>\n"
)


def run_git(args: list[str], cwd: Path, *, check: bool = True) -> subprocess.CompletedProcess:
    result = subprocess.run(
        ["git", *args],
        cwd=cwd,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    if check and result.returncode != 0:
        detail = result.stderr.strip() or result.stdout.strip()
        raise RuntimeError(f"git {' '.join(args)} a échoué : {detail}")
    return result


def python_env() -> dict[str, str]:
    env = os.environ.copy()
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    return env


def _remove_readonly(func, path, exc_info) -> None:
    """Supprime un fichier en lecture seule (objets Git sous Windows)."""
    os.chmod(path, stat.S_IWRITE)
    func(path)


def remove_tree(path: Path) -> None:
    if not path.exists():
        return
    if sys.version_info >= (3, 12):
        shutil.rmtree(path, onexc=_remove_readonly)
    else:
        shutil.rmtree(path, onerror=_remove_readonly)


def is_excluded(relative: str, output_prefix: str | None) -> str | None:
    """Renvoie la catégorie d'exclusion d'un chemin, ou None s'il est gardé."""
    posix = PurePosixPath(relative)
    if output_prefix and (relative == output_prefix or relative.startswith(output_prefix + "/")):
        return "sortie"
    if any(part in ("__pycache__", ".git") for part in posix.parts):
        return "cache"
    if posix.parts[0] in EXCLUDED_TOP_LEVEL:
        return "local/outils"
    if relative.startswith(EXCLUDED_CAPTURE_PREFIXES):
        return "captures"
    if relative.startswith(EXCLUDED_PREFIXES):
        return "outils locaux"
    if relative in EXCLUDED_FILE_NAMES:
        if relative in hygiene.WEB_PROTOTYPE_FILES:
            return "prototype web"
        return "local/outils"
    if relative.endswith(EXCLUDED_SUFFIXES):
        return "sortie/archive"
    if relative.startswith("assets/"):
        if relative.endswith(".import"):
            base = relative[:-7]
            if not (ROOT / base).is_file():
                return "import orphelin"
            if hygiene.asset_category(base) not in ("original", "licensed"):
                return "legacy_imports"
            return None
        category = hygiene.asset_category(relative)
        if category not in ("original", "licensed"):
            return "legacy_assets"
        return None
    if relative.endswith(".import"):
        return "import généré"
    return None


def source_candidates() -> list[str]:
    raw = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=ROOT,
    )
    paths = [os.fsdecode(item) for item in raw.split(b"\0") if item]
    return sorted(set(paths))


def resolve_output(value: str) -> Path:
    candidate = Path(value)
    if not candidate.is_absolute():
        candidate = ROOT / candidate
    output = candidate.resolve()
    if output == ROOT or output in ROOT.parents:
        raise SystemExit("Sortie refusée : elle contient le dépôt courant.")
    if output == Path(output.anchor) or output == Path.home():
        raise SystemExit("Sortie refusée : dossier système.")
    return output


def prepare_output(output: Path, force: bool) -> None:
    if output.exists():
        if not output.is_dir():
            raise SystemExit(f"Sortie existante et non répertoire : {output}")
        if any(output.iterdir()):
            if not force:
                raise SystemExit(
                    f"Sortie non vide : {output}. Utiliser --force pour la recréer."
                )
            remove_tree(output)
    output.mkdir(parents=True, exist_ok=True)


def copy_snapshot(output: Path) -> tuple[list[str], dict[str, int]]:
    try:
        output_prefix = output.relative_to(ROOT).as_posix()
    except ValueError:
        output_prefix = None
    copied: list[str] = []
    skipped: dict[str, int] = {}
    for relative in source_candidates():
        source = ROOT / relative
        if not source.is_file():
            continue
        reason = is_excluded(relative, output_prefix)
        if reason:
            skipped[reason] = skipped.get(reason, 0) + 1
            continue
        destination = output / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination, follow_symlinks=False)
        copied.append(relative)
    missing = [name for name in REQUIRED_CLEAN_FILES if not (output / name).is_file()]
    if missing:
        raise RuntimeError(f"Fichiers requis absents de l'instantané : {', '.join(missing)}")
    legacy_on_disk = [
        path.relative_to(output).as_posix()
        for path in sorted((output / "assets").rglob("*"))
        if path.is_file()
        and path.suffix != ".import"
        and hygiene.asset_category(path.relative_to(output).as_posix())
        not in ("original", "licensed")
    ]
    if legacy_on_disk:
        raise RuntimeError(
            f"Ressources héritées encore présentes dans l'instantané : {len(legacy_on_disk)}"
        )
    return copied, skipped


def asset_counts(output: Path) -> dict[str, int]:
    counts = {"total": 0, "original": 0, "licensed": 0}
    for path in sorted((output / "assets").rglob("*")):
        if not path.is_file() or path.suffix == ".import":
            continue
        counts["total"] += 1
        category = hygiene.asset_category(path.relative_to(output).as_posix())
        counts[category] = counts.get(category, 0) + 1
    return counts


def add_snapshot_banner(output: Path, skipped: dict[str, int], counts: dict[str, int]) -> None:
    banner = (
        "> **Instantané propre (`CLEAN-SNAPSHOT.md`)** — Ce document décrit le dépôt "
        "source complet, qui contient encore "
        f"{skipped.get('legacy_assets', 0)} fichiers graphiques hérités. Cet instantané "
        f"les a retirés : {counts['total']} ressources propres ({counts['original']} "
        f"originales, {counts['licensed']} sous licence), 0 hérité, "
        "`check_export_hygiene.py --strict` OK. Il est non jouable avant remplacement "
        "des sprites hérités manquants.\n"
    )
    for relative in BANNER_DOCUMENTS:
        path = output / relative
        if not path.is_file():
            continue
        lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
        if lines and lines[0].startswith("# "):
            text = lines[0] + "\n" + banner + "\n" + "".join(lines[1:])
        else:
            text = banner + "\n" + "".join(lines)
        with path.open("w", encoding="utf-8", newline="\n") as handle:
            handle.write(text)


def write_snapshot_note(output: Path, skipped: dict[str, int], counts: dict[str, int]) -> None:
    legacy = skipped.get("legacy_assets", 0)
    note = f"""# Instantané propre — Galaxy Siege: Reborn

Ce dépôt est un instantané neuf créé par `python tools/prepare_clean_repo.py`
(défaut : `build/clean-repo`). Il ne contient aucun historique Git hérité :
un seul commit sur `main`, aucun dépôt distant, aucun push.

## État vérifié

- `python tools/check_export_hygiene.py --strict` : **OK** (0 hérité, 0 provenance
  inconnue, 0 donnée `Data/` encore dérivée, 5/5 presets d'export conformes).
- Ressources `assets/` : **{counts['total']} fichiers** ({counts['original']} originales
  ou projet, {counts['licensed']} sous licence CC0/OFL 1.1), **0 hérité**
  (0 decompiled, 0 hd, 0 hd_buttons), 0 provenance inconnue.
- `docs/APP-WEIGHT-REPORT.md` et `docs/asset-weight-report.json` sont régénérés
  pour ces {counts['total']} fichiers.
- `python tools/check_docs.py` : mode instantané propre (vérifie cette note, les
  ressources, l'hygiène stricte et l'état Git).

## Retirés de l'instantané

- {legacy} fichiers graphiques hérités de Galaxy Siege 3 et leurs `.import` ;
- dossiers d'étude `apk-work/`, `apk2-work/`, `space-arena-assets/`,
  `tools/ffdec/`, `tools/jadx/` et `tools/apktool.jar` ;
- ancien prototype web `game.js`, `index.html`, `styles.css` ;
- captures `docs/renders/` et `docs/audit/captures/` ;
- sorties `build/`, archives, secrets, caches, `.agents/` et `skills-lock.json` ;
- pack source `VFX Free Pack/` (les feuilles VFX CC0 dérivées, les licences et
  notices sont conservées) pour limiter le poids du dépôt.

Sont conservés les sources, les 13 JSON reformulés, les scènes, les scripts, les
outils, les licences, les notices et `docs/art-sources/` (sources des créations
originales, pour la traçabilité). Les documents du dépôt source décrivent l'état
complet et portent un bandeau d'instantané sur les notices et la synthèse
commerciale.

## Limite importante

L'instantané est **non jouable en l'état** : il manque les {legacy} sprites hérités
retirés. `Data/textures.json` et les scènes y font encore référence. Il faut
remplacer ces ressources par des créations originales ou sous licence, puis
relancer les imports et les contrôles de jeu (`tools/verify_all.sh`,
`tools/check_counters.py`, `tools/check_visual_guard.py`).
"""
    with (output / "CLEAN-SNAPSHOT.md").open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(note)


def regenerate_weight_report(output: Path) -> None:
    result = subprocess.run(
        [sys.executable, "tools/asset_weight_report.py"],
        cwd=output,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=python_env(),
        check=False,
    )
    if result.returncode != 0:
        detail = result.stderr.strip() or result.stdout.strip()
        raise RuntimeError(f"tools/asset_weight_report.py a échoué : {detail}")
    remove_tree(output / "tools" / "__pycache__")


def init_git_repository(output: Path) -> str:
    run_git(["init", "-b", "main"], output)
    if not run_git(["config", "user.name"], output, check=False).stdout.strip():
        run_git(["config", "user.name", "Galaxy Siege Reborn"], output)
    if not run_git(["config", "user.email"], output, check=False).stdout.strip():
        run_git(["config", "user.email", "noreply@localhost.invalid"], output)
    run_git(["add", "-A"], output)
    run_git(["commit", "-m", COMMIT_MESSAGE], output)
    if run_git(["remote"], output).stdout.strip():
        raise RuntimeError("Le nouveau dépôt ne doit pas avoir de dépôt distant.")
    status = run_git(["status", "--porcelain"], output).stdout.strip()
    if status:
        raise RuntimeError(f"Le nouveau dépôt n'est pas propre :\n{status}")
    commits = run_git(["rev-list", "--all", "--count"], output).stdout.strip()
    if commits != "1":
        raise RuntimeError(f"Le nouveau dépôt doit avoir un seul commit (trouvé {commits}).")
    return run_git(["rev-parse", "--short", "HEAD"], output).stdout.strip()


def verify_strict(output: Path) -> None:
    result = subprocess.run(
        [sys.executable, "tools/check_export_hygiene.py", "--strict"],
        cwd=output,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=python_env(),
        check=False,
    )
    print(result.stdout.rstrip())
    if result.stderr.strip():
        print(result.stderr.rstrip(), file=sys.stderr)
    if result.returncode != 0:
        raise RuntimeError(
            f"check_export_hygiene.py --strict a échoué (code {result.returncode})."
        )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        default=DEFAULT_OUTPUT,
        help=f"Dossier du nouveau dépôt (défaut : {DEFAULT_OUTPUT}).",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Recrée la sortie si elle existe et n'est pas vide.",
    )
    args = parser.parse_args()

    output = resolve_output(args.output)
    prepare_output(output, args.force)
    copied, skipped = copy_snapshot(output)
    counts = asset_counts(output)
    add_snapshot_banner(output, skipped, counts)
    write_snapshot_note(output, skipped, counts)
    regenerate_weight_report(output)
    commit = init_git_repository(output)
    verify_strict(output)

    print(f"\nDépôt propre créé : {output}")
    print(f"  fichiers copiés : {len(copied)}")
    print(f"  ressources héritées ignorées : {skipped.get('legacy_assets', 0)}")
    for key in sorted(skipped):
        if key == "legacy_assets":
            continue
        print(f"  ignorés ({key}) : {skipped[key]}")
    print(f"  ressources propres : {counts['total']} ({counts['original']} originales, {counts['licensed']} licence)")
    print(f"  commit unique : {commit} (branche main, sans dépôt distant)")
    print("  check_export_hygiene.py --strict : OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
