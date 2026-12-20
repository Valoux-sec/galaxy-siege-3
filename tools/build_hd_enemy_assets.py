#!/usr/bin/env python3
"""Reconstruit en haute définition l'art des aliens et le décor spatial.

Corps 33/36/38 : l'art HD 4x du dépôt est agrandi à 8x la frame d'origine
(suréchantillonnage Lanczos en alpha prémultiplié, sans liseré sombre).

Pièces assemblées et membres : ré-export vectoriel FFDec à 8x depuis le SWF
de l'APK. Ce ne sont donc pas des agrandissements de pixels : les formes
d'origine sont redessinées à la résolution demandée.

Planètes : Pic_mapStar (96) et les planètes de fond Space_p1/p2/p3
(28/29/30) sont régénérées par IA (tools/build_ai_assets.py et
tools/build_background_planets.py). Ces quatre entrées du manifeste sont
conservées telles quelles et aucun de ces sprites n'est exporté ici.

Sorties :
    assets/sprites/enemy_s.png, enemy_m.png, enemy_b.png   (corps 8x)
    assets/sprites/hd/<dir>/<n>.png                        (pièces 8x)
    assets/sprites/hd/manifest.json

Usage :
    py -3 tools/build_hd_enemy_assets.py
"""

from __future__ import annotations

import hashlib
import json
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
APK = ROOT / "galaxy-siege-3.apk"
SWF_ENTRY = "assets/Executorandroid.swf"
FFDEC = ROOT / "tools" / "ffdec" / "ffdec-cli.jar"
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
MANIFEST = HD_ROOT / "manifest.json"

# texture id : (chemin du corps, nom logique, échelle cible)
BODIES = {
    33: ("assets/sprites/enemy_s.png", "Enemy_s", 8),
    36: ("assets/sprites/enemy_m.png", "Enemy_m", 8),
    38: ("assets/sprites/enemy_b.png", "Enemy_b", 8),
}

# Pièces assemblées par TextureGenerator (noms de classes Flash).
# Les trois dernières servent aux tourelles générées (détails, barre de PV).
PARTS = {
    "_enemy_spike": 937,
    "_enemy_eye": 874,
    "_enemy_jaws": 912,
    "_ship_detail_s": 972,
    "_alien_details1": 826,
    "_hp_back_bg": 435,
}

# Membres dessinés par GameView pour le grand alien (textures 40 et 42).
LIMBS = {
    40: 281,
    42: 294,
}

# Entrées du manifeste produites ailleurs (planètes de fond régénérées par IA,
# Pic_mapStar régénérée par IA) : conservées sans être écrasées.
PRESERVED_KEYS = ("space:28", "space:29", "space:30", "space:96")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def upscale_rgba(source: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Agrandit une image RGBA sans halo sombre sur les bords transparents."""
    data = np.asarray(source.convert("RGBA")).astype(np.float32) / 255.0
    alpha = data[:, :, 3:4]
    premultiplied = np.concatenate([data[:, :, :3] * alpha, alpha], axis=2)
    temporary = Image.fromarray(
        (premultiplied * 255.0 + 0.5).clip(0, 255).astype(np.uint8), "RGBA")
    temporary = temporary.resize(size, Image.Resampling.LANCZOS)
    result = np.asarray(temporary).astype(np.float32) / 255.0
    alpha = result[:, :, 3:4]
    straight = np.where(alpha > 1e-6, result[:, :, :3] / np.maximum(alpha, 1e-6), 0.0)
    result = np.concatenate([straight, alpha], axis=2)
    pixels = (result * 255.0 + 0.5).clip(0, 255).astype(np.uint8)
    pixels[pixels[:, :, 3] < 3] = 0
    return Image.fromarray(pixels, "RGBA")


def extract_swf(destination: Path) -> Path:
    if not APK.exists():
        raise SystemExit(f"APK introuvable : {APK}")
    with zipfile.ZipFile(APK) as archive:
        archive.extract(SWF_ENTRY, destination)
    return destination / SWF_ENTRY


def export_sprites(swf: Path, ids: list[int], zoom: int, destination: Path) -> None:
    if not FFDEC.exists():
        raise SystemExit(f"FFDec introuvable : {FFDEC}")
    command = [
        "java", "-jar", str(FFDEC),
        "-format", "sprite:png",
        "-zoom", str(zoom),
        "-selectid", ",".join(str(entry) for entry in ids),
        "-export", "sprite", str(destination), str(swf),
    ]
    result = subprocess.run(command, capture_output=True, text=True, timeout=300)
    if result.returncode != 0:
        raise SystemExit(result.stdout[-2000:] + result.stderr[-2000:])


def copy_frames(source: Path, char_id: int, target: Path) -> list[dict]:
    matches = sorted(source.glob(f"DefineSprite_{char_id}_*"))
    if len(matches) != 1:
        raise SystemExit(f"dossier FFDec ambigu pour le sprite {char_id}")
    frames = sorted(matches[0].glob("*.png"), key=lambda path: int(path.stem))
    if not frames:
        raise SystemExit(f"aucune frame exportée pour {matches[0].name}")
    target.mkdir(parents=True, exist_ok=True)
    wanted = {frame.name for frame in frames}
    # Conserve les .import des frames réécrites : l'UID Godot reste stable et
    # les ressources déjà chargées ne sont pas réimportées.
    imports = {}
    for old in target.glob("*.import"):
        if old.name[:-7] in wanted:
            imports[old.name] = old.read_text(encoding="utf-8")
        old.unlink()
    for old in target.glob("*.png"):
        old.unlink()
    records = []
    for frame in frames:
        output = target / frame.name
        shutil.copyfile(frame, output)
        if output.name + ".import" in imports:
            (target / (output.name + ".import")).write_text(
                imports[output.name + ".import"], encoding="utf-8")
        with Image.open(output) as image:
            size = list(image.size)
        records.append({"file": frame.name, "size": size})
    return records


def main() -> int:
    records: dict[str, list[dict]] = {}
    with tempfile.TemporaryDirectory(prefix="gs3-hd-") as temporary:
        temp = Path(temporary)
        swf = extract_swf(temp)

        # Corps : 8x la frame logique, depuis l'art HD 4x du dépôt. Le script
        # est idempotent : un corps déjà à 8x est laissé tel quel.
        parts_data = json.loads((ROOT / "Data" / "generator_parts.json").read_text(
            encoding="utf-8"))
        for texture_id, (relative, name, scale) in BODIES.items():
            path = ROOT / relative
            logical = parts_data["baseTextures"][str(texture_id)]["frames"][0]["size"]
            target = (int(logical[0]) * scale, int(logical[1]) * scale)
            with Image.open(path) as source:
                old = list(source.size)
                if tuple(old) == target:
                    print(f"{name:10} déjà en {target[0]}x{target[1]}, inchangé")
                    result = source.copy()
                elif tuple(old) == (target[0] // 2, target[1] // 2):
                    result = upscale_rgba(source, target)
                    print(f"{name:10} {old[0]}x{old[1]} -> {target[0]}x{target[1]}")
                else:
                    raise SystemExit(
                        f"{name}: taille {old} inattendue (attendu {target} ou "
                        f"{target[0] // 2}x{target[1] // 2})")
            result.save(path, format="PNG", optimize=True)
            records[f"texture:{texture_id}"] = [{
                "source": relative, "oldSize": old, "size": list(result.size),
                "scale": scale, "method": "lanczos-upscale-4x-to-8x",
                "sha256": sha256(path),
            }]

        # Pièces et membres : ré-export vectoriel à 8x.
        zoom8: list[int] = list(PARTS.values()) + list(LIMBS.values())
        export_sprites(swf, sorted(set(zoom8)), 8, temp / "zoom8")

        groups: dict[str, int] = {}
        groups.update({name: char_id for name, char_id in PARTS.items()})
        groups.update({f"limb:{texture_id}": char_id for texture_id, char_id in LIMBS.items()})
        for key, char_id in groups.items():
            folder = "zoom8"
            sprite_dirs = sorted((temp / folder).glob(f"DefineSprite_{char_id}_*"))
            if not sprite_dirs:
                raise SystemExit(f"export absent pour {key} ({char_id})")
            directory = sprite_dirs[0].name
            target = HD_ROOT / directory
            frames = copy_frames(temp / folder, char_id, target)
            records[key] = [{
                "dir": directory,
                "frames": frames,
                "zoom": 8,
                "sha256": sha256(target / frames[0]["file"]),
            }]
            print(f"{key:12} {directory}: {len(frames)} frame(s) -> {target.relative_to(ROOT)}")

    # Entrées produites ailleurs : on les conserve pour qu'un nouveau passage
    # n'efface ni les planètes de fond ni Pic_mapStar régénérée par IA.
    if MANIFEST.is_file():
        try:
            existing = json.loads(MANIFEST.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            existing = {}
        for key in PRESERVED_KEYS:
            value = existing.get("records", {}).get(key)
            if value is not None:
                records[key] = value

    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps({
        "generator": "tools/build_hd_enemy_assets.py + tools/build_background_planets.py",
        "source": (
            "galaxy-siege-3.apk / assets/Executorandroid.swf ; "
            "planètes de fond régénérées par IA (docs/art-sources)"
        ),
        "note": (
            "Corps 33/36/38 : upscale 8x de l'art HD du dépôt. "
            "Pièces et membres : ré-export vectoriel FFDec à 8x. "
            "Planètes de fond Space_p1/p2/p3 : images originales générées par "
            "IA le 20 décembre 2026 (inspiration Space Arena, voir "
            "docs/ART-INSPIRATION-APK.md), détourées et normalisées par "
            "tools/build_background_planets.py (images 4x/8x). Pic_mapStar : "
            "planètes régénérées par IA, cadrage normalisé "
            "(tools/build_ai_assets.py, docs/ART-INSPIRATION-APK.md). Les "
            "images HD se dessinent à la taille logique de la frame d'origine."
        ),
        "records": records,
    }, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Manifeste : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
