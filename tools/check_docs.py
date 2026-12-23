#!/usr/bin/env python3
"""Contrôle automatique de la cohérence documentaire et du build courant.

Usage : python tools/check_docs.py

Vérifie :
- les compteurs des rapports et des tableaux (via tools/check_counters.py) ;
- la présence des fichiers de licence/notice et leur inclusion dans les
  presets d'export ;
- la grille LEVELS.md/levels.csv régénérée depuis docs/audit/levels.json ;
- les totaux et statuts publiés dans RELEASE, WINDOWS, RECETTE, BALANCE,
  FUNCTIONS, GAMEPLAY, ANOMALIES, LIMITATIONS, ANDROID, VISUAL et README ;
- les affirmations périmées (écrans absents, reset non fait, tests préchargés,
  sélecteur de langue ou notification de trophée annoncés absents, UPGRADE20
  annoncé inatteignable, recette humaine ou validation Android réelle
  annoncées exécutées) ;
- la vérité du code source (routes details/records, reset_after_win, animations
  de trophée/atelier, défilement carte, plafonds MAX_LEVELS, aucun preload de
  test dans main.gd, exclusions des presets release Windows/Android) ;
- les statuts structurés (sélecteur FR/EN/RU accessible, faisceaux du boss
  partiels dans GAMEPLAY/FUNCTIONS/COMPARAISON, cibles de presets distinctes) ;
- les artefacts Android présents : chemins, tailles et SHA-256 alignés dans
  ANDROID/COMPARAISON, absence d'APK debug ;
- si `GalaxySiege3.exe` est présent : taille et SHA-256 réels alignés dans
  RELEASE/WINDOWS/RECETTE, PCK embarqué sans script de test ni outil de dev ;
- la référence de parité ShipStats / balance_matrix (tools/ship_parity.py) ;
- le garde-fou visuel (tools/check_visual_guard.py).

Le contrôle ne modifie aucun fichier.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import os
import re
import struct
import subprocess
import sys
from pathlib import Path, PurePosixPath

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import balance_rules  # noqa: E402
import check_counters as counters_tool  # noqa: E402
import check_export_hygiene as hygiene  # noqa: E402
import check_visual_guard as visual_guard  # noqa: E402
import render_level_audit as level_audit_tool  # noqa: E402
import ship_parity  # noqa: E402


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def require(relative: str, needles: list[str], errors: list[str]) -> None:
    path = ROOT / relative
    if not path.is_file():
        errors.append(f"{relative}: fichier absent")
        return
    text = read(relative)
    folded = text.casefold()
    for needle in needles:
        if needle.casefold() not in folded:
            errors.append(f"{relative}: mention requise absente : {needle!r}")


def check_counter_tables(errors: list[str], report_dir: str | None = None) -> tuple[dict[str, int], int]:
    counts, problems, raw = counters_tool.read_reports(report_dir)
    errors.extend(problems)
    counters_tool.check_published_reports(counts, raw, errors)
    declared = counters_tool.app_suites()
    known = set(counters_tool.REPORTS)
    if not declared:
        errors.append("aucun flag --verify-* lu dans scripts/autoload/app.gd")
    elif declared != known:
        for suite in sorted(declared - known):
            errors.append(f"suite --verify-{suite} sans rapport mappé")
        for suite in sorted(known - declared):
            errors.append(f"rapport mappé sans suite --verify-{suite}")
    total = sum(counts[suite] for suite in counts)
    for document in counters_tool.DOCUMENTS:
        values, doc_total, doc_problems = counters_tool.read_document(document)
        errors.extend(doc_problems)
        for suite in known:
            if suite in values and suite in counts and values[suite] != counts[suite]:
                errors.append(
                    f"{document}: {suite} = {values[suite]}, rapport = {counts[suite]}"
                )
        if counts and doc_total is not None and doc_total != total:
            errors.append(f"{document}: total = {doc_total}, rapports = {total}")
        if counts and values and sum(values.values()) != total:
            errors.append(
                f"{document}: somme des lignes = {sum(values.values())}, rapports = {total}"
            )
    return counts, total


def check_level_audit_tables(errors: list[str]) -> None:
    source = ROOT / "docs" / "audit" / "levels.json"
    markdown = ROOT / "docs" / "audit" / "LEVELS.md"
    table = ROOT / "docs" / "audit" / "levels.csv"
    for path in (source, markdown, table):
        if not path.is_file():
            errors.append(f"{path.relative_to(ROOT)}: fichier absent")
            return
    try:
        data = json.loads(source.read_text(encoding="utf-8"))
        expected_markdown = level_audit_tool.markdown_text(data)
        expected_table = level_audit_tool.csv_text(data).replace("\r\n", "\n")
    except (OSError, ValueError, KeyError) as exc:
        errors.append(f"docs/audit/levels.json: illisible ({exc})")
        return

    def normalized(path: Path) -> str:
        return path.read_bytes().decode("utf-8").replace("\r\n", "\n")

    if normalized(markdown) != expected_markdown:
        errors.append(
            "docs/audit/LEVELS.md ne correspond pas à docs/audit/levels.json "
            "(relancer tools/render_level_audit.py)"
        )
    if normalized(table) != expected_table:
        errors.append(
            "docs/audit/levels.csv ne correspond pas à docs/audit/levels.json "
            "(relancer tools/render_level_audit.py)"
        )


def check_licenses(errors: list[str]) -> None:
    required = (
        "LICENSE",
        "THIRD_PARTY_NOTICES.md",
        "licenses/CC0-1.0.txt",
        "licenses/OFL-1.1-DaysOne.txt",
        "assets/fonts/OFL-DaysOne.txt",
        "VFX Free Pack/README.md",
        "assets/sprites/vfx/README.md",
    )
    for relative in required:
        if not (ROOT / relative).is_file():
            errors.append(f"{relative}: fichier absent")
    notice_path = ROOT / "THIRD_PARTY_NOTICES.md"
    if notice_path.is_file():
        notice = notice_path.read_text(encoding="utf-8").casefold()
        for needle in ("codemanu", "cc0 1.0", "myplayyard", "herocraft",
                       "days one", "sil open font license 1.1", "privé"):
            if needle not in notice:
                errors.append(
                    f"THIRD_PARTY_NOTICES.md: mention requise absente : {needle!r}"
                )
    presets = read("export_presets.cfg")
    include_lines = [line for line in presets.splitlines()
                     if line.startswith("include_filter=")]
    if len(include_lines) != 5:
        errors.append(
            f"export_presets.cfg: {len(include_lines)} include_filter, 5 attendus"
        )
    for index, line in enumerate(include_lines, start=1):
        for needle in ("LICENSE", "THIRD_PARTY_NOTICES.md", "licenses/*",
                       "assets/fonts/OFL-DaysOne.txt"):
            if needle not in line:
                errors.append(
                    f"export_presets.cfg: include_filter {index} omet {needle}"
                )


def check_stale_claims(errors: list[str]) -> None:
    current_docs = [
        "docs/TECHNICAL.md",
        "docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md",
        "docs/audit/RELEASE.md",
        "docs/audit/WINDOWS.md",
        "docs/audit/ANDROID.md",
        "docs/audit/VISUAL.md",
        "docs/audit/FUNCTIONS.md",
        "docs/audit/GAMEPLAY.md",
        "docs/audit/ANOMALIES.md",
        "docs/audit/LIMITATIONS.md",
        "docs/audit/STEP10-REGISTRY.md",
        "docs/audit/BALANCE.md",
        "docs/audit/RESOURCES.md",
        "docs/audit/README.md",
        "docs/audit/RECETTE.md",
    ]
    banned = [
        (r"details`?\s+et\s+`?records`?\s+absents", "details et records annoncés absents"),
        (r"`?details`?\s+absent", "details annoncé absent"),
        (r"reset final[^.\n]*(?:non fait|non appliqué|pas fait)", "reset final annoncé non fait"),
        (r"scripts de test sont préchargés", "tests préchargés annoncés"),
        (r"restent compilés dans\s+l'exe", "tests compilés dans l'exe annoncés"),
        (r"faisceaux[^\n]{0,40}alignés\s+(?:sur\s+)?(?:l')?AS3", "faisceaux annoncés alignés AS3"),
        (r"attaques du boss[^\n]{0,10}alignées", "attaques du boss annoncées alignées"),
        (r"logique des faisceaux[^\n]{0,40}alignée", "logique des faisceaux annoncée alignée"),
        (r"faisceaux, rayons et bras suivent", "faisceaux annoncés comme suivant l'AS3"),
        (r"logique des attaques est alignée", "attaques du boss annoncées alignées"),
        (r"faisceaux[^\n]{0,100}(?:conformes?|sans écart|suivent\s+les\s+classes\s+AS3)", "faisceaux annoncés conformes"),
        (r"59 IDs câblés", "ancien total d'IDs joués (59) annoncé"),
        (r"son 1 joué sans animation", "son 1 annoncé sans animation"),
        (r"volontairement limitée à 10", "plafond 10 annoncé pour toute la reconstruction"),
        (r"--verify-map-nav`?\s*\(103\)", "compteur map-nav périmé (103 au lieu de 113)"),
        (r"ignore 3,\s*9", "zones visuelles ignorées périmées"),
        (r"rawOk`?\s+conservent l'écart", "écart rawOk périmé"),
        (r"10/3/2/1", "plafonds abrégés 10/3/2/1 ambigus"),
        (r"3 pour le grappin", "plafond du grappin annoncé à 3"),
        (r"RU[^\n]{0,60}(?:inaccessible|invisibles?|non affich|jamais affich)", "RU annoncé inaccessible"),
        (r"(?:aucun|pas de)\s+sélecteur de langue", "absence de sélecteur de langue annoncée"),
        (r"(?:aucun|pas de)\s+changement de langue", "changement de langue annoncé absent"),
        (r"Localizer`?\s+existe mais", "Localizer annoncé inutilisé"),
        (r"aucun écran ne l'appelle", "Localizer annoncé non appelé"),
        (r"UPGRADE20`?\s+ne peut (?:donc )?jamais", "UPGRADE20 annoncé inatteignable"),
        (r"ne dépassent jamais le niveau 10", "plafond définitif au niveau 10 annoncé"),
        (r"APK release/debug", "APK debug annoncé présent"),
        (r"son 1 est joué sans la notification", "notification de trophée annoncée absente"),
        (r"animation de notification d'origine n'est pas reconstruite", "animation de notification annoncée absente"),
        (r"(?:session|recette) humaine (?:complète )?(?:a été )?(?:exécutée|réalisée|validée|réussie|terminée)", "recette humaine annoncée exécutée"),
        (r"(?:tests?|validation) Android réels? (?:a été |sont )?(?:exécutés?|validés?|réussis?)", "validation Android réelle annoncée exécutée"),
    ]
    for document in current_docs:
        path = ROOT / document
        if not path.is_file():
            errors.append(f"{document}: fichier absent")
            continue
        text = read(document)
        for pattern, label in banned:
            if re.search(pattern, text, flags=re.IGNORECASE):
                errors.append(f"{document}: mention périmée ({label})")


def check_source_truth(errors: list[str]) -> None:
    router = read("scripts/autoload/router.gd")
    for needle in (
        '"details": "res://scenes/details.tscn"',
        '"records": "res://scenes/records.tscn"',
    ):
        if needle not in router:
            errors.append(f"router.gd: route absente {needle}")
    for scene in ("scenes/details.tscn", "scenes/records.tscn"):
        if not (ROOT / scene).is_file():
            errors.append(f"{scene}: fichier absent")

    winroom = read("scripts/menu/winroom_screen.gd")
    ship_state = read("scripts/ship/ship_state.gd")
    if "state.reset_after_win()" not in winroom:
        errors.append("winroom_screen.gd: reset_after_win() non appelé")
    if "func reset_after_win()" not in ship_state:
        errors.append("ship_state.gd: reset_after_win() absent")

    trophy = read("scripts/menu/trophy_overlay.gd")
    for needle in ("func show_trophy_achieved", "_auto_scroll_timer", "Audio.play_sfx(1)"):
        if needle not in trophy:
            errors.append(f"trophy_overlay.gd: {needle!r} absent")
    if "_fly_texts" not in read("scripts/craft/craft_overlay.gd"):
        errors.append("craft_overlay.gd: _fly_texts absent")
    if "_scroll_continuous" not in read("scripts/progression/map_overlay.gd"):
        errors.append("map_overlay.gd: _scroll_continuous absent")

    catalog = re.sub(r"\s+", " ", read("scripts/ship/module_catalog.gd"))
    if "const MAX_LEVELS := {50: 38, 55: 3, 56: 1, 57: 3}" not in catalog:
        errors.append("module_catalog.gd: MAX_LEVELS inattendu")
    if "const DEFAULT_MAX_LEVEL := 20" not in catalog:
        errors.append("module_catalog.gd: DEFAULT_MAX_LEVEL inattendu")
    progress = read("scripts/progression/progress_rules.gd")
    for needle in (
        "const GRABBER_MAX_LEVEL := 20",
        '{"type": 55, "maxLevel": 3',
        '{"type": 57, "maxLevel": 3',
        '{"type": 56, "maxLevel": 1',
    ):
        if needle not in progress:
            errors.append(f"progress_rules.gd: plafond attendu absent ({needle})")

    main_text = read("scripts/main.gd")
    if re.search(r"preload\s*\([^)]*_?tests\.gd", main_text):
        errors.append("main.gd: preload d'un script de test")
    for line in main_text.splitlines():
        if "preload(" in line and "test" in line.lower():
            errors.append(f"main.gd: preload de test : {line.strip()}")

    boss = read("scripts/game/boss_controller.gd")
    enemy_system = read("scripts/game/enemy_system.gd")
    if "drag_callback" not in boss or "rSpeed" not in boss:
        errors.append("boss_controller.gd: callback de bras rSpeed absent")
    if "ship_position" not in enemy_system or "drag_ship" not in enemy_system:
        errors.append("enemy_system.gd: contexte bras (ship_position/drag_ship) absent")


def check_fidelity_status(errors: list[str]) -> None:
    comparison = read("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md")
    language_row = next(
        (line for line in comparison.splitlines() if line.startswith("| Langues |")),
        "",
    )
    if not ("FR/EN/RU" in language_row and "sélecteur" in language_row.casefold()):
        errors.append("COMPARAISON-ORIGINAL-RECONSTRUCTION.md: ligne Langues sans sélecteur FR/EN/RU")
    if re.search(
        r"(?:RU|russe)[^\n]{0,80}(?:inaccessible|invisibles?|non affich|jamais affich)",
        comparison,
        flags=re.IGNORECASE,
    ):
        errors.append("COMPARAISON-ORIGINAL-RECONSTRUCTION.md: le russe est annoncé inaccessible")

    gameplay_rows = read("docs/audit/GAMEPLAY.md").splitlines()
    beam_row = next(
        (line for line in gameplay_rows if line.startswith("| Faisceaux/rayons/bras |")),
        "",
    )
    if not beam_row:
        errors.append("GAMEPLAY.md: ligne Faisceaux/rayons/bras absente")
    else:
        if "Conforme" in beam_row:
            errors.append("GAMEPLAY.md: faisceaux qualifiés de Conforme (surévaluation)")
        if not beam_row.rstrip().endswith("| Partiel (faisceaux, visuel) |"):
            errors.append("GAMEPLAY.md: statut faisceaux attendu Partiel (faisceaux, visuel)")

    function_rows = read("docs/audit/FUNCTIONS.md").splitlines()
    f15 = next((line for line in function_rows if line.startswith("| F15 |")), "")
    if not f15:
        errors.append("FUNCTIONS.md: ligne F15 absente")
    else:
        if "**C**" in f15:
            errors.append("FUNCTIONS.md: F15 qualifié **C** (surévaluation)")
        if "**P**" not in f15 or "oscillation lente" not in f15:
            errors.append("FUNCTIONS.md: F15 doit porter **P** et « oscillation lente »")

    if "oscillation lente des faisceaux" not in comparison:
        errors.append("COMPARAISON-ORIGINAL-RECONSTRUCTION.md: mention « oscillation lente des faisceaux » absente")
    if re.search(
        r"faisceaux[^\n]{0,100}(?:conformes?|alignés?\s+(?:sur\s+)?(?:l')?AS3|suivent\s+les\s+classes\s+AS3)",
        comparison,
        flags=re.IGNORECASE,
    ):
        errors.append("COMPARAISON-ORIGINAL-RECONSTRUCTION.md: faisceaux qualifiés conformes/alignés AS3 (surévaluation)")


def check_comparison_data(errors: list[str]) -> None:
    objects_path = ROOT / "docs/comparison/objects.csv"
    if not objects_path.is_file():
        errors.append("docs/comparison/objects.csv: fichier absent")
        return
    with objects_path.open(encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    counts: dict[str, int] = {}
    for row in rows:
        status = row.get("statut", "")
        counts[status] = counts.get(status, 0) + 1
    comparison = read("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md")
    expected = (
        f"| Objets | {len(rows)} | {len(rows)} extraits | "
        f"{counts.get('porté', 0)} portés, {counts.get('partiel', 0)} partiels, "
        f"{counts.get('absent', 0)} absents, {counts.get('asset', 0)} assets, "
        f"{counts.get('hors périmètre', 0)} hors périmètre |"
    )
    if expected not in comparison:
        errors.append(
            "COMPARAISON-ORIGINAL-RECONSTRUCTION.md: compteurs d'objets non alignés sur docs/comparison/objects.csv"
        )
    for status in ("porté", "partiel", "absent", "asset", "hors périmètre"):
        needle = f"| `{status}` | {counts.get(status, 0)} |"
        if needle not in comparison:
            errors.append(
                f"COMPARAISON-ORIGINAL-RECONSTRUCTION.md: ligne d'objet {status!r} non alignée sur objects.csv ({counts.get(status, 0)})"
            )
    for needle in (
        "1–20 pour les modules standards et les nouvelles armes 60/61/62 et 1–38 pour le module fabriqué 50",
        "grappin `25`, volontairement relevé de 3 à 20",
        "3 pour `57` et `55`, 1 pour `56`",
    ):
        if needle not in comparison:
            errors.append(
                f"COMPARAISON-ORIGINAL-RECONSTRUCTION.md: plafonds de modules non alignés ({needle})"
            )
    by_name = {row.get("objet", ""): row.get("statut", "") for row in rows}
    for object_name, expected_status in (("object_091", "partiel"), ("object_034", "absent")):
        if by_name.get(object_name) != expected_status:
            errors.append(
                f"docs/comparison/objects.csv: {object_name} doit être {expected_status!r}, "
                f"trouvé {by_name.get(object_name)!r}"
            )

    progress = read("scripts/progression/progress_rules.gd")
    grabber_type_match = re.search(r"const GRABBER_TYPE := (\d+)", progress)
    grabber_max_match = re.search(r"const GRABBER_MAX_LEVEL := (\d+)", progress)
    aliengun_type_match = re.search(r"const ALIENGUN_TYPE := (\d+)", progress)
    if not grabber_type_match or not grabber_max_match or not aliengun_type_match:
        errors.append("progress_rules.gd: constantes GRABBER_TYPE/GRABBER_MAX_LEVEL/ALIENGUN_TYPE absentes")
    else:
        grabber_type = int(grabber_type_match.group(1))
        grabber_max = int(grabber_max_match.group(1))
        aliengun_type = int(aliengun_type_match.group(1))
        source_caps: dict[int, int] = {}
        for match in re.finditer(
            r'\{"type": ([A-Z_]+|\d+), "maxLevel": ([A-Z_]+|\d+)', progress
        ):
            type_token, max_token = match.groups()
            if type_token == "GRABBER_TYPE":
                type_id = grabber_type
            elif type_token == "ALIENGUN_TYPE":
                type_id = aliengun_type
            else:
                type_id = int(type_token)
            max_value = grabber_max if max_token == "GRABBER_MAX_LEVEL" else int(max_token)
            source_caps[type_id] = max_value
        table_match = re.search(
            r"\*\*Table des récompenses\.\*\*\s*\n\n(\|.*?)(?:\n\n)",
            comparison,
            flags=re.DOTALL,
        )
        doc_caps: dict[int, int] = {}
        if not table_match:
            errors.append(
                "COMPARAISON-ORIGINAL-RECONSTRUCTION.md: table des récompenses absente"
            )
        else:
            for line in table_match.group(1).splitlines():
                cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
                if len(cells) < 6 or not cells[0].split():
                    continue
                if not cells[0].split()[0].isdigit():
                    continue
                max_text = cells[4].replace("*", "").strip()
                if max_text.isdigit():
                    doc_caps[int(cells[0].split()[0])] = int(max_text)
            if doc_caps != source_caps:
                errors.append(
                    "COMPARAISON-ORIGINAL-RECONSTRUCTION.md: plafonds de la table des "
                    f"récompenses non alignés sur progress_rules.gd ({doc_caps} != {source_caps})"
                )

    catalog = read("scripts/ship/module_catalog.gd")
    default_match = re.search(r"const DEFAULT_MAX_LEVEL := (\d+)", catalog)
    if not default_match:
        errors.append("module_catalog.gd: DEFAULT_MAX_LEVEL absent")
    else:
        default_max = int(default_match.group(1))
        for needle in (
            f"plafond par défaut {default_max} pour les autres types du catalogue",
            f"les autres types restent à {default_max} maximum (grappin inclus)",
        ):
            if needle not in comparison:
                errors.append(
                    "COMPARAISON-ORIGINAL-RECONSTRUCTION.md: plafond par défaut non aligné "
                    f"sur module_catalog.gd ({needle})"
                )


def parse_presets() -> dict[int, str]:
    blocks: dict[int, list[str]] = {}
    current: int | None = None
    for line in (ROOT / "export_presets.cfg").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        match = re.match(r"\[preset\.(\d+)\]$", stripped)
        if match:
            current = int(match.group(1))
            blocks[current] = []
            continue
        if stripped.startswith("["):
            current = None
            continue
        if current is not None:
            blocks[current].append(line)
    return {key: "\n".join(value) for key, value in blocks.items()}


def parse_preset_option(index: int, key: str) -> str:
    current: int | None = None
    prefix = f"{key}="
    for line in (ROOT / "export_presets.cfg").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        match = re.match(r"\[preset\.(\d+)\.options\]$", stripped)
        if match:
            current = int(match.group(1))
            continue
        if stripped.startswith("["):
            current = None
            continue
        if current == index and stripped.startswith(prefix):
            return stripped[len(prefix):].strip().strip('"')
    return ""


def check_presets(errors: list[str]) -> list[str]:
    presets = parse_presets()
    excluded_paths = {
        p.relative_to(ROOT).as_posix()
        for p in (ROOT / "scripts").rglob("*_tests.gd")
    }
    dev_paths = {
        "scripts/audit/*",
        "scripts/render/*",
        "scripts/farm/farm_bench.gd",
        "scenes/render.tscn",
        "skills-lock.json",
        "Data/render_screens.json",
    }
    required_extra = {
        p.relative_to(ROOT).as_posix()
        for p in (ROOT / "scripts").rglob("*_renderer.gd")
    } | {
        "scripts/game/game_render_golden.gd",
        "scripts/generators/generator_batch.gd",
        "scripts/menu/screen_layout_audit.gd",
        "apk-work/*",
        "apk2-work/*",
        "space-arena-assets/*",
        "GalaxySiege3.exe",
    }
    required = excluded_paths | dev_paths | required_extra
    for index, label in ((3, "Windows Desktop Release"), (4, "Android AAB Release")):
        block = presets.get(index, "")
        if not block:
            errors.append(f"export_presets.cfg: preset.{index} absent")
            continue
        if f'name="{label}"' not in block:
            errors.append(f"export_presets.cfg: preset.{index} n'est pas {label!r}")
        match = re.search(r'exclude_filter="([^"]*)"', block)
        if not match:
            errors.append(f"export_presets.cfg: preset.{index} sans exclude_filter")
            continue
        filters = set(match.group(1).split(","))
        missing = sorted(required - filters)
        if missing:
            errors.append(
                f"export_presets.cfg: preset.{index} omet {len(missing)} exclusion(s) : "
                + ", ".join(missing[:6])
            )
    expected_paths = {
        0: "./build/windows/GalaxySiege3.exe",
        1: "./build/android/GalaxySiegeReborn-0.10.0.apk",
        2: "./build/android/GalaxySiegeReborn-0.10.0.aab",
        3: "./GalaxySiege3.exe",
        4: "./build/android/GalaxySiegeReborn-0.10.0-release.aab",
    }
    actual_paths: dict[int, str] = {}
    for index, expected in expected_paths.items():
        block = presets.get(index, "")
        match = re.search(r'export_path="([^"]*)"', block)
        actual = match.group(1) if match else ""
        actual_paths[index] = actual
        if actual != expected:
            errors.append(
                f"export_presets.cfg: preset.{index} export_path = {actual!r}, "
                f"attendu {expected!r}"
            )
    if actual_paths.get(0) == actual_paths.get(3):
        errors.append("export_presets.cfg: dev et release Windows partagent la même cible")
    android_codes: dict[int, str] = {}
    android_names: dict[int, str] = {}
    for index in (1, 2, 4):
        code = parse_preset_option(index, "version/code")
        name = parse_preset_option(index, "version/name")
        if not re.fullmatch(r"\d+", code):
            errors.append(f"export_presets.cfg: preset.{index} sans version/code numérique")
        if not name:
            errors.append(f"export_presets.cfg: preset.{index} sans version/name")
        android_codes[index] = code
        android_names[index] = name
    if len(set(android_codes.values())) > 1:
        errors.append(
            "export_presets.cfg: version/code différent entre presets Android : "
            + ", ".join(f"{key}={value}" for key, value in sorted(android_codes.items()))
        )
    if len(set(android_names.values())) > 1:
        errors.append(
            "export_presets.cfg: version/name différent entre presets Android : "
            + ", ".join(f"{key}={value}" for key, value in sorted(android_names.items()))
        )
    return sorted(excluded_paths)


def pck_entries(pck: bytes) -> tuple[list[tuple[str, int, int]], str]:
    """Lit une fois la table du PCK Godot 4 : (nom, offset, taille).

    Retourne aussi un message d'erreur si la table est tronquée, hors bornes
    ou ne se termine pas exactement à la fin du PCK.
    """
    entries: list[tuple[str, int, int]] = []
    try:
        dir_offset = struct.unpack_from("<Q", pck, 32)[0]
        if dir_offset + 4 > len(pck):
            return entries, "table du PCK hors bornes"
        entry_count = struct.unpack_from("<I", pck, dir_offset)[0]
    except (struct.error, IndexError):
        return entries, "table du PCK illisible"
    if entry_count <= 0:
        return entries, "table du PCK vide"
    pos = dir_offset + 4
    for _ in range(entry_count):
        if pos + 4 > len(pck):
            return entries, "table du PCK tronquée"
        length = struct.unpack_from("<I", pck, pos)[0]
        pos += 4
        if length <= 0 or pos + length + 36 > len(pck):
            return entries, "entrée du PCK tronquée"
        name = pck[pos:pos + length].decode("utf-8", errors="replace").rstrip("\x00")
        pos += length
        offset, size = struct.unpack_from("<QQ", pck, pos)
        pos += 36
        if offset < 0 or size < 0 or offset + size > len(pck):
            return entries, f"entrée du PCK hors bornes : {name}"
        entries.append((name, offset, size))
    if pos != len(pck):
        return entries, f"table du PCK mal terminée ({len(pck) - pos} octets restants)"
    return entries, ""


def check_exe(errors: list[str], warnings: list[str]) -> None:
    exe = ROOT / "GalaxySiege3.exe"
    if not exe.is_file():
        warnings.append("GalaxySiege3.exe absent : contrôle taille/hash/PCK ignoré")
        return
    data = exe.read_bytes()
    size = len(data)
    digest = hashlib.sha256(data).hexdigest()
    size_text = f"{size:,}".replace(",", " ")
    release = read("docs/audit/RELEASE.md")
    current_release = release.split("## Historique des builds", 1)[0]
    for document, text in (
        ("docs/audit/RELEASE.md (section courante)", current_release),
        ("docs/audit/WINDOWS.md", read("docs/audit/WINDOWS.md")),
        ("docs/audit/RECETTE.md", read("docs/audit/RECETTE.md")),
    ):
        if digest not in text:
            errors.append(f"{document}: SHA-256 de l'exe non aligné ({digest})")
        if f"{size_text} o" not in text:
            errors.append(f"{document}: taille de l'exe non alignée ({size_text} o)")

    if len(data) < 12 or data[-4:] != b"GDPC":
        errors.append("GalaxySiege3.exe: pied de PCK embarqué GDPC absent")
        return
    pack_size = struct.unpack("<Q", data[-12:-4])[0]
    start = len(data) - 12 - pack_size
    if start < 0 or data[start:start + 4] != b"GDPC":
        errors.append("GalaxySiege3.exe: en-tête PCK embarqué invalide")
        return
    pck = data[start:start + pack_size]
    pck_size_text = f"{pack_size:,}".replace(",", " ")
    if pck_size_text not in current_release:
        errors.append(
            f"docs/audit/RELEASE.md (section courante): taille du PCK non alignée "
            f"({pck_size_text} o)"
        )
    entries, table_error = pck_entries(pck)
    entry_count = len(entries) if not table_error else -1
    if table_error:
        errors.append(f"GalaxySiege3.exe: {table_error}")
    else:
        entries_text = f"{entry_count:,}".replace(",", " ") + " entrées"
        if entries_text not in current_release:
            errors.append(
                f"docs/audit/RELEASE.md (section courante): nombre d'entrées PCK "
                f"non aligné ({entries_text})"
            )
        if entries_text not in read("docs/audit/WINDOWS.md"):
            errors.append(
                f"docs/audit/WINDOWS.md: nombre d'entrées PCK non aligné ({entries_text})"
            )
    entry_names = [name for name, _, _ in entries]
    if not table_error and not any(
            name.startswith("scripts/main.gd") or name.startswith("scripts/main.gdc")
            for name in entry_names):
        errors.append("GalaxySiege3.exe: scripts/main.gd absent du PCK")
    # Contrôle sur les entrées réelles du PCK : un texte de données peut citer
    # un chemin d'outil (par exemple la note de Data/levels.json) sans que
    # l'outil soit embarqué.
    forbidden_markers = (
        "_tests.gd",
        "scripts/audit/",
        "scripts/render/",
        "scripts/farm/farm_bench.gd",
        "scripts/game/game_renderer.gd",
        "scripts/game/game_render_golden.gd",
        "scripts/generators/generator_batch.gd",
    )
    for forbidden in forbidden_markers:
        if any(forbidden in name for name in entry_names):
            errors.append(
                f"GalaxySiege3.exe: entrée interdite dans le PCK : {forbidden}"
            )
    # Filet de sécurité sur le contenu des scripts et scènes compilés inclus,
    # sans scanner les données JSON ni les notices qui peuvent citer un outil.
    for name, offset, size in entries:
        if not name.endswith((".gdc", ".gd", ".gd.remap", ".tscn", ".scn", ".tscn.remap")):
            continue
        blob = pck[offset:offset + size]
        for forbidden in forbidden_markers:
            if forbidden.encode("utf-8") in blob:
                errors.append(
                    f"GalaxySiege3.exe: marqueur interdit dans {name} : {forbidden}"
                )


def check_android(errors: list[str]) -> None:
    android = read("docs/audit/ANDROID.md")
    release = read("docs/audit/RELEASE.md")
    comparison = read("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md")
    technical = read("docs/TECHNICAL.md")
    package_marker = 'package/unique_name="galaxysiegereborn.apk"'
    package_count = read("export_presets.cfg").count(package_marker)
    if package_count != 3:
        errors.append(
            "export_presets.cfg: 3 presets Android doivent utiliser "
            f"package/unique_name=\"galaxysiegereborn.apk\" ({package_count} trouvé(s))"
        )
    label_marker = 'package/name="Galaxy Siege: Reborn"'
    label_count = read("export_presets.cfg").count(label_marker)
    if label_count != 3:
        errors.append(
            "export_presets.cfg: 3 presets Android doivent utiliser "
            f"package/name=\"Galaxy Siege: Reborn\" ({label_count} trouvé(s))"
        )
    release_artifacts = (
        ("build/android/GalaxySiegeReborn-0.10.0-release.aab", "AAB release Reborn"),
        ("build/android/GalaxySiegeReborn-0.10.0-release.apk", "APK release Reborn"),
        ("build/android/GalaxySiege3-0.10.0-release.aab", "AAB release précédent"),
        ("build/android/GalaxySiege3-0.10.0-release.apk", "APK release précédent"),
    )
    for relative, release_label in release_artifacts:
        artifact = ROOT / relative
        if not artifact.is_file():
            continue
        data = artifact.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        size_text = f"{len(data):,}".replace(",", " ")
        for label, text in (
            ("docs/audit/ANDROID.md", android),
            ("docs/audit/RELEASE.md", release),
            ("docs/TECHNICAL.md", technical),
            ("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md", comparison),
        ):
            if digest not in text:
                errors.append(
                    f"{label}: SHA-256 de l'{release_label} non aligné ({digest})"
                )
            if f"{size_text} o" not in text:
                errors.append(
                    f"{label}: taille de l'{release_label} non alignée ({size_text} o)"
                )
    reborn_aab = ROOT / "build/android/GalaxySiegeReborn-0.10.0-release.aab"
    if reborn_aab.is_file():
        version_code = parse_preset_option(4, "version/code")
        if not re.fullmatch(r"\d+", version_code):
            errors.append("export_presets.cfg: preset.4 sans version/code numérique pour l'AAB Reborn")
        else:
            version_pattern = re.compile(
                rf"(?:versionCode|version/code|code de version)[^0-9]{{0,16}}{version_code}\b"
            )
            for label, text in (
                ("docs/audit/ANDROID.md", android),
                ("docs/audit/RELEASE.md", release),
                ("docs/TECHNICAL.md", technical),
                ("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md", comparison),
            ):
                if not version_pattern.search(text):
                    errors.append(
                        f"{label}: versionCode de l'AAB release Reborn non aligné ({version_code})"
                    )
    artifact_relatives = (
        "build/android/GalaxySiege3-0.10.0.apk",
        "build/android/GalaxySiege3-0.10.0.aab",
    )
    for relative in artifact_relatives:
        path = ROOT / relative
        if not path.is_file():
            continue
        data = path.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        size_text = f"{len(data):,}".replace(",", " ")
        for label, text in (
            ("docs/audit/ANDROID.md", android),
            ("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md", comparison),
        ):
            artifact_name = relative.rsplit("/", 1)[-1]
            matching_lines = [
                line
                for line in text.splitlines()
                if relative in line or artifact_name in line
            ]
            if not matching_lines:
                errors.append(f"{label}: chemin Android absent ({relative})")
                continue
            sizes_in_lines = {
                token
                for line in matching_lines
                for token in re.findall(r"\d{1,3}(?: \d{3})+ o", line)
            }
            digests_in_lines = {
                token
                for line in matching_lines
                for token in re.findall(r"\b[0-9a-f]{64}\b", line)
            }
            expected_size = f"{size_text} o"
            if expected_size not in sizes_in_lines:
                errors.append(
                    f"{label}: taille Android non alignée pour {relative} ({expected_size})"
                )
            bad_sizes = sorted(sizes_in_lines - {expected_size})
            if bad_sizes:
                errors.append(
                    f"{label}: taille Android contradictoire pour {relative} "
                    f"({', '.join(bad_sizes)})"
                )
            if digest not in digests_in_lines:
                errors.append(
                    f"{label}: SHA-256 Android non aligné pour {relative} ({digest})"
                )
            bad_digests = sorted(digests_in_lines - {digest})
            if bad_digests:
                errors.append(
                    f"{label}: SHA-256 Android contradictoire pour {relative} "
                    f"({', '.join(bad_digests)})"
                )
    no_debug_pattern = r"(?:pas d'APK debug|ni APK debug|aucun APK debug)"
    aab_negation = r"(?:L'AAB présent|AAB présent)[^\n]{0,160}(?:n'a pas été revalidé|non revalidé)"
    for label, text in (
        ("docs/audit/ANDROID.md", android),
        ("docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md", comparison),
    ):
        if not re.search(no_debug_pattern, text.replace("**", ""), flags=re.IGNORECASE):
            errors.append(f"{label}: absence d'APK debug non affirmée")
        if not re.search(aab_negation, text, flags=re.IGNORECASE):
            errors.append(f"{label}: statut AAB présent sans négation de revalidation")
        if re.search(r"AAB[^\n]{0,240}\bvalidé\b", text, flags=re.IGNORECASE):
            errors.append(f"{label}: AAB présent annoncé validé (surévaluation)")
    android_dir = ROOT / "build/android"
    if android_dir.is_dir():
        debug_files = sorted(
            path.name
            for path in android_dir.iterdir()
            if path.is_file() and "debug" in path.name.lower()
        )
        if debug_files:
            errors.append(
                "build/android: APK debug présent alors que ANDROID.md le dit absent : "
                + ", ".join(debug_files)
            )
        for extra in ("BUILD-INFO.txt", "SHA256SUMS.txt"):
            if (android_dir / extra).exists():
                errors.append(
                    f"build/android: {extra} présent alors que ANDROID.md le dit absent"
                )
    if "Android AAB Release" not in read("tools/export_android_aab.sh"):
        errors.append("tools/export_android_aab.sh: preset Android AAB Release non utilisé")
    if "Android AAB Release" not in technical:
        errors.append("docs/TECHNICAL.md: preset Android AAB Release non documenté")
    apk_script = ROOT / "tools/export_android_apk.sh"
    if not apk_script.is_file():
        errors.append("tools/export_android_apk.sh: script de dérivation de l'APK release absent")
    else:
        apk_script_text = apk_script.read_text(encoding="utf-8")
        for needle in (
            "bundletool",
            "GalaxySiegeReborn-0.10.0-release.aab",
            "GalaxySiegeReborn-0.10.0-release.apk",
            "galaxysiegereborn.apk",
        ):
            if needle not in apk_script_text:
                errors.append(f"tools/export_android_apk.sh: {needle} absent")
    if "tools/export_android_apk.sh" not in technical:
        errors.append("docs/TECHNICAL.md: script export_android_apk.sh non documenté")
    for pattern in (
        "RU chargé mais inaccessible",
        "165 013 263",
        "178 207 956",
        "68 482 592",
        "jarsigner` et `bundletool validate` code 0",
        "13 décembre 2026",
    ):
        if pattern in comparison:
            errors.append(f"docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md: mention périmée {pattern!r}")


RUNTIME_SCALE_EPSILON = 0.001
RUNTIME_ROLE_HP_MULTIPLIERS = {"fast": 0.8, "ranged": 0.9,
                               "support": 1.25, "tank": 1.6}


def runtime_enemy_hp(base_hp: int, scale: float, role: str) -> int:
    hp = int(base_hp)
    if abs(scale - 1.0) > RUNTIME_SCALE_EPSILON:
        hp = max(1, math.ceil(hp * scale))
    if role in RUNTIME_ROLE_HP_MULTIPLIERS:
        hp = max(1, math.ceil(hp * RUNTIME_ROLE_HP_MULTIPLIERS[role]))
    return hp


def runtime_enemy_damage(base_damage: int, scale: float, role: str) -> int:
    damage = int(base_damage)
    if abs(scale - 1.0) > RUNTIME_SCALE_EPSILON and damage > 0:
        damage = max(1, math.ceil(damage * scale))
    if role == "fast":
        damage = max(1, math.ceil(damage * 0.75))
    elif role == "tank":
        damage += max(1, math.ceil(damage * 0.35))
    elif role == "ranged":
        damage = max(1, damage)
    elif role == "support":
        damage = 0
    return damage


def runtime_enemy_delay(base_delay: int, role: str) -> int:
    delay = max(1, int(base_delay))
    if role == "tank":
        delay = max(30, math.ceil(delay * 1.15))
    elif role == "ranged":
        delay = max(60, math.ceil(delay * 1.1))
    return delay


def runtime_boss_part_hp(base_hp: int, scale: float) -> int:
    if abs(scale - 1.0) <= RUNTIME_SCALE_EPSILON:
        return int(base_hp)
    return max(1, math.ceil(base_hp * scale))


def runtime_spy_count(seed_value: int, level_index: int) -> int:
    """Nombre d'espions de EnemySystem._spawn_level_spies (AS3Random variante B)."""
    if level_index <= 0:
        return 0
    state = (int(seed_value) + 0x5EED) & 0xFFFFFFFF
    product = state * 1500130885 + 1645853339
    unsigned = product & 0xFFFFFFFF
    signed = unsigned if unsigned < 0x80000000 else unsigned - 0x100000000
    state = (signed >> 6) & 0xFFFFFFFF
    draw = int(state / 7493.0)
    remaining = min(2.0, float(draw % level_index) / 15.0)
    count = 0
    while remaining > 0.0:
        count += 1
        remaining -= 1.0
    return count


def check_phase4_docs(sim_summary: dict, errors: list[str]) -> None:
    """Vérifie que les synthèses manuelles reprennent les chiffres générés."""
    def fr(value: object, digits: int = 2) -> str:
        return f"{float(value or 0):.{digits}f}".replace(".", ",")

    corrections = sim_summary.get("corrections") or []
    hard = [c for c in corrections if "difficile" in (c.get("tags") or [])]
    easy = [c for c in corrections if "facile" in (c.get("tags") or [])]
    variation = [c for c in corrections if "variation" in (c.get("tags") or [])]
    base = sim_summary.get("baselineStats") or {}
    current = sim_summary.get("currentStats") or {}
    base_triplet = "/".join(fr(base.get(key)) for key in ("min", "median", "max"))
    current_triplet = "/".join(fr(current.get(key)) for key in ("min", "median", "max"))
    dmax = f"D max {fr(base.get('max'))} → {fr(current.get('max'))}"
    peak = max(hard, key=lambda c: float(c.get("baselineDifficulty") or 0), default=None)
    peak_text = f"pic {peak['number']} à {fr(peak.get('baselineDifficulty'))}" if peak else "pic aucun"
    total_count = len(corrections)
    needles = {
        "docs/audit/BALANCE.md": [
            base_triplet, current_triplet, f"{total_count} overrides",
            f"{len(hard)} niveaux difficiles", f"{len(easy)} niveaux faciles tardifs",
            f"{len(variation)} variations",
        ],
        "docs/EXTENSION-ETUDE.md": [
            f"D médian {fr(base.get('median'))}, max {fr(base.get('max'))}", peak_text,
            f"{total_count} overrides ciblés", f"{len(hard)} niveaux difficiles",
            f"{len(easy)} niveaux faciles tardifs", current_triplet,
        ],
        "docs/TECHNICAL.md": [
            f"{total_count} corrections reproductibles",
            f"{len(hard)} difficiles, {len(easy)} faciles tardifs, {len(variation)}", dmax,
        ],
        "docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md": [
            f"{total_count} overrides reproductibles", f"{len(hard)} niveaux difficiles",
            f"{len(easy)} niveaux tardifs à D < 0,20",
            f"{len(variation)} répétitions d'archétypes triples",
            f"{int(sim_summary.get('repetitivePairCount', 0))} paires résiduelles", dmax,
            f"{total_count} corrections ciblées, {dmax}",
        ],
    }
    for relative, required in needles.items():
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"{relative}: fichier absent")
            continue
        normalized = " ".join(read(relative).split())
        for needle in required:
            if " ".join(needle.split()) not in normalized:
                errors.append(
                    f"{relative}: valeur d'équilibrage absente ou périmée {needle!r}")


def check_generated_reports(errors: list[str]) -> None:
    """Vérifie la fraîcheur et la cohérence des rapports d'équilibrage et de poids."""
    balance_json = ROOT / "docs" / "balance-matrix.json"
    balance_md = ROOT / "docs" / "BALANCE-MATRIX.md"
    balance_csv = ROOT / "docs" / "balance-matrix.csv"
    weight_json = ROOT / "docs" / "asset-weight-report.json"
    weight_md = ROOT / "docs" / "APP-WEIGHT-REPORT.md"
    for path in (balance_json, balance_md, balance_csv, weight_json, weight_md):
        if not path.is_file():
            errors.append(f"{path.relative_to(ROOT)}: fichier absent")
    if any(not p.is_file() for p in (balance_json, balance_md, balance_csv,
                                      weight_json, weight_md)):
        return
    try:
        balance = json.loads(balance_json.read_text(encoding="utf-8"))
        weight = json.loads(weight_json.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        errors.append(f"rapports générés illisibles : {exc}")
        return

    balance_fp = balance_rules.source_fingerprint()
    if balance.get("sourceFingerprint") != balance_fp:
        errors.append("docs/BALANCE-MATRIX.md : rapport périmé (relancer tools/balance_matrix.py)")
    if balance_fp not in balance_md.read_text(encoding="utf-8"):
        errors.append("docs/BALANCE-MATRIX.md : empreinte des sources absente")
    if int(balance.get("levelCount", 0)) != 128:
        errors.append(f"docs/balance-matrix.json : {balance.get('levelCount')} niveaux au lieu de 128")
    if balance.get("auditErrors"):
        errors.append(f"docs/balance-matrix.json : erreurs d'audit {balance['auditErrors']}")
    with balance_csv.open(encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    if len(rows) != int(balance.get("levelCount", -1)):
        errors.append(f"docs/balance-matrix.csv : {len(rows)} lignes au lieu de {balance.get('levelCount')}")
    sim_path = ROOT / "docs" / "balance-simulations.json"
    if not sim_path.is_file():
        errors.append("docs/balance-simulations.json : fichier absent")
    else:
        try:
            sim = json.loads(sim_path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            errors.append(f"docs/balance-simulations.json : illisible ({exc})")
            sim = {}
        sim_levels = sim.get("levels") or []
        sim_ids = {str(item.get("id")) for item in sim.get("strategies") or []}
        if not sim.get("ok") or sim.get("errors"):
            errors.append("docs/balance-simulations.json : simulation en échec")
        if len(sim_levels) != 128:
            errors.append(
                f"docs/balance-simulations.json : {len(sim_levels)} niveaux au lieu de 128")
        if len(sim_ids) != 4 or len(sim.get("strategies") or []) != 4:
            errors.append("docs/balance-simulations.json : 4 stratégies attendues")
        for item in sim_levels:
            for key in ("strategies", "baselineStrategies"):
                if not isinstance(item.get(key), dict):
                    errors.append(
                        f"docs/balance-simulations.json : {key} absent au niveau {item.get('level')}")
                    continue
                if set(item[key]) != sim_ids:
                    errors.append(
                        f"docs/balance-simulations.json : stratégies incomplètes au niveau {item.get('level')}")
        sim_summary = balance.get("simulation") or {}
        for key in ("tooHardBefore", "tooHardAfter", "tooEasyBefore",
                    "tooEasyAfter", "repetitiveGroups", "repetitivePairs",
                    "repetitivePairCount", "corrections", "levels"):
            if key not in sim_summary:
                errors.append(f"docs/balance-matrix.json : simulation.{key} absent")
        if len(sim_summary.get("levels") or []) != 128:
            errors.append("docs/balance-matrix.json : simulation.levels incomplet")
        thresholds = sim_summary.get("thresholds") or {}
        if (float(thresholds.get("hard", -1)) != balance_rules.SIM_HARD_THRESHOLD
                or float(thresholds.get("easy", -1)) != balance_rules.SIM_EASY_THRESHOLD
                or int(thresholds.get("lateStartLevel", -1)) != balance_rules.SIM_LATE_START):
            errors.append("docs/balance-matrix.json : seuils de simulation désynchronisés de balance_rules.py")
        if sim:
            expected_triples, expected_pairs = balance_rules.repetition_groups(sim)
            if len(sim_summary.get("repetitiveGroups") or []) != len(expected_triples):
                errors.append("docs/balance-matrix.json : groupes répétitifs triples incohérents")
            if int(sim_summary.get("repetitivePairCount", -1)) != len(expected_pairs):
                errors.append("docs/balance-matrix.json : paires répétitives résiduelles incohérentes")
            for item in sim_levels:
                level_index = int(item.get("level", 0))
                enemy = float(item.get("enemyHp", 0.0))
                boss = float(item.get("bossHp", 0.0))
                total = float(item.get("totalHp", 0.0))
                if abs(enemy + boss - total) > 0.011:
                    errors.append(
                        f"docs/balance-simulations.json : totalHp != enemyHp + bossHp au niveau {level_index}")
                scales = item.get("balanceScales") or {}
                enemy_scale = float(scales.get("enemyHp", 1.0))
                damage_scale = float(scales.get("enemyDamage", 1.0))
                units = item.get("enemyUnits")
                if not isinstance(units, list) or not units:
                    errors.append(
                        f"docs/balance-simulations.json : enemyUnits absent au niveau {level_index}")
                else:
                    expected_base = 0
                    expected_enemy_total = 0
                    units_bad = False
                    for unit in units:
                        if not isinstance(unit, dict):
                            units_bad = True
                            continue
                        role = str(unit.get("role", "plain"))
                        count = int(unit.get("count", 0))
                        base_hp = int(unit.get("baseHp", 0))
                        base_damage = int(unit.get("baseDamage", 0))
                        expected_hp = runtime_enemy_hp(base_hp, enemy_scale, role)
                        expected_base_hp = runtime_enemy_hp(base_hp, 1.0, role)
                        expected_damage = runtime_enemy_damage(
                            base_damage, damage_scale, role)
                        expected_delay = runtime_enemy_delay(
                            int(unit.get("baseDelay", 0)), role)
                        if (int(unit.get("hp", -1)) != expected_hp
                                or int(unit.get("damage", -1)) != expected_damage
                                or int(unit.get("delay", -1)) != expected_delay):
                            units_bad = True
                        expected_base += count * expected_base_hp
                        expected_enemy_total += count * expected_hp
                    expected_spies = runtime_spy_count(
                        int(item.get("seed", 0)), level_index)
                    if int(item.get("setupSpies", -1)) != expected_spies:
                        errors.append(
                            f"docs/balance-simulations.json : setupSpies incohérent au niveau {level_index}")
                    spy_hp = expected_spies * (5 + level_index // 2)
                    expected_base += spy_hp
                    expected_enemy_total += spy_hp
                    if units_bad:
                        errors.append(
                            f"docs/balance-simulations.json : unités runtime incohérentes au niveau {level_index}")
                    if abs(float(item.get("baseEnemyHp", 0.0)) - round(expected_base, 2)) > 0.011:
                        errors.append(
                            f"docs/balance-simulations.json : baseEnemyHp incohérent au niveau {level_index}")
                    if abs(enemy - round(expected_enemy_total, 2)) > 0.011:
                        errors.append(
                            f"docs/balance-simulations.json : enemyHp ceil() par ennemi incohérent au niveau {level_index}")
                part_hps = item.get("bossPartHpBase")
                if not isinstance(part_hps, list) or len(part_hps) != int(item.get("bossParts", -1)):
                    errors.append(
                        f"docs/balance-simulations.json : bossPartHpBase incohérent au niveau {level_index}")
                else:
                    base_parts = sum(int(hp) for hp in part_hps)
                    boss_scale = float(scales.get("bossHp", 1.0))
                    scaled_parts = 0
                    for hp_value in part_hps:
                        scaled_parts += runtime_boss_part_hp(int(hp_value), boss_scale)
                    if abs(float(item.get("bossPartsHp", 0.0)) - base_parts) > 0.011:
                        errors.append(
                            f"docs/balance-simulations.json : bossPartsHp incohérent au niveau {level_index}")
                    if abs(float(item.get("bossPartsHpScaled", 0.0)) - scaled_parts) > 0.011:
                        errors.append(
                            f"docs/balance-simulations.json : bossPartsHpScaled ceil() par partie incohérent au niveau {level_index}")
                    expected_boss = round(scaled_parts + float(item.get("heartHp", 0.0)), 2)
                    if abs(boss - expected_boss) > 0.011:
                        errors.append(
                            f"docs/balance-simulations.json : bossHp incohérent au niveau {level_index}")
        if sim_summary.get("unresolvedRepetitive"):
            errors.append(
                "docs/balance-matrix.json : répétitions non traitées "
                + str(sim_summary.get("unresolvedRepetitive")))
        if sim_summary.get("tooHardAfter") or sim_summary.get("tooEasyAfter"):
            errors.append(
                "docs/balance-matrix.json : extrêmes simulés non corrigés "
                f"(difficiles {sim_summary.get('tooHardAfter')}, faciles {sim_summary.get('tooEasyAfter')})")
        try:
            levels_data = json.loads((ROOT / "Data" / "levels.json").read_text(encoding="utf-8"))
        except (OSError, ValueError):
            levels_data = {}
        overrides = (levels_data.get("balance") or {}).get("overrides") or {}
        if sim and overrides != balance_rules.compute_overrides(sim):
            errors.append(
                "Data/levels.json : overrides non reproductibles (relancer tools/balance_overrides.py --write)")
        sim_by_level = {int(item.get("level", -1)): item for item in sim_levels}
        valid_tags = set(balance_rules.VALID_TAGS)
        allowed_keys = set(balance_rules.ALLOWED_OVERRIDE_KEYS)
        for key, override in overrides.items():
            try:
                index = int(key)
            except (TypeError, ValueError):
                errors.append(f"Data/levels.json : index d'override invalide {key!r}")
                continue
            if index < 0 or index >= 128:
                errors.append(f"Data/levels.json : override hors plage {index}")
                continue
            unknown = sorted(set(override) - allowed_keys)
            if unknown:
                errors.append(
                    f"Data/levels.json : clés d'override inconnues au niveau {index + 1} : {unknown}")
            for scale_key in ("enemyHpScale", "enemyDamageScale", "bossHpScale"):
                value = override.get(scale_key, 1.0)
                if not isinstance(value, (int, float)) or value < 0.25 or value > 4.0:
                    errors.append(
                        f"Data/levels.json : {scale_key} hors bornes au niveau {index + 1}")
            tags = override.get("tags") or []
            if not tags or not set(tags).issubset(valid_tags):
                errors.append(f"Data/levels.json : tags invalides au niveau {index + 1}")
            item = sim_by_level.get(index) or {}
            scales = item.get("balanceScales") or {}
            scale_keys = (("enemyHp", "enemyHpScale", "PV ennemis"),
                          ("bossHp", "bossHpScale", "PV boss"),
                          ("enemyDamage", "enemyDamageScale", "dégâts"))
            for sim_key, override_key, label in scale_keys:
                if abs(float(scales.get(sim_key, 1.0))
                       - float(override.get(override_key, 1.0))) > 1e-6:
                    errors.append(
                        f"docs/balance-simulations.json : échelle {label} non appliquée au niveau {index + 1}")
        if len(sim_summary.get("corrections") or []) != len(overrides):
            errors.append(
                "docs/balance-matrix.json : table des corrections incohérente avec Data/levels.json")
        check_phase4_docs(sim_summary, errors)

    digest = hashlib.sha256()
    def posix_key(path: Path) -> PurePosixPath:
        return PurePosixPath(path.relative_to(ROOT).as_posix())

    def text_size(path: Path) -> int:
        raw = path.read_bytes()
        if b"\x00" in raw:
            return len(raw)
        try:
            raw.decode("utf-8")
        except UnicodeDecodeError:
            return len(raw)
        return len(raw.replace(b"\r\n", b"\n"))

    asset_files = []
    for path in sorted((ROOT / "assets").rglob("*"), key=posix_key):
        if path.is_file() and path.suffix != ".import":
            asset_files.append(path)
            digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
            digest.update(b":")
            digest.update(str(text_size(path)).encode("ascii"))
            digest.update(b"\n")
    for pattern in ("scripts/**/*.gd", "scenes/**/*.tscn", "Data/*.json",
                    "project.godot", "export_presets.cfg"):
        for path in sorted(ROOT.glob(pattern), key=posix_key):
            if path.is_file():
                digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
                digest.update(b"\0")
                # Même empreinte sous Windows (CRLF) et sous la CI Linux (LF).
                digest.update(path.read_bytes().replace(b"\r\n", b"\n"))
                digest.update(b"\0")
    weight_fp = digest.hexdigest()[:16]
    if weight.get("sourceFingerprint") != weight_fp:
        errors.append("docs/APP-WEIGHT-REPORT.md : rapport périmé (relancer tools/asset_weight_report.py)")
    weight_md_text = weight_md.read_text(encoding="utf-8")
    if weight_fp not in weight_md_text:
        errors.append("docs/APP-WEIGHT-REPORT.md : empreinte des sources absente")
    if int(weight.get("assets", {}).get("fileCount", -1)) != len(asset_files):
        errors.append(
            f"docs/asset-weight-report.json : {weight.get('assets', {}).get('fileCount')} "
            f"fichiers au lieu de {len(asset_files)}")
    if f"**{len(asset_files)} fichiers**" not in weight_md_text:
        errors.append("docs/APP-WEIGHT-REPORT.md : total de fichiers incohérent")
    resolved = int(weight.get("dynamicReferencesResolved", {}).get("count", -1))
    if f"**{resolved} fichiers**" not in weight_md_text:
        errors.append("docs/APP-WEIGHT-REPORT.md : références dynamiques incohérentes")
    unref = int(weight.get("unreferencedCandidates", {}).get("count", -1))
    if f"**{unref} candidats**" not in weight_md_text:
        errors.append("docs/APP-WEIGHT-REPORT.md : candidats non référencés incohérents")
    for archive in weight.get("archives", []):
        if archive.get("path") and archive["path"] not in weight_md_text:
            errors.append(f"docs/APP-WEIGHT-REPORT.md : archive absente {archive['path']}")


def check_clean_snapshot(errors: list[str]) -> None:
    """Contrôle un instantané sans assets hérités (build/clean-repo)."""
    if not (ROOT / "CLEAN-SNAPSHOT.md").is_file():
        errors.append("instantané propre : CLEAN-SNAPSHOT.md absent")
        return
    note = read("CLEAN-SNAPSHOT.md")
    for needle in ("371", "822", "0 hérité", "non jouable",
                   "check_export_hygiene.py --strict"):
        if needle not in note:
            errors.append(f"CLEAN-SNAPSHOT.md : mention requise absente : {needle!r}")
    for forbidden in (
        "game.js", "index.html", "styles.css", "skills-lock.json",
        "tools/apktool.jar", "apk-work", "apk2-work", "space-arena-assets",
        "VFX Free Pack", ".agents", "docs/renders", "docs/audit/captures",
    ):
        if (ROOT / forbidden).exists():
            errors.append(f"instantané propre : chemin interdit présent : {forbidden}")
    assets: list[str] = []
    categories = {"original": 0, "licensed": 0}
    legacy: list[str] = []
    for path in sorted((ROOT / "assets").rglob("*")):
        if not path.is_file() or path.suffix == ".import":
            continue
        relative = path.relative_to(ROOT).as_posix()
        assets.append(relative)
        category = hygiene.asset_category(relative)
        if category in categories:
            categories[category] += 1
        else:
            legacy.append(relative)
    if len(assets) != 371 or categories != {"original": 298, "licensed": 73}:
        errors.append(
            "instantané propre : ressources inattendues "
            f"({len(assets)} fichiers, {categories['original']} originales, "
            f"{categories['licensed']} sous licence)"
        )
    if legacy:
        errors.append(f"instantané propre : {len(legacy)} ressources héritées présentes")
    weight_path = ROOT / "docs" / "asset-weight-report.json"
    if not weight_path.is_file():
        errors.append("instantané propre : docs/asset-weight-report.json absent")
    else:
        weight = json.loads(weight_path.read_text(encoding="utf-8"))
        if int(weight.get("assets", {}).get("fileCount", -1)) != len(assets):
            errors.append("instantané propre : rapport de poids incohérent")
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1")
    strict = subprocess.run(
        [sys.executable, "tools/check_export_hygiene.py", "--strict"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
        errors="replace", env=env, check=False,
    )
    if strict.returncode != 0:
        errors.append("instantané propre : check_export_hygiene.py --strict a échoué")
    if not (ROOT / ".git").is_dir():
        errors.append("instantané propre : dépôt Git absent")
        return
    def git(*args: str) -> str:
        result = subprocess.run(
            ["git", *args], cwd=ROOT, capture_output=True, text=True,
            encoding="utf-8", errors="replace", check=False,
        )
        return result.stdout.strip() if result.returncode == 0 else "erreur"
    if git("rev-list", "--all", "--count") != "1":
        errors.append("instantané propre : le dépôt doit avoir un seul commit")
    if git("remote"):
        errors.append("instantané propre : dépôt distant présent")
    if git("status", "--porcelain"):
        errors.append("instantané propre : arbre de travail non propre")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report-dir", default=None,
                        help="racine des rapports (défaut : GS3_REPORT_DIR ou build/reports)")
    args = parser.parse_args()
    errors: list[str] = []
    warnings: list[str] = []

    if (ROOT / "CLEAN-SNAPSHOT.md").is_file():
        check_clean_snapshot(errors)
        if errors:
            print("Contrôle documentaire en échec :", file=sys.stderr)
            for error in errors:
                print(f"  - {error}", file=sys.stderr)
            return 1
        print(
            "OK: instantané propre cohérent — 371 ressources (298 originales, "
            "73 sous licence, 0 héritée), 1 commit sans dépôt distant, "
            "check_export_hygiene.py --strict OK."
        )
        return 0

    counts, total = check_counter_tables(errors, args.report_dir)
    check_licenses(errors)
    check_level_audit_tables(errors)
    total_text = f"{total:,}".replace(",", " ")
    check_stale_claims(errors)
    check_fidelity_status(errors)
    check_comparison_data(errors)
    check_source_truth(errors)
    check_presets(errors)
    check_android(errors)
    check_exe(errors, warnings)
    check_generated_reports(errors)
    ship_parity.check(errors)

    require("docs/audit/RELEASE.md", [
        total_text, "NotSigned", "2 instances ObjectDB", "exclusions",
    ], errors)
    require("docs/audit/WINDOWS.md", [total_text, "ObjectDB"], errors)
    require("docs/audit/RECETTE.md", [
        "20 décembre 2026", "session humaine NON exécutée",
        "en attente de session humaine", "Non joué", total_text,
    ], errors)
    require("docs/audit/BALANCE.md", [total_text, "ObjectDB"], errors)
    require("docs/audit/GAMEPLAY.md", [
        total_text, "details", "records", "winroom", "faisceaux",
        "oscillation lente",
    ], errors)
    require("docs/audit/FUNCTIONS.md", [
        str(counts.get("game", "")),
        str(counts.get("enemies", "")),
        str(counts.get("audio", "")),
        "details", "recordsRoom", "winroom", "--verify-enemies",
        "oscillation lente",
    ], errors)
    require("docs/audit/ANOMALIES.md", [
        "ANO-R01", "ANO-R09", "ANO-R14", "ANO-R15", "résolu",
        "oscillation lente",
    ], errors)
    require("docs/audit/LIMITATIONS.md", [
        "details", "records", "reset final", "ObjectDB", "garde-fou",
        "--verify-enemies", "l'oscillation des faisceaux reste approchée",
    ], errors)
    require("docs/audit/ANDROID.md", [
        "Aucun test Android", "keystore", "1er décembre 2026",
        "non vérifiée en exécution",
    ], errors)
    require("docs/audit/VISUAL.md", [
        "check_visual_guard.py", "tests négatifs", "aucune zone n'est ignorée",
    ], errors)
    require("docs/audit/README.md", [
        "check_docs.py", "check_visual_guard.py", "RECETTE.md",
    ], errors)
    require("docs/audit/STEP10-REGISTRY.md", [
        "STEP10-R01", "STEP10-R02",
    ], errors)
    require("docs/STEP10.md", [total_text, f"{len(counts)} suites"], errors)

    visual_errors = visual_guard.check(
        visual_guard.REPORT_PATH,
        visual_guard.DEFAULT_MAX_AGE_HOURS,
    )
    for error in visual_errors:
        errors.append(f"garde-fou visuel : {error}")

    for warning in warnings:
        print(f"NOTE: {warning}")
    if errors:
        print("Contrôle documentaire en échec :", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1
    print(
        f"OK: documentation cohérente — {len(counts)} suites, {total} contrôles, "
        "sources, exclusions release et garde-fou visuel alignés."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
