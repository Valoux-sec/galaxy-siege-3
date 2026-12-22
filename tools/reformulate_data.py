#!/usr/bin/env python3
"""Reformule les données de Data/ dans un schéma propre au projet.

Le script transforme les fichiers hérités (classes AS3, noms de symboles,
métadonnées d'extraction) en catalogue projet :
- classes et objets renommés dans un espace de noms neutre ;
- noms de textures, sons, symboles et pièces remplacés par des identifiants
  séquentiels du projet ;
- métadonnées d'extraction retirées ;
- manifeste régénéré avec les compteurs et les empreintes des sorties.

Les valeurs de jeu (géométrie, règles, équilibrage, textes) et les chemins
d'assets existants sont conservés. Le script est idempotent : relancé sur des
données déjà reformulées, il réécrit les mêmes fichiers et le manifeste.
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "Data"

OUTPUT_FILES = (
    ("registry", "class_registry.json"),
    ("scenes", "scenes.json"),
    ("objects", "objects.json"),
    ("textures", "textures.json"),
    ("symbols", "symbols.json"),
    ("sounds", "sounds.json"),
    ("fonts", "fonts.json"),
    ("texts", "texts.json"),
    ("textsFr", "texts_fr.json"),
    ("modules", "modules.json"),
    ("enemies", "enemies.json"),
    ("levels", "levels.json"),
    ("generatorParts", "generator_parts.json"),
    ("shipModules", "ship_modules.json"),
)

SPECIAL_OBJECT_KEYS = {
    "enemyHand_1": "alien_arm_1",
    "enemyHand_2": "alien_arm_2",
    "enemyHand_3": "alien_arm_3",
    "enemyHand_4": "alien_arm_4",
    "lair_i_p2": "base_interior_b",
    "lair_i_t": "base_interior_taker",
    "lair_i_p": "base_interior_a",
    "lair_i_p3": "base_interior_c",
    "lair_i_p4": "base_interior_d",
    "lair_i_p5": "base_interior_e",
    "alien_d": "alien_drifter",
    "alien_L": "alien_small_body",
    "alien_M": "alien_medium_body",
    "alien_B": "alien_large_body",
    "UIpanel": "interface_panel",
}

PART_RENAMES = {
    "_ship_detail_s": "turret_detail",
    "_rocket_details": "rocket_detail",
    "_alien_details1": "alien_detail",
    "_enemy_spike": "enemy_spike",
    "_enemy_eye": "enemy_eye",
    "_enemy_jaws": "enemy_jaws",
    "_enemy_hand": "enemy_hand",
    "_enemy_neck": "enemy_neck",
    "_module_base2": "module_frame",
    "_module_fire": "module_fire",
    "_hp_back_bg": "hp_bar_frame",
}

# Anciens noms d'objets encore présents dans attrs.name/effectName des graphes
# déjà convertis. Chaque valeur est la clé neutre correspondante d'objects.json.
NODE_NAME_RENAMES = {
    "aust_dialog": "object_023",
    "enginer_dialog": "object_071",
    "lair_link": "object_108",
    "scoresUI": "object_052",
    "alertPointerR": "object_065",
    "res_aust": "object_004",
    "res_R": "object_095",
    "res_G": "object_029",
    "res_B": "object_008",
    "res_cont": "object_035",
    "res_enginer": "object_036",
    "circle": "object_032",
    "star": "object_027",
    "contBtn": "object_083",
    "eff_e": "object_025",
}

PRICE_NOTE = "Prix déterminé par la règle de croissance, sans tirage aléatoire."
MODULES_NOTES = {
    "growth": "Deux pas aléatoires par niveau, graine initiale dérivée du type de module.",
    "order": "L'ordre des paramètres est significatif pour le calcul des pas.",
    "premium": "Types 1, 2, 3 et 36 signalés premium ; aucune acquisition n'est définie dans le projet.",
}
LEVEL_BALANCE_MODEL = "Simulation d'équilibrage du projet et calcul reproductible des modificateurs."
LEVEL_BALANCE_NOTE = (
    "Modificateurs ciblés appliqués à l'apparition des ennemis et aux parties du boss, "
    "arrondis par excès (espions et cœur non mis à l'échelle) ; 1,0 = règles de base. "
    "Difficulté = P50(pression) × racine(P50(temps de destruction) / 120 s). "
    "Seuils : D > 5,5 (difficile), D < 0,20 après le niveau 60 (facile), "
    "occurrences 2 et 3 des groupes d'archétypes répétés 3 fois (variation)."
)


def load(name: str):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def save(name: str, payload) -> None:
    text = json.dumps(payload, ensure_ascii=False, indent=1) + "\n"
    (DATA / name).write_bytes(text.encode("utf-8"))


def snake(value: str) -> str:
    out = []
    for index, char in enumerate(value):
        if char.isupper() and index:
            previous = value[index - 1]
            following = value[index + 1] if index + 1 < len(value) else ""
            if previous.islower() or (previous.isupper() and following.islower()):
                out.append("_")
        out.append(char.lower())
    return "".join(out)


def neutral_class(old: str) -> str:
    if old == "Star":
        return "reborn.world.star"
    if old == "Galaxy":
        return "reborn.world.galaxy"
    if old.startswith("gameObjects.scenes."):
        return "reborn.screen." + snake(old[len("gameObjects.scenes."):])
    if old.startswith("gameObjects."):
        return "reborn.actor." + snake(old[len("gameObjects."):])
    if old.startswith("engine.achievements."):
        return "reborn.panel." + snake(old[len("engine.achievements."):])
    if old.startswith("engine.tween."):
        return "reborn.motion." + snake(old[len("engine.tween."):])
    if old.startswith("engine.triggers."):
        return "reborn.rule." + snake(old[len("engine.triggers."):])
    if old.startswith("engine."):
        return "reborn.core." + snake(old[len("engine."):])
    return "reborn.other." + snake(old)


def build_object_map(legacy_objects: dict) -> dict[str, str]:
    mapping: dict[str, str] = {}
    counter = 0
    for key in legacy_objects:
        if key in SPECIAL_OBJECT_KEYS:
            mapping[key] = SPECIAL_OBJECT_KEYS[key]
        else:
            counter += 1
            mapping[key] = "object_%03d" % counter
    return mapping


def clean_node(node: dict, object_map: dict[str, str]) -> dict:
    result: dict = {}
    for key, value in node.items():
        if key == "classId":
            continue
        if key == "class" and isinstance(value, str):
            result[key] = neutral_class(value)
            continue
        if key == "attrs" and isinstance(value, dict):
            attrs = dict(value)
            attrs.pop("tl", None)
            attrs.pop("onMobile", None)
            attrs.pop("onNotMobile", None)
            attrs.pop("callOnEnd", None)
            attrs.pop("callForModule", None)
            attrs.pop("onTakeCall", None)
            if "onClick" in attrs:
                handler = attrs.pop("onClick")
                if isinstance(handler, str) and "moreGames" in handler:
                    attrs["action"] = "more_games"
            for field in ("name", "effectName"):
                value = attrs.get(field)
                if isinstance(value, str):
                    if value in object_map:
                        attrs[field] = object_map[value]
                    elif value in NODE_NAME_RENAMES:
                        attrs[field] = NODE_NAME_RENAMES[value]
            ref = attrs.get("libReference")
            if isinstance(ref, str) and ref in object_map:
                attrs["libReference"] = object_map[ref]
            result[key] = attrs
            continue
        if key == "children" and isinstance(value, list):
            result[key] = [clean_node(child, object_map) for child in value]
            continue
        result[key] = value
    return result


def rename_node_names(node) -> None:
    """Neutralise les noms d'objets hérités dans attrs.name/effectName."""
    if isinstance(node, dict):
        attrs = node.get("attrs")
        if isinstance(attrs, dict):
            for field in ("name", "effectName"):
                value = attrs.get(field)
                if isinstance(value, str) and value in NODE_NAME_RENAMES:
                    attrs[field] = NODE_NAME_RENAMES[value]
        for key, value in node.items():
            if key != "attrs":
                rename_node_names(value)
    elif isinstance(node, list):
        for item in node:
            rename_node_names(item)


def rewrite_price_notes(entry: dict) -> None:
    price = entry.get("price")
    if isinstance(price, dict) and "note" in price:
        price["note"] = PRICE_NOTE


def reformulate() -> None:
    # --- Registre des classes et graphes de scènes/objets -------------------
    registry = load("class_registry.json")
    scenes_raw = load("scenes.json")
    objects_raw = load("objects.json")
    legacy_objects = objects_raw.get("objects", {}) if "schema" not in objects_raw else {}
    if legacy_objects:
        object_map = build_object_map(legacy_objects)
    else:
        object_map = {}

    if "schema" not in registry:
        classes = sorted({neutral_class(value) for value in registry.values()})
        save("class_registry.json", {
            "schema": "reborn.class-registry/1",
            "description": "Classes du projet utilisées par les scènes et les objets.",
            "classes": classes,
        })
    else:
        save("class_registry.json", {
            "schema": "reborn.class-registry/1",
            "description": "Classes du projet utilisées par les scènes et les objets.",
            "classes": sorted(set(registry.get("classes", []))),
        })

    if "schema" not in scenes_raw:
        scenes = {
            name: clean_node(scene, object_map)
            for name, scene in scenes_raw.get("scenes", {}).items()
        }
    else:
        scenes = scenes_raw.get("scenes", {})
    rename_node_names(scenes)
    save("scenes.json", {
        "schema": "reborn.scene-graph/1",
        "description": "Graphe des scènes : classes, attributs de rendu et enfants.",
        "scenes": scenes,
    })

    if "schema" not in objects_raw:
        objects = {}
        for old_key, obj in legacy_objects.items():
            new_key = object_map[old_key]
            cleaned = clean_node(obj, object_map)
            # Conserver class en tête comme dans le format de graphe.
            ordered = {}
            if "class" in cleaned:
                ordered["class"] = cleaned.pop("class")
            ordered["key"] = new_key
            ordered["name"] = new_key
            for field, value in cleaned.items():
                if field not in ("key", "name"):
                    ordered[field] = value
            objects[new_key] = ordered
    else:
        objects = objects_raw.get("objects", {})
    rename_node_names(objects)
    save("objects.json", {
        "schema": "reborn.object-graph/1",
        "description": "Graphes d'objets réutilisables (composants de scènes et d'effets).",
        "objects": objects,
    })

    # --- Textures ------------------------------------------------------------
    textures_raw = load("textures.json")
    if "schema" not in textures_raw:
        textures = {}
        for key, value in textures_raw.get("textures", {}).items():
            entry = {
                "name": "texture_%03d" % int(key),
                "rect": value.get("rect"),
                "mid": value.get("mid"),
                "sprite": None,
            }
            sprite = value.get("sprite")
            if isinstance(sprite, dict):
                entry["sprite"] = {
                    "dir": sprite.get("dir"),
                    "frames": sprite.get("frames"),
                    "size": sprite.get("size"),
                }
            textures[str(key)] = entry
    else:
        textures = textures_raw.get("textures", {})
    save("textures.json", {
        "schema": "reborn.texture-atlas/1",
        "description": "Descripteurs de textures : rectangles logiques, ancrages et dossiers de frames.",
        "textures": textures,
    })

    # --- Symboles ------------------------------------------------------------
    symbols_raw = load("symbols.json")
    if "schema" not in symbols_raw:
        symbols = []
        for index, value in enumerate(symbols_raw.get("symbols", []), 1):
            old_name = str(value.get("name", ""))
            if value.get("spriteDir"):
                kind = "sprite"
            elif old_name.startswith(("Snd_", "Mus_", "And_")):
                kind = "audio"
            else:
                kind = "resource"
            entry = {
                "index": index,
                "kind": kind,
                "frames": int(value.get("frames", 0)),
            }
            if "size" in value:
                entry["size"] = value["size"]
            symbols.append(entry)
    else:
        symbols = symbols_raw.get("symbols", [])
    save("symbols.json", {
        "schema": "reborn.symbol-index/1",
        "description": "Inventaire neutre des ressources déclarées (type, frames, taille).",
        "symbols": symbols,
    })

    # --- Sons ----------------------------------------------------------------
    sounds_raw = load("sounds.json")
    if "schema" not in sounds_raw:
        sounds = []
        for value in sounds_raw.get("sounds", []):
            index = int(value.get("index", 0))
            sounds.append({
                "index": index,
                "name": "audio_%02d" % index,
                "file": value.get("file", ""),
                "music": bool(value.get("music", False)),
            })
    else:
        sounds = sounds_raw.get("sounds", [])
    save("sounds.json", {
        "schema": "reborn.audio-catalog/1",
        "description": "Catalogue audio : index de lecture, identifiant de piste et fichier importable.",
        "sounds": sounds,
    })

    # --- Textes --------------------------------------------------------------
    texts_raw = load("texts.json")
    languages = texts_raw.get("languages", {})
    save("texts.json", {
        "schema": "reborn.text-dictionary/1",
        "description": "Libellés communs du jeu (anglais et russe) ; le français est dans Data/texts_fr.json.",
        "keyCount": len(languages.get("default", {})),
        "languages": languages,
    })

    # --- Modules -------------------------------------------------------------
    modules_raw = load("modules.json")
    types = modules_raw.get("types", {})
    for entry in types.values():
        if isinstance(entry, dict):
            rewrite_price_notes(entry)
    modules_out = {
        "schema": "reborn.module-rules/1",
        "description": "Règles des 20 types de modules : prix, croissance, visuel et paramètres.",
        "types": types,
        "startingUnlocks": modules_raw.get("startingUnlocks", []),
        "premiumUnlocks": modules_raw.get("premiumUnlocks", []),
        "premiumPricesUsdByLevel": modules_raw.get("premiumPricesUsdByLevel", []),
        "purchaseModel": "Aucun achat intégré : les modules premium sont documentés sans acquisition définie.",
        "crafted": modules_raw.get("crafted", {}),
        "notes": MODULES_NOTES,
    }
    save("modules.json", modules_out)

    # --- Ennemis -------------------------------------------------------------
    enemies_raw = load("enemies.json")
    enemies_out = {
        "schema": "reborn.enemy-rules/1",
        "description": "Paramètres de tailles, de génération et de vagues des ennemis.",
    }
    for key, value in enemies_raw.items():
        if key == "schema":
            continue
        if key == "sizes" and isinstance(value, dict) and object_map:
            sizes = {}
            for size_key, size in value.items():
                entry = dict(size)
                if entry.get("sprite") in object_map:
                    entry["sprite"] = object_map[entry["sprite"]]
                sizes[size_key] = entry
            enemies_out["sizes"] = sizes
        elif key != "description":
            enemies_out[key] = value
    save("enemies.json", enemies_out)

    # --- Niveaux -------------------------------------------------------------
    levels_raw = load("levels.json")
    levels_out: dict = {
        "schema": "reborn.level-rules/1",
        "description": "Règles de progression, économie, port et équilibrage des 128 niveaux.",
    }
    for key, value in levels_raw.items():
        if key in ("schema", "description"):
            continue
        if key == "saveSchema" and isinstance(value, dict):
            save_schema = {
                "version": value.get("version"),
                "defaults": value.get("defaults"),
                "keys": value.get("keys"),
            }
            levels_out[key] = save_schema
        elif key == "balance" and isinstance(value, dict):
            balance = {
                "version": value.get("version"),
                "model": LEVEL_BALANCE_MODEL,
                "indexBase": value.get("indexBase"),
                "note": LEVEL_BALANCE_NOTE,
                "overrides": value.get("overrides", {}),
            }
            levels_out[key] = balance
        else:
            levels_out[key] = value
    save("levels.json", levels_out)

    # --- Pièces des générateurs ---------------------------------------------
    parts_raw = load("generator_parts.json")
    if "schema" not in parts_raw:
        base_textures = {}
        for key, value in parts_raw.get("baseTextures", {}).items():
            entry = {
                "dir": value.get("dir"),
                "rect": value.get("rect"),
                "mid": value.get("mid"),
                "childCalls": value.get("childCalls", 0),
                "frames": [],
            }
            if "bodyOrigin" in value:
                entry["bodyOrigin"] = value["bodyOrigin"]
            for frame in value.get("frames", []):
                entry["frames"].append({
                    field: frame[field]
                    for field in ("frame", "file", "size", "origin")
                    if field in frame
                })
            base_textures[str(key)] = entry
        parts = {}
        for old_key, value in parts_raw.get("parts", {}).items():
            new_key = PART_RENAMES.get(old_key, old_key.lstrip("_") or old_key)
            parts[new_key] = {
                "dir": value.get("dir"),
                "frames": [
                    {
                        field: frame[field]
                        for field in ("frame", "file", "size", "origin")
                        if field in frame
                    }
                    for frame in value.get("frames", [])
                ],
            }
    else:
        base_textures = parts_raw.get("baseTextures", {})
        parts = parts_raw.get("parts", {})
    save("generator_parts.json", {
        "schema": "reborn.generator-parts/1",
        "description": "Ancrages et frames des pièces de composition des armes, modules et aliens.",
        "notes": [
            "Origines calculées à partir des dimensions des frames et des transformations de placement.",
            "childCalls compte les appels de tirage aléatoire des enfants de la base ; bodyOrigin est le point de mise à l'échelle du corps.",
        ],
        "baseTextures": base_textures,
        "parts": parts,
    })

    # --- Catalogue des modules ----------------------------------------------
    ship_raw = load("ship_modules.json")
    ship_types = ship_raw.get("types", {})
    for entry in ship_types.values():
        if isinstance(entry, dict):
            rewrite_price_notes(entry)
    save("ship_modules.json", {
        "schema": "reborn.ship-modules/1",
        "source": {
            "modules": "Data/modules.json",
            "levels": "docs/module_stats.json#stats.<type>.B",
            "growth": "Modèle de croissance par type et par niveau.",
        },
        "variant": "B",
        "calculated": bool(ship_raw.get("calculated", True)),
        "warning": (
            "Niveau 1 de référence ; niveaux supérieurs calculés avec la variante B "
            "(arithmétique entière non signée) et à confirmer sur appareil."
        ),
        "grid": ship_raw.get("grid", {}),
        "typeOrder": ship_raw.get("typeOrder", []),
        "types": ship_types,
    })

    # --- Manifeste -----------------------------------------------------------
    fonts = load("fonts.json").get("fonts", [])
    texts_fr = load("texts_fr.json")
    counts = {
        "scenes": len(scenes),
        "objects": len(objects),
        "textures": len(textures),
        "texturesWithSprite": sum(
            1 for value in textures.values()
            if isinstance(value, dict) and isinstance(value.get("sprite"), dict)
        ),
        "symbols": len(symbols),
        "sounds": len(sounds),
        "fonts": len(fonts),
        "modules": len(types),
        "textKeys": {
            "default": len(languages.get("default", {})),
            "fr": len(texts_fr),
            "ru": len(languages.get("ru", {})),
        },
    }
    outputs = {}
    for output_key, filename in OUTPUT_FILES:
        path = DATA / filename
        raw = path.read_bytes()
        outputs[output_key] = {
            "file": filename,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        }
    save("manifest.json", {
        "schema": "reborn.data-manifest/1",
        "generator": "tools/reformulate_data.py",
        "project": "Galaxy Siege: Reborn",
        "counts": counts,
        "outputs": outputs,
        "notes": [
            "Catalogue de données du projet Galaxy Siege: Reborn.",
            "Identifiants de classes, d'objets, de sons et de symboles propres au projet.",
            "Les chemins de ressources référencent les fichiers existants de assets/.",
            "Le français est une traduction du projet dans Data/texts_fr.json.",
            "Les règles de jeu et les valeurs numériques sont conservées sans altération.",
        ],
    })


if __name__ == "__main__":
    reformulate()
    print("Data/ reformulé : 13 fichiers JSON et manifeste régénérés.")
