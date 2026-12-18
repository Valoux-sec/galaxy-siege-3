#!/usr/bin/env python3
"""Vérifie que les compteurs publiés suivent les rapports des suites.

Usage : python tools/check_counters.py [--report-dir DOSSIER]

Les valeurs lues dans docs/TECHNICAL.md et
docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md doivent être égales aux
compteurs de build/reports/**/*-report.json (ou du dossier GS3_REPORT_DIR /
--report-dir). Les deux totaux doivent être la somme des 15 suites. Le
contrôle ne modifie aucun fichier.

Deux rapports n'utilisent pas la clé `checks` :
- hangar/verify-report.json : somme des compteurs de ses 12 `cases` ;
- generators/verify-report.json : compteur `checked`.

Les rapports publiés docs/renders/farm/verify-report.json et
docs/renders/screens/verify-report.json doivent correspondre aux rapports
des suites farm et screens.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# suite -> (rapport relatif à report_root(), mode de lecture)
REPORTS = {
    "ship": ("hangar/verify-report.json", "cases"),
    "hangar-ui": ("hangar/hangar-ui-report.json", "checks"),
    "game": ("game/verify-report.json", "checks"),
    "farm": ("farm/verify-report.json", "checks"),
    "progress": ("progress/verify-report.json", "checks"),
    "screens": ("screens/verify-report.json", "checks"),
    "ui-geometry": ("screens/ui-geometry-report.json", "checks"),
    "modules": ("modules/verify-report.json", "checks"),
    "map-nav": ("progress/map-navigation-report.json", "checks"),
    "crystal-return": ("progress/crystal-return-report.json", "checks"),
    "reward-recovery": ("progress/reward-recovery-report.json", "checks"),
    "user-path": ("progress/user-path-report.json", "checks"),
    "audio": ("audio/verify-report.json", "checks"),
    "enemies": ("enemies/verify-report.json", "checks"),
    "generators": ("generators/verify-report.json", "checked"),
}

DOCUMENTS = (
    "docs/TECHNICAL.md",
    "docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md",
)

PUBLISHED_REPORTS = {
    "farm": "docs/renders/farm/verify-report.json",
    "screens": "docs/renders/screens/verify-report.json",
}

ROW = re.compile(r"^\|\s*`--verify-([a-z0-9-]+)`\s*\|\s*(\d[\d ]*)\s*\|")
TOTAL = re.compile(r"^\|\s*\*\*Total\*\*\s*\|\s*\*\*(\d[\d ]*)\*\*\s*\|")


def report_root(value: str | None = None) -> Path:
    if value is None:
        value = os.environ.get("GS3_REPORT_DIR", "").strip()
    if not value:
        value = "build/reports"
    path = Path(value)
    return path if path.is_absolute() else ROOT / path


def display_path(path: Path) -> str:
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return path.as_posix()


def fail(message: str) -> None:
    print(f"ECHEC: {message}", file=sys.stderr)


def failure_count(report: dict) -> int:
    failures = report.get("failures", 0)
    if isinstance(failures, list):
        return len(failures)
    if isinstance(failures, bool):
        return int(failures)
    if isinstance(failures, int):
        return failures
    if isinstance(failures, float) and failures.is_integer():
        return int(failures)
    if isinstance(failures, str) and failures.strip().isdigit():
        return int(failures.strip())
    return 1


def report_count(value: object) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, float) and value.is_integer():
        return int(value)
    if isinstance(value, str) and value.strip().isdigit():
        return int(value.strip())
    return None


def app_suites() -> set[str]:
    """Flags --verify-* déclarés dans App, hors --verify-data."""
    path = ROOT / "scripts/autoload/app.gd"
    found: set[str] = set()
    if not path.is_file():
        return found
    for line in path.read_text(encoding="utf-8").splitlines():
        code = line.split("#", 1)[0]
        found.update(re.findall(r'"--verify-([A-Za-z0-9._-]+)', code))
    found.discard("data")
    return found


def check_case_results(suite: str, report: dict, problems: list[str]) -> None:
    for key in ("cases", "caseResults"):
        entries = report.get(key)
        if not isinstance(entries, list):
            continue
        for index, entry in enumerate(entries, start=1):
            if not isinstance(entry, dict) or entry.get("ok") is not True:
                problems.append(f"{suite}: {key} entrée {index} non ok")


def validate_report(label: str, report: dict, mode: str, problems: list[str]) -> int | None:
    """Valide un rapport et retourne son compteur de contrôles, ou None."""
    check_case_results(label, report, problems)
    if report.get("ok") is not True:
        problems.append(f"{label}: le rapport n'est pas ok")
    failures = failure_count(report)
    if failures != 0:
        problems.append(f"{label}: {failures} échec(s) dans le rapport")
    if mode == "cases":
        cases = report.get("cases", {})
        if not isinstance(cases, dict) or not cases:
            problems.append(f"{label}: champ `cases` absent ou vide")
            return None
        total = 0
        for name, case in cases.items():
            if not isinstance(case, dict) or "checks" not in case:
                problems.append(f"{label}: cas `{name}` sans compteur")
                continue
            case_count = report_count(case["checks"])
            if case_count is None:
                problems.append(f"{label}: cas `{name}` compteur invalide")
                continue
            total += case_count
            if failure_count(case) != 0:
                problems.append(f"{label}: cas `{name}` en échec")
        return total
    value = report.get(mode)
    if value is None:
        problems.append(f"{label}: champ `{mode}` absent")
        return None
    count = report_count(value)
    if count is None:
        problems.append(f"{label}: champ `{mode}` invalide ({value!r})")
        return None
    return count


def read_reports(report_dir: str | None = None) -> tuple[dict[str, int], list[str], dict[str, dict]]:
    counts: dict[str, int] = {}
    problems: list[str] = []
    raw: dict[str, dict] = {}
    root = report_root(report_dir)
    for suite, (relative, mode) in REPORTS.items():
        path = root / relative
        if not path.is_file():
            problems.append(f"{suite}: rapport absent ({display_path(path)})")
            continue
        try:
            report = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            problems.append(f"{suite}: rapport illisible ({exc})")
            continue
        raw[suite] = report
        count = validate_report(suite, report, mode, problems)
        if count is not None:
            counts[suite] = count
    return counts, problems, raw


def check_published_reports(
    counts: dict[str, int],
    raw: dict[str, dict],
    problems: list[str],
) -> dict[str, int]:
    """Vérifie les rapports publiés farm et screens contre les rapports des suites."""
    published: dict[str, int] = {}
    for suite, relative in PUBLISHED_REPORTS.items():
        label = f"{suite} publié"
        path = ROOT / relative
        if not path.is_file():
            problems.append(f"{label}: rapport absent ({relative})")
            continue
        try:
            report = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            problems.append(f"{label}: rapport illisible ({relative} : {exc})")
            continue
        count = validate_report(label, report, REPORTS[suite][1], problems)
        if count is None:
            continue
        published[suite] = count
        if suite in counts and count != counts[suite]:
            problems.append(
                f"{label}: {count} contrôles, rapport de suite = {counts[suite]} ({relative})"
            )
        elif suite in raw and report != raw[suite]:
            problems.append(f"{label}: différent du rapport de suite ({relative})")
    return published


def read_document(document: str) -> tuple[dict[str, int], int | None, list[str]]:
    path = ROOT / document
    values: dict[str, int] = {}
    totals: list[int] = []
    problems: list[str] = []
    if not path.is_file():
        return values, None, [f"{document}: fichier absent"]
    in_table = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.lstrip().startswith("|"):
            in_table = False
        row = ROW.match(line)
        if row:
            in_table = True
            suite = row.group(1)
            if suite in values:
                problems.append(f"{document}: ligne dupliquée pour {suite}")
            values[suite] = int(row.group(2).replace(" ", ""))
            continue
        total = TOTAL.match(line)
        if total and in_table:
            totals.append(int(total.group(1).replace(" ", "")))
    if len(totals) != 1:
        problems.append(f"{document}: {len(totals)} ligne(s) Total, 1 attendue")
    total = totals[0] if len(totals) == 1 else None
    missing = sorted(set(REPORTS) - set(values))
    extra = sorted(set(values) - set(REPORTS))
    if missing:
        problems.append(f"{document}: suites absentes {', '.join(missing)}")
    if extra:
        problems.append(f"{document}: suites inconnues {', '.join(extra)}")
    return values, total, problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report-dir", default=None,
                        help="racine des rapports (défaut : GS3_REPORT_DIR ou build/reports)")
    args = parser.parse_args()
    counts, problems, raw = read_reports(args.report_dir)
    published = check_published_reports(counts, raw, problems)
    declared = app_suites()
    known = set(REPORTS)
    if not declared:
        problems.append("aucun flag --verify-* lu dans scripts/autoload/app.gd")
    elif declared != known:
        for suite in sorted(declared - known):
            problems.append(f"suite --verify-{suite} sans rapport mappé")
        for suite in sorted(known - declared):
            problems.append(f"rapport mappé sans suite --verify-{suite}")
    documents: dict[str, tuple[dict[str, int], int | None]] = {}
    for document in DOCUMENTS:
        values, total, doc_problems = read_document(document)
        documents[document] = (values, total)
        problems.extend(doc_problems)

    if problems:
        print("Contrôle impossible ou en échec :", file=sys.stderr)
        for problem in problems:
            fail(problem)
        return 1

    expected_total = sum(counts[suite] for suite in REPORTS)
    reference = documents[DOCUMENTS[0]][0]
    print(f"{'suite':<16} {'rapport':<16} {'contrôles':>9}  {'docs':>10}  échecs")
    for suite in REPORTS:
        report_file = REPORTS[suite][0]
        short = report_file.replace("-report.json", "")
        state = "OK" if reference[suite] == counts[suite] else "ÉCART"
        print(f"{suite:<16} {short:<16} {counts[suite]:>9}  {reference[suite]:>10}  "
              f"{failure_count(raw[suite]):>2}  {state}")

    for document in DOCUMENTS:
        values, total = documents[document]
        for suite in REPORTS:
            if values[suite] != counts[suite]:
                problems.append(
                    f"{document}: {suite} = {values[suite]}, rapport = {counts[suite]}"
                )
        row_sum = sum(values[suite] for suite in REPORTS)
        if row_sum != expected_total:
            problems.append(
                f"{document}: somme des lignes = {row_sum}, rapports = {expected_total}"
            )
        if total != expected_total:
            problems.append(
                f"{document}: total = {total}, rapports = {expected_total}"
            )

    print()
    print(f"Rapports : {len(REPORTS)} suites, {expected_total} contrôles, 0 échec.")
    print(f"TECHNICAL.md : total {documents[DOCUMENTS[0]][1]}")
    print(f"COMPARAISON : total {documents[DOCUMENTS[1]][1]}")
    for suite, relative in PUBLISHED_REPORTS.items():
        print(f"Rapport publié {relative} : {published.get(suite, '?')} contrôles")
    if problems:
        for problem in problems:
            fail(problem)
        return 1
    print("OK: les deux tableaux, leurs totaux et les rapports publiés suivent les rapports.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
