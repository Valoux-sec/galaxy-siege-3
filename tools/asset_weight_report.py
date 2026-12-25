#!/usr/bin/env python3
"""Rapport de poids des ressources et des paquets Android.

Usage : python tools/asset_weight_report.py
Écrit docs/asset-weight-report.json et docs/APP-WEIGHT-REPORT.md.
Aucune ressource n'est modifiée : le rapport mesure, détecte les doublons
exacts et liste les pistes d'optimisation à valider sur appareil.
"""
from __future__ import annotations

import hashlib
import json
import re
import struct
import zipfile
from collections import defaultdict
from datetime import date
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"


def posix_sort_key(path: Path) -> PurePosixPath:
    """Trie comme la CI Linux : chemins POSIX, sensibles à la casse."""
    return PurePosixPath(path.relative_to(ROOT).as_posix())


def text_normalized_size(path: Path) -> int:
    """Taille stable entre Windows (CRLF) et Linux (LF) pour les fichiers texte."""
    raw = path.read_bytes()
    if b"\x00" in raw:
        return len(raw)
    try:
        raw.decode("utf-8")
    except UnicodeDecodeError:
        return len(raw)
    return len(raw.replace(b"\r\n", b"\n"))


def human(size: float) -> str:
    value = float(size)
    for unit in ("o", "Kio", "Mio", "Gio"):
        if value < 1024.0 or unit == "Gio":
            return f"{value:.1f} {unit}" if unit != "o" else f"{int(value)} o"
        value /= 1024.0
    return f"{value:.1f} Gio"


def tree_size(path: Path) -> int:
    if not path.exists():
        return 0
    if path.is_file():
        return path.stat().st_size
    return sum(p.stat().st_size for p in path.rglob("*") if p.is_file())


def png_dimensions(path: Path) -> tuple[int, int] | None:
    try:
        with path.open("rb") as handle:
            header = handle.read(24)
        if len(header) < 24 or header[:8] != b"\x89PNG\r\n\x1a\n":
            return None
        width, height = struct.unpack(">II", header[16:24])
        return int(width), int(height)
    except OSError:
        return None


def scan_assets() -> dict:
    files = []
    by_extension = defaultdict(lambda: {"count": 0, "bytes": 0})
    png_pixels = 0
    png_memory_bytes = 0
    for path in sorted(ASSETS.rglob("*")):
        if not path.is_file() or path.suffix == ".import":
            continue
        size = path.stat().st_size
        ext = path.suffix.lower() or "(sans extension)"
        by_extension[ext]["count"] += 1
        by_extension[ext]["bytes"] += size
        item = {"path": path.relative_to(ROOT).as_posix(), "bytes": size, "ext": ext}
        if ext == ".png":
            dims = png_dimensions(path)
            if dims:
                item["width"], item["height"] = dims
                png_pixels += dims[0] * dims[1]
                png_memory_bytes += dims[0] * dims[1] * 4
        files.append(item)
    return {
        "files": files,
        "totalBytes": sum(item["bytes"] for item in files),
        "byExtension": dict(sorted(by_extension.items(),
                                   key=lambda kv: kv[1]["bytes"], reverse=True)),
        "pngPixels": png_pixels,
        "decodedRgbaBytes": png_memory_bytes,
    }


def scan_duplicates(files: list[dict]) -> list[dict]:
    by_hash: dict[str, list[dict]] = defaultdict(list)
    for item in files:
        if item["bytes"] < 1024:
            continue
        path = ROOT / item["path"]
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        by_hash[digest].append(item)
    groups = []
    for digest, items in by_hash.items():
        if len(items) > 1:
            groups.append({
                "sha256": digest,
                "count": len(items),
                "bytes": items[0]["bytes"],
                "wastedBytes": items[0]["bytes"] * (len(items) - 1),
                "paths": sorted(i["path"] for i in items),
            })
    return sorted(groups, key=lambda g: g["wastedBytes"], reverse=True)


def dynamic_reference_matchers(corpus: str) -> list[tuple[str, re.Pattern]]:
    """Résout les chemins construits par formatage (`fuellevel%d.png`, etc.)."""
    matchers = []
    seen = set()
    for match in re.finditer(r'(?:res://)?assets/[A-Za-z0-9_./%\-]+', corpus):
        template = match.group(0)
        if "%" not in template:
            continue
        normalized = template.removeprefix("res://")
        if normalized in seen:
            continue
        seen.add(normalized)
        expr = re.escape(normalized)
        expr = re.sub(r"%0?\d*d", r"\\d+", expr)
        expr = expr.replace("%s", "[^/]+")
        try:
            matchers.append((normalized, re.compile(f"^{expr}$")))
        except re.error:
            continue
    return matchers


def scan_references(files: list[dict]) -> tuple[list[dict], list[dict]]:
    corpus_parts = []
    for pattern in ("scripts/**/*.gd", "scenes/**/*.tscn", "Data/*.json",
                    "project.godot", "export_presets.cfg"):
        for path in ROOT.glob(pattern):
            if path.is_file():
                try:
                    corpus_parts.append(path.read_text(encoding="utf-8",
                                                       errors="ignore"))
                except OSError:
                    continue
    corpus = "\n".join(corpus_parts)
    matchers = dynamic_reference_matchers(corpus)
    candidates = []
    resolved = []
    for item in files:
        rel = item["path"]
        name = Path(rel).name
        if rel in corpus or name in corpus:
            continue
        matched = [template for template, regex in matchers
                   if regex.match(rel) or regex.match(name)]
        if matched:
            resolved.append({**item, "patterns": matched[:3]})
            continue
        candidates.append(item)
    return (sorted(candidates, key=lambda i: i["bytes"], reverse=True),
            sorted(resolved, key=lambda i: i["bytes"], reverse=True))


def scan_archive(path: Path) -> dict:
    result = {"path": path.relative_to(ROOT).as_posix(), "bytes": path.stat().st_size}
    if not path.exists() or path.suffix.lower() not in (".apk", ".aab", ".zip"):
        return result
    abi: dict[str, int] = defaultdict(int)
    groups = defaultdict(int)
    try:
        with zipfile.ZipFile(path) as archive:
            for info in archive.infolist():
                name = info.filename
                size = info.compress_size
                if "/lib/" in f"/{name}" and name.endswith(".so"):
                    parts = name.split("/")
                    idx = parts.index("lib")
                    key = parts[idx + 1] if idx + 1 < len(parts) else "?"
                    abi[key] += size
                if "assets/" in name:
                    groups["assets"] += size
                elif name.endswith(".dex"):
                    groups["dex"] += size
                elif name.endswith(".so"):
                    groups["native"] += size
                elif name.endswith((".png", ".webp", ".ogg", ".mp3", ".ogv")):
                    groups["media"] += size
                else:
                    groups["other"] += size
    except (OSError, zipfile.BadZipFile) as exc:
        result["error"] = str(exc)
        return result
    result["abiCompressedBytes"] = dict(sorted(abi.items()))
    result["groupsCompressedBytes"] = dict(sorted(groups.items()))
    return result


def report_source_fingerprint() -> str:
    digest = hashlib.sha256()
    for path in sorted(ASSETS.rglob("*"), key=posix_sort_key):
        if path.is_file() and path.suffix != ".import":
            digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
            digest.update(b":")
            digest.update(str(text_normalized_size(path)).encode("ascii"))
            digest.update(b"\n")
    for pattern in ("scripts/**/*.gd", "scenes/**/*.tscn", "Data/*.json",
                    "project.godot", "export_presets.cfg"):
        for path in sorted(ROOT.glob(pattern), key=posix_sort_key):
            if path.is_file():
                digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
                digest.update(b"\0")
                # Même empreinte sous Windows (CRLF) et sous la CI Linux (LF).
                digest.update(path.read_bytes().replace(b"\r\n", b"\n"))
                digest.update(b"\0")
    return digest.hexdigest()[:16]


def main() -> int:
    scan = scan_assets()
    files = scan["files"]
    duplicates = scan_duplicates(files)
    unreferenced, dynamic_resolved = scan_references(files)
    dev_only = {
        name: tree_size(ROOT / name)
        for name in ("docs", "tools", "build", "android", "apk-work", "apk2-work")
    }
    binaries = []
    seen = set()
    for pattern in ("build/android/*", "android/*", "build/windows/*"):
        for path in sorted(ROOT.glob(pattern)):
            if path.is_file() and path.suffix.lower() in (".apk", ".aab", ".exe") \
                    and path not in seen:
                seen.add(path)
                binaries.append(path)
    archives = [scan_archive(p) for p in binaries if p.suffix.lower() in (".apk", ".aab")]
    preset_excludes = []
    presets = ROOT / "export_presets.cfg"
    if presets.is_file():
        for line in presets.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.strip().startswith("exclude_filter="):
                value = line.split("=", 1)[1].strip().strip('"')
                if value not in preset_excludes:
                    preset_excludes.append(value)
    report = {
        "generated": date.today().isoformat(),
        "sourceFingerprint": report_source_fingerprint(),
        "assets": {
            "fileCount": len(files),
            "totalBytes": scan["totalBytes"],
            "byExtension": scan["byExtension"],
            "pngPixels": scan["pngPixels"],
            "decodedRgbaBytes": scan["decodedRgbaBytes"],
            "largest": sorted(files, key=lambda i: i["bytes"], reverse=True)[:15],
        },
        "duplicates": duplicates,
        "dynamicReferencesResolved": {
            "count": len(dynamic_resolved),
            "bytes": sum(i["bytes"] for i in dynamic_resolved),
            "items": [{k: v for k, v in item.items() if k != "patterns"}
                      for item in dynamic_resolved[:15]],
        },
        "unreferencedCandidates": {
            "count": len(unreferenced),
            "bytes": sum(i["bytes"] for i in unreferenced),
            "items": unreferenced[:25],
        },
        "developmentOnlyBytes": dev_only,
        "exportPresetExcludes": preset_excludes,
        "binaries": [
            {"path": p.relative_to(ROOT).as_posix(), "bytes": p.stat().st_size}
            for p in sorted(binaries, key=lambda p: p.stat().st_size, reverse=True)
        ],
        "archives": archives,
    }
    (ROOT / "docs" / "asset-weight-report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    lines = [
        "# Rapport de poids des ressources — Galaxy Siege: Reborn",
        "",
        f"Généré le {report['generated']} par `python tools/asset_weight_report.py`. "
        f"Empreinte des sources : `{report['sourceFingerprint']}`.",
        "Mesures sur les fichiers du dépôt après optimisation PNG sans perte des assets (pixels identiques).",
        "",
        "## 1. Synthèse des ressources intégrées (`assets/`)",
        "",
        f"- **{len(files)} fichiers** pour **{human(scan['totalBytes'])}** "
        f"({scan['totalBytes']} octets), hors fichiers `.import`.",
        f"- Images PNG : **{sum(1 for f in files if f['ext'] == '.png')}** fichiers ; "
        f"pixels totaux **{scan['pngPixels']:,}** ; décodage RGBA 32 bits indicatif "
        f"**{human(scan['decodedRgbaBytes'])}** en mémoire si toutes les images étaient "
        "décodées simultanément (les textures sont chargées à la demande).",
        "",
        "| Extension | Fichiers | Taille |",
        "| --- | ---: | ---: |",
    ]
    for ext, data in scan["byExtension"].items():
        lines.append(f"| `{ext}` | {data['count']} | {human(data['bytes'])} |")
    lines += ["", "### 15 plus gros fichiers", "", "| Taille | Fichier |", "| ---: | --- |"]
    for item in report["assets"]["largest"]:
        lines.append(f"| {human(item['bytes'])} | `{item['path']}` |")

    lines += ["", "## 2. Doublons exacts (SHA-256)", ""]
    wasted = sum(g["wastedBytes"] for g in duplicates)
    lines.append(f"- **{len(duplicates)} groupes** de fichiers identiques, "
                 f"**{human(wasted)}** dupliqués au total.")
    lines += ["", "| Taille unitaire | Copies | Gaspillage | Fichiers |", "| ---: | ---: | ---: | --- |"]
    for group in duplicates[:15]:
        lines.append(f"| {human(group['bytes'])} | {group['count']} | "
                     f"{human(group['wastedBytes'])} | "
                     + "<br>".join(f"`{p}`" for p in group["paths"][:4]) + " |")
    if not duplicates:
        lines.append("| — | — | — | Aucun doublon exact détecté |")

    unref = report["unreferencedCandidates"]
    resolved = report["dynamicReferencesResolved"]
    lines += ["", "## 3. Références dynamiques et ressources candidates non référencées", "",
              f"- **{resolved['count']} fichiers** ({human(resolved['bytes'])}) sont référencés "
              "par un format dynamique (`fuellevel%d.png`, `shield%d.png`, "
              "`protoshield%d.png`, `roquette_niveau%d.png`, etc.) : ils sont comptés "
              "comme utilisés et exclus des candidats.",
              f"- **{unref['count']} candidats** pour **{human(unref['bytes'])}** : "
              "aucune occurrence directe ni aucun format dynamique connu n'a été trouvé "
              "dans `scripts/`, `scenes/`, `Data/`, `project.godot` et `export_presets.cfg`.",
              "- Cette détection reste indicative : un chemin assemblé par concaténation "
              "ou passé par une table de données non lue par l'outil peut échapper à la "
              "recherche. Aucun fichier n'est supprimé sans vérification manuelle et test de rendu.",
              "", "| Taille | Candidat |", "| ---: | --- |"]
    for item in unref["items"]:
        lines.append(f"| {human(item['bytes'])} | `{item['path']}` |")

    lines += ["", "## 4. Dossiers présents dans le dépôt mais exclus de l'export", "",
              "Filtres d'exclusion des presets : "
              + "; ".join(f"`{value}`" for value in preset_excludes) + ".", "",
              "| Dossier | Taille sur disque |", "| --- | ---: |"]
    for name, size in sorted(dev_only.items(), key=lambda kv: kv[1], reverse=True):
        lines.append(f"| `{name}/` | {human(size)} |")

    lines += ["", "## 5. Paquets Android et exécutables présents", "",
              "| Paquet | Taille |", "| --- | ---: |"]
    for item in report["binaries"]:
        lines.append(f"| `{item['path']}` | {human(item['bytes'])} ({item['bytes']} o) |")
    lines += ["", "### Répartition des archives Android (octets compressés dans le ZIP)", ""]
    for archive in archives:
        lines.append(f"#### `{archive['path']}` — {human(archive['bytes'])}")
        if archive.get("error"):
            lines.append(f"- Lecture impossible : {archive['error']}")
            continue
        lines.append("- Par architecture : " + (", ".join(
            f"`{abi}` {human(size)}" for abi, size in archive["abiCompressedBytes"].items())
            or "aucune bibliothèque native détectée"))
        lines.append("- Par groupe : " + ", ".join(
            f"`{group}` {human(size)}" for group, size in archive["groupsCompressedBytes"].items()))
        lines.append("- Téléchargement par architecture : les AAB utilisent les "
                     "modules dynamiques Play ; le poids réel téléchargé dépend de "
                     "l'architecture et de la densité de l'appareil et doit être mesuré "
                     "avec `bundletool get-size total` ou sur Google Play.")
        lines.append("")

    lines += ["## 6. Pistes d'optimisation priorisées", "",
              "1. Après vérification manuelle des références et un test de rendu, "
              "traiter les doublons exacts et les gros médias réellement inutilisés : "
              "gain sans perte de qualité visible.",
              "2. Pour les textures HD, conserver le PNG pour les interfaces nettes et "
              "évaluer WebP/ETC2/ASTC pour les planches d'ennemis sur Android ; valider "
              "chaque conversion par comparaison visuelle et sur appareil.",
              "3. Les vidéos et musiques sont déjà en formats compressés (OGV/MP3) : "
              "ne pas les réencoder sans mesure d'audience ni test de qualité.",
              "4. `docs/`, `tools/`, `build/`, `android/` et les dossiers de travail APK "
              "sont exclus des presets : ils ne pèsent pas dans l'APK/AAB mais occupent "
              "le dépôt et le disque de développement.",
              "5. Aucun gain mémoire ou de téléchargement n'est déclaré sans mesure "
              "sur un appareil Android réel."]
    (ROOT / "docs" / "APP-WEIGHT-REPORT.md").write_text(
        "\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"Rapport écrit : {len(files)} fichiers, {human(scan['totalBytes'])}, "
          f"{len(duplicates)} doublons, {len(unreferenced)} candidats non référencés.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
