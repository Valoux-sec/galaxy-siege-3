"""Etape 0 — convertit les donnees extraites de l'APK en Data/*.json.

Entrees  : apk-work/extract/data/  (blobs DefineBinaryData, polices, symboles)
           apk-work/decompiled/    (sprites, sons)
Sorties  : Data/*.json + Data/control/index.html (rendu de controle)

Le script est deterministe et idempotent : aucune date n'est ecrite, les
fichiers sont tries, et Data/manifest.json contient les empreintes SHA-256.

Usage :
    python tools/convert_apk.py
    python tools/convert_apk.py --extract    # relance FFDec si necessaire

Le script est archivé : il refuse de réécrire Data/ lorsque le schéma projet
(reborn.*) est en place ; tools/reformulate_data.py produit ce schéma.
"""
from __future__ import annotations

import argparse
import csv
import glob
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gs3modules import module_records  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
EXTRACT = ROOT / "apk-work" / "extract" / "data"
DECOMPILED = ROOT / "apk-work" / "decompiled"
DATA = ROOT / "Data"
CONTROL = DATA / "control"

SOURCE_APK = ROOT / "galaxy-siege-3.apk"
SOURCE_SWF = ROOT / "apk-work" / "apk" / "assets" / "Executorandroid.swf"
FRENCH_OVERLAY = DATA / "texts_fr.json"

# Corrections de fond conservées dans le générateur : le texte de l'APK
# annonce le niveau 10 alors que le trophée UPGRADE20 est accordé au niveau 20.
TEXT_CORRECTIONS = {
    "default": {
        "AG_UPGRADE20": "for upgrade weapon 20 level",
        "AN_UPGRADE20": "upgrade weapon 20 level",
    },
    "ru": {
        "AG_UPGRADE20": "за улучшение оружия до 20 уровня",
        "AN_UPGRADE20": "улучшите оружие до 20 уровня",
    },
    "fr": {
        "AG_UPGRADE20": "pour avoir amélioré une arme au niveau 20",
        "AN_UPGRADE20": "améliorer une arme au niveau 20",
    },
}


# --------------------------------------------------------------------------
# Utilitaires
# --------------------------------------------------------------------------
def blob(prefix: str) -> Path:
    matches = sorted(glob.glob(str(EXTRACT / "binaryData" / (prefix + "*"))))
    if not matches:
        raise SystemExit(
            f"Donnee introuvable : {prefix}*\n"
            "Lancez d'abord :\n"
            "  java -jar tools/ffdec/ffdec.jar -export binaryData,symbolClass,font "
            "apk-work/extract/data apk-work/apk/assets/Executorandroid.swf\n"
            "  java -jar tools/ffdec/ffdec.jar -export script,image,shape,sprite,sound "
            "apk-work/decompiled apk-work/apk/assets/Executorandroid.swf"
        )
    return Path(matches[0])


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def typed(value: str):
    """Convertit une valeur d'attribut XML en type JSON (nombre, bool, chaine)."""
    low = value.strip()
    if low == "true":
        return True
    if low == "false":
        return False
    if re.fullmatch(r"-?\d+", low):
        return int(low)
    if re.fullmatch(r"-?\d*\.\d+(?:[eE][-+]?\d+)?", low) or re.fullmatch(r"-?\d+[eE][-+]?\d+", low):
        num = float(low)
        return None if num != num else num  # NaN -> null
    if low.lower() == "nan":
        return None
    return value


def png_size(path: Path):
    with open(path, "rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return list(struct.unpack(">II", head[16:24]))


def write_json(name: str, payload) -> dict:
    DATA.mkdir(parents=True, exist_ok=True)
    path = DATA / name
    text = json.dumps(payload, ensure_ascii=False, indent=1, sort_keys=False)
    path.write_text(text + "\n", encoding="utf-8")
    return {"file": name, "bytes": path.stat().st_size, "sha256": sha256(path)}


# --------------------------------------------------------------------------
# Parsers
# --------------------------------------------------------------------------
def class_registry() -> dict:
    root = ET.parse(blob("7_classes")).getroot()
    return {str(item.get("id")): item.get("cn") for item in root.iter("item") if item.get("id")}


def node_json(element: ET.Element, classes: dict) -> dict:
    attrs = {k: typed(v) for k, v in element.attrib.items()}
    cid = attrs.pop("classID", None)
    node = {
        "class": classes.get(str(cid), str(cid)),
        "classId": cid,
    }
    key = attrs.pop("ueuaaie", None)
    if key:
        node["key"] = key
    node["attrs"] = attrs
    children = [node_json(child, classes) for child in element if child.tag == "node"]
    if children:
        node["children"] = children
    return node


def parse_scenes(classes: dict) -> dict:
    root = ET.parse(blob("5_scenes")).getroot()
    scenes = {}
    history = 0
    for element in root:
        key = element.get("ueuaaie") or ""
        if key.startswith("HISTORY"):
            history += 1
            continue
        entry = node_json(element, classes)
        entry["name"] = key
        scenes[key] = entry
    return {"scenes": scenes, "historyEntriesExcluded": history}


def parse_objects(classes: dict) -> dict:
    root = ET.parse(blob("8_objects")).getroot()
    objects = {}
    for element in root:
        entry = node_json(element, classes)
        key = entry.get("key") or entry["attrs"].get("name") or f"object-{len(objects)}"
        entry["name"] = key
        objects[key] = entry
    return {"objects": objects}


def parse_greest() -> dict:
    root = ET.parse(blob("1_greest")).getroot()
    records = {}
    for item in root.iter("item"):
        if not item.get("id"):
            continue
        records[item.get("id")] = {
            "name": item.get("cn"),
            "rect": {"x": typed(item.get("x", "0")), "y": typed(item.get("y", "0")),
                     "w": typed(item.get("w", "0")), "h": typed(item.get("h", "0"))},
            "mid": {"x": typed(item.get("mx", "0")), "y": typed(item.get("my", "0"))},
        }
    return {"textures": records, "prefixes": root.get("prefixes")}


def parse_symbols() -> dict:
    path = EXTRACT / "symbolClass" / "symbols.csv"
    rows = []
    with open(path, encoding="utf-8-sig", newline="") as f:
        for char_id, name in csv.reader(f, delimiter=";"):
            name = name.strip().strip('"')
            directories = sorted(glob.glob(str(DECOMPILED / "sprites" / f"DefineSprite_{char_id}_*")))
            frames = sorted(glob.glob(os.path.join(directories[0], "*.png"))) if directories else []
            entry = {
                "id": int(char_id),
                "name": name,
                "spriteDir": os.path.basename(directories[0]) if directories else None,
                "frames": len(frames),
            }
            if frames:
                entry["size"] = png_size(Path(frames[0]))
            rows.append(entry)
    rows.sort(key=lambda r: r["id"])
    return {"symbols": rows}


def attach_sprites(textures: dict, symbols: dict) -> int:
    by_name = {s["name"]: s for s in symbols["symbols"] if s["spriteDir"]}
    mapped = 0
    for texture in textures["textures"].values():
        symbol = by_name.get(texture["name"])
        if symbol:
            texture["sprite"] = {
                "charId": symbol["id"],
                "dir": symbol["spriteDir"],
                "frames": symbol["frames"],
                "size": symbol.get("size"),
            }
            mapped += 1
        else:
            texture["sprite"] = None
    return mapped


def parse_sounds(symbols: dict) -> dict:
    root = ET.parse(blob("2_sounds")).getroot()
    by_name = {s["name"]: s["id"] for s in symbols["symbols"]}
    files = {}
    for path in glob.glob(str(DECOMPILED / "sounds" / "*.mp3")):
        base = Path(path).name
        char_id, name = base.split("_", 1)
        files[name[:-4]] = (int(char_id), base, Path(path).stat().st_size)
    sounds = []
    for item in root.iter("item"):
        if not item.get("id"):
            continue
        name = item.get("cn")
        char_id, filename, size = files.get(name, (by_name.get(name), None, 0))
        sounds.append({
            "index": int(item.get("id")),
            "name": name,
            "charId": char_id,
            "file": filename,
            "bytes": size,
            "music": name.startswith("Mus_"),
        })
    sounds.sort(key=lambda s: s["index"])
    return {"sounds": sounds}


def parse_fonts(symbols: dict) -> dict:
    root = ET.parse(blob("4_fonts")).getroot()
    ttfs = sorted(glob.glob(str(EXTRACT / "fonts" / "*.ttf")))
    fonts = []
    for index, font in enumerate(root):
        ttf = ttfs[index] if index < len(ttfs) else None
        fonts.append({
            "id": int(font.get("id")),
            "texture": int(font.get("texture")),
            "glyphs": len(list(font)),
            "ttf": Path(ttf).name if ttf else None,
            "fontName": Path(ttf).name.split("_", 1)[1][:-4] if ttf else None,
        })
    return {"fonts": fonts}


def parse_texts() -> dict:
    raw = blob("3_text").read_text(encoding="utf-8-sig", errors="replace")
    markers = list(re.finditer(r"^#L_[A-Z_]+#:\s*(\S+)\s*$", raw, re.M))
    languages = {}
    for i, marker in enumerate(markers):
        name = marker.group(1)
        start = marker.end()
        end = markers[i + 1].start() if i + 1 < len(markers) else len(raw)
        section = raw[start:end]
        entries = {}
        for match in re.finditer(r"^#([A-Z0-9_:]+)\s*\n(.*?)(?=\n#|\Z)", section, re.M | re.S):
            entries[match.group(1)] = match.group(2).strip("\n").strip()
        languages[name] = entries
    return {"default": "default", "languages": languages}


# --------------------------------------------------------------------------
# Donnees de gameplay (constantes verifiees dans les scripts AS3)
# --------------------------------------------------------------------------
def gameplay_data() -> dict:
    return {
        "enemies": {
            "sizes": {
                "small": {"waveSize": 1, "sprite": "alien_L", "bounds": 15},
                "middle": {"waveSize": 8, "sprite": "alien_M", "bounds": 24},
                "big": {"waveSize": 64, "sprite": "alien_B", "bounds": 35},
            },
            "generation": {
                "wavePower": {"base": 0.05, "random": 0.3},
                "waveFrequency": {"base": 0.02, "random": 0.2},
                "hp": {"perWavePower": 1, "sizeDivisor": 2, "minSizeFactor": 1},
                "range": {"shooter": 80, "melee": 50},
                "shooterChance": 0.5,
                "kamikazeChance": 0.5,
                "damage": 1,
                "baseDelay": 180,
                "delayMultiplierPerStep": 0.95,
                "speed": 0.05,
                "attackSpeed": 0.05,
                "modifierCount": {"levelDivisor": 5},
                "modifiers": {
                    "damage": 1, "range": 10, "rangeMax": 250,
                    "speed": 0.02, "delayMultiplier": 0.95, "attackSpeed": 0.1,
                },
                "big": {"rangeBonus": 30, "damageBase": 6, "damageLevelDivisor": 4},
                "kamikazeDamageMultiplier": 2,
                "sizeSpeedDivisor": {"sqrt": True, "divisor": 2, "min": 1},
                "melee": {"launchSpeedMultiplier": 30, "friction": 0.95},
            },
            "waveSpawning": {
                "enemyCap": 130,
                "waveCount": {"base": 2, "random": 2},
                "wavePowerShare": 0.28,
                "spawnOrderByDistance": True,
                "composition": {"bigCost": 16, "middleCost": 4, "smallCost": 1},
            },
        },
        "levels": {
            "count": 128,
            "levelNumberFromX": True,
            "seed": {"x": 17, "y": 1825, "shift": 266226},
            "yBand": {"modulo": 5, "offset": -2},
            "map": {
                "cell": 50,
                "width": {"base": 18, "bonusMax": 8, "levelDivisor": 10},
                "height": {"base": 25, "sizeMax": 30, "randomExtra": True,
                           "cap": 128, "factor": 2},
                "perlin": {"octavesMin": 5, "octavesMax": 12, "threshold": 13},
                "edgeBias": True,
                "corridor": {"startRow": 4, "widthBase": 9, "widthBonus": 1},
                "tilesets": [26, 31, 35, 43],
                "autotile": {"bitmask": [1, 2, 4, 8], "isolatedVariant": 15},
            },
            "ship": {"startX": "W*25", "startY": "H*50-ship.height"},
            "lair": {"x": "W*25", "y": 825},
            "bounds": {"inset": 12},
            "waves": {
                "galaxyPower": {"base": 26, "perLevel": 20},
                "halvePowerChance": "Math.random() % level > 40",
                "wavePowerShare": 0.28,
            },
            "rewards": {
                "crystals": "10 + rand(7) + level/2 + level/10",
                "resourceKinds": ["res_C", "res_R", "res_G", "res_B"],
                "rareCrystalChance": 0.03,
                "fuelDrops": "min(4, level/2)",
                "guaranteedContainers": 1,
                "containerChance": 0.28,
            },
            "progression": {
                "unlockRule": "maxCompletedLevelNum >= level - 1",
                "firstLevel": 0,
                "finalLevel": 127,
                "mapSpacing": {"x": 210, "y": 120},
                "mapWindow": {"cols": 9, "rows": 5},
            },
            "economy": {
                "startCrystals": 0,
                "startPortSize": 13,
                "startEngineers": 3,
                "maxPortSize": 45,
                "sellRefund": 0.5,
                "crystalPacksExcluded": True,
            },
            "port": {
                "cols": 9,
                "rows": 5,
                "cell": 50,
                "unlockOrder": [
                    [44, 42, 40, 38, 37, 39, 41, 43, 45],
                    [35, 28, 26, 24, 22, 23, 25, 27, 36],
                    [33, 20, 14, 8, 3, 9, 15, 21, 34],
                    [31, 18, 12, 6, 2, 7, 13, 19, 32],
                    [29, 16, 10, 4, 1, 5, 11, 17, 30],
                ],
                "unlockRule": "unlockOrder[4 - cy][4 + cx] <= portSize",
            },
            "achievements": [
                {"id": "BUILD45", "nameKey": "A_BUILD45", "titleKey": "AN_BUILD45"},
                {"id": "KILL3BOSS", "nameKey": "A_KILL3BOSS", "titleKey": "AN_KILL3BOSS"},
                {"id": "SAVE20", "nameKey": "A_SAVE20", "titleKey": "AN_SAVE20"},
                {"id": "UPGRADE20", "nameKey": "A_UPGRADE20", "titleKey": "AN_UPGRADE20"},
                {"id": "WINNER", "nameKey": "A_WINNER", "titleKey": "AN_WINNER"},
            ],
            "saveSchema": {
                "version": 1,
                "defaults": {
                    "crystals": 0, "crystalsR": 1, "crystalsG": 1, "crystalsB": 1,
                    "portSize": 13, "engineers": 3,
                    "level": {"x": 0, "y": 0},
                    "completed": {"x": -1, "y": 0},
                    "maxCompleted": 0, "tries": 0, "score": 0,
                },
                "keys": [
                    "crystals", "crystalsR", "crystalsG", "crystalsB", "portSize",
                    "engineers", "level.x", "level.y", "completed.x", "completed.y",
                    "maxCompleted", "ship", "store", "unlocked", "containers",
                    "containerTaken", "premium", "seen", "achievements", "tries",
                    "score", "levels",
                ],
                "originalSharedObjectKeys": {
                    "crystals": "crystals", "crystalsR": "crystalsR",
                    "crystalsG": "crystalsG", "crystalsB": "crystalsB",
                    "portSize": "portSize", "engineers": "ingenersCount",
                    "ship": "SHIP", "store": "playerStore",
                    "unlocked": "UNLOCKEDMODULES", "containers": "CONTAINERS",
                    "tries": "triesCounter", "score": "score",
                },
            },
        },
    }


# --------------------------------------------------------------------------
# Rendu de controle
# --------------------------------------------------------------------------
def copy_viewer(scene_count: int, texture_total: int, mapped: int) -> dict:
    CONTROL.mkdir(parents=True, exist_ok=True)
    source = ROOT / "tools" / "control_viewer.html"
    target = CONTROL / "index.html"
    html = source.read_text(encoding="utf-8")
    html = html.replace("__SCENE_COUNT__", str(scene_count))
    html = html.replace("__TEXTURE_TOTAL__", str(texture_total))
    html = html.replace("__TEXTURE_MAPPED__", str(mapped))
    target.write_text(html, encoding="utf-8")
    return {"file": "control/index.html", "bytes": target.stat().st_size,
            "sha256": sha256(target)}


# --------------------------------------------------------------------------
# Main
# --------------------------------------------------------------------------
def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--extract", action="store_true",
                        help="relance les exports FFDec avant conversion")
    args = parser.parse_args()

    manifest_path = DATA / "manifest.json"
    if manifest_path.exists():
        try:
            schema = str(json.loads(manifest_path.read_text(encoding="utf-8")).get("schema", ""))
        except (OSError, ValueError):
            schema = ""
        if schema.startswith("reborn."):
            print(
                "Data/ utilise le schéma du projet ; convert_apk.py ne réécrit plus les fichiers reformulés.",
                file=sys.stderr,
            )
            return 1

    if args.extract:
        jar = ROOT / "tools" / "ffdec" / "ffdec.jar"
        swf = SOURCE_SWF
        if not jar.exists() or not swf.exists():
            raise SystemExit("FFDec ou SWF introuvable : extraction impossible.")
        subprocess.run(["java", "-jar", str(jar), "-export", "binaryData,symbolClass,font",
                        str(EXTRACT), str(swf)], check=True)
        subprocess.run(["java", "-jar", str(jar), "-export", "script,image,shape,sprite,sound",
                        str(DECOMPILED), str(swf)], check=True)

    classes = class_registry()
    scenes = parse_scenes(classes)
    objects = parse_objects(classes)
    textures = parse_greest()
    symbols = parse_symbols()
    mapped = attach_sprites(textures, symbols)
    sounds = parse_sounds(symbols)
    fonts = parse_fonts(symbols)
    texts = parse_texts()
    for language, corrections in TEXT_CORRECTIONS.items():
        if language == "fr":
            continue
        texts["languages"].get(language, {}).update(corrections)
    gameplay = gameplay_data()
    modules = module_records()

    DATA.mkdir(parents=True, exist_ok=True)
    french = (json.loads(FRENCH_OVERLAY.read_text(encoding="utf-8"))
              if FRENCH_OVERLAY.exists() else {})
    text_keys = {lang: len(entries) for lang, entries in texts["languages"].items()}
    if french:
        text_keys["fr"] = len(french)
    outputs = {}
    outputs.update({"registry": write_json("class_registry.json", classes)})
    outputs.update({"scenes": write_json("scenes.json", scenes)})
    outputs.update({"objects": write_json("objects.json", objects)})
    outputs.update({"textures": write_json("textures.json", textures)})
    outputs.update({"symbols": write_json("symbols.json", symbols)})
    outputs.update({"sounds": write_json("sounds.json", sounds)})
    outputs.update({"fonts": write_json("fonts.json", fonts)})
    outputs.update({"texts": write_json("texts.json", texts)})
    if french:
        outputs["textsFr"] = {
            "file": FRENCH_OVERLAY.name,
            "bytes": FRENCH_OVERLAY.stat().st_size,
            "sha256": sha256(FRENCH_OVERLAY),
        }
    outputs.update({"modules": write_json("modules.json", modules)})
    outputs.update({"enemies": write_json("enemies.json", gameplay["enemies"])})
    outputs.update({"levels": write_json("levels.json", gameplay["levels"])})
    outputs.update({"viewer": copy_viewer(len(scenes["scenes"]),
                                          len(textures["textures"]), mapped)})

    manifest = {
        "generator": "tools/convert_apk.py",
        "inputs": {
            "apk": {"file": SOURCE_APK.name, "sha256": sha256(SOURCE_APK),
                    "bytes": SOURCE_APK.stat().st_size} if SOURCE_APK.exists() else None,
            "swf": {"file": str(SOURCE_SWF.relative_to(ROOT)),
                    "sha256": sha256(SOURCE_SWF),
                    "bytes": SOURCE_SWF.stat().st_size} if SOURCE_SWF.exists() else None,
        },
        "counts": {
            "scenes": len(scenes["scenes"]),
            "historyEntriesExcluded": scenes["historyEntriesExcluded"],
            "objects": len(objects["objects"]),
            "textures": len(textures["textures"]),
            "texturesWithSprite": mapped,
            "symbols": len(symbols["symbols"]),
            "sounds": len(sounds["sounds"]),
            "fonts": len(fonts["fonts"]),
            "textKeys": text_keys,
            "modules": len(modules["types"]),
        },
        "outputs": outputs,
        "notes": [
            "Donnees issues de l'APK 1.1.0 (Adobe AIR) : aucune valeur inventee pour l'anglais et le russe.",
            "Le français est une traduction ajoutee par la reconstruction, dans Data/texts_fr.json.",
            "Les scènes HISTORY:* (états d'undo de l'éditeur) sont exclues.",
            "Les achats intégrés sont exclus : modules premium documentés, acquisition non définie.",
            "Rendu de contrôle : lancer un serveur local à la racine (python -m http.server).",
        ],
    }
    write_json("manifest.json", manifest)

    print("Data/ généré :")
    for key, value in manifest["counts"].items():
        print(f"  {key:24} {value}")
    print(f"  {'textures sans sprite':24} {len(textures['textures']) - mapped}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
