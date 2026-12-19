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
- le garde-fou visuel (tools/check_visual_guard.py).

Le contrôle ne modifie aucun fichier.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_counters as counters_tool  # noqa: E402
import check_visual_guard as visual_guard  # noqa: E402
import render_level_audit as level_audit_tool  # noqa: E402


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
        '{"type": 55, "maxLevel": 2',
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
        "3 pour `57`, 2 pour `55` et 1 pour `56`",
    ):
        if needle not in comparison:
            errors.append(
                f"COMPARAISON-ORIGINAL-RECONSTRUCTION.md: plafonds de modules non alignés ({needle})"
            )
    by_name = {row.get("objet", ""): row.get("statut", "") for row in rows}
    for object_name, expected_status in (("notify", "partiel"), ("pauseLabel", "absent")):
        if by_name.get(object_name) != expected_status:
            errors.append(
                f"docs/comparison/objects.csv: {object_name} doit être {expected_status!r}, "
                f"trouvé {by_name.get(object_name)!r}"
            )

    progress = read("scripts/progression/progress_rules.gd")
    grabber_type_match = re.search(r"const GRABBER_TYPE := (\d+)", progress)
    grabber_max_match = re.search(r"const GRABBER_MAX_LEVEL := (\d+)", progress)
    if not grabber_type_match or not grabber_max_match:
        errors.append("progress_rules.gd: constantes GRABBER_TYPE/GRABBER_MAX_LEVEL absentes")
    else:
        grabber_type = int(grabber_type_match.group(1))
        grabber_max = int(grabber_max_match.group(1))
        source_caps: dict[int, int] = {}
        for match in re.finditer(
            r'\{"type": ([A-Z_]+|\d+), "maxLevel": ([A-Z_]+|\d+)', progress
        ):
            type_token, max_token = match.groups()
            type_id = grabber_type if type_token == "GRABBER_TYPE" else int(type_token)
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
    try:
        dir_offset = struct.unpack_from("<Q", pck, 32)[0]
        entry_count = struct.unpack_from("<I", pck, dir_offset)[0]
    except (struct.error, IndexError):
        entry_count = -1
    if entry_count > 0:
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
    else:
        errors.append("GalaxySiege3.exe: table du PCK illisible")
    if b"scripts/main.gd" not in pck:
        errors.append("GalaxySiege3.exe: scripts/main.gd absent du PCK")
    for forbidden in (
        b"_tests.gd",
        b"scripts/audit/",
        b"scripts/render/",
        b"scripts/farm/farm_bench.gd",
        b"scripts/game/game_renderer.gd",
        b"scripts/game/game_render_golden.gd",
        b"scripts/generators/generator_batch.gd",
    ):
        if forbidden in pck:
            errors.append(
                f"GalaxySiege3.exe: contenu interdit dans le PCK : {forbidden.decode()}"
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
    label_marker = 'package/name="Galaxy Siege Reborn"'
    label_count = read("export_presets.cfg").count(label_marker)
    if label_count != 3:
        errors.append(
            "export_presets.cfg: 3 presets Android doivent utiliser "
            f"package/name=\"Galaxy Siege Reborn\" ({label_count} trouvé(s))"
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

    digest = hashlib.sha256()
    for rel in ("docs/audit/levels.json", "Data/levels.json", "Data/modules.json",
                "docs/module_stats.json", "scripts/progression/progress_rules.gd",
                "scripts/ship/ship_stats.gd"):
        digest.update(rel.encode("utf-8"))
        digest.update(b"\0")
        digest.update((ROOT / rel).read_bytes())
        digest.update(b"\0")
    balance_fp = digest.hexdigest()[:16]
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

    digest = hashlib.sha256()
    asset_files = []
    for path in sorted((ROOT / "assets").rglob("*")):
        if path.is_file() and path.suffix != ".import":
            asset_files.append(path)
            digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
            digest.update(b":")
            digest.update(str(path.stat().st_size).encode("ascii"))
            digest.update(b"\n")
    for pattern in ("scripts/**/*.gd", "scenes/**/*.tscn", "Data/*.json",
                    "project.godot", "export_presets.cfg"):
        for path in sorted(ROOT.glob(pattern)):
            if path.is_file():
                digest.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
                digest.update(b"\0")
                digest.update(path.read_bytes())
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


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report-dir", default=None,
                        help="racine des rapports (défaut : GS3_REPORT_DIR ou build/reports)")
    args = parser.parse_args()
    errors: list[str] = []
    warnings: list[str] = []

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

    require("docs/audit/RELEASE.md", [
        total_text, "NotSigned", "2 instances ObjectDB", "exclusions",
    ], errors)
    require("docs/audit/WINDOWS.md", [total_text, "ObjectDB"], errors)
    require("docs/audit/RECETTE.md", [
        "15 décembre 2026", "session humaine NON exécutée",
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
