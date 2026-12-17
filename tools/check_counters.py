#!/usr/bin/env python3
"""Vérifie que les compteurs publiés suivent les rapports des suites.

Usage : python tools/check_counters.py [--report-dir DOSSIER]

Les valeurs lues dans docs/TECHNICAL.md et
docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md doivent être égales aux
compteurs de build/reports/**/*-report.json (ou du dossier GS3_REPORT_DIR /
--report-dir). Les deux totaux doivent être la somme des 14 suites. Le
contrôle ne modifie aucun fichier.

Deux rapports n'utilisent pas la clé `checks` :
- hangar/verify-report.json : somme des compteurs de ses 12 `cases` ;
- generators/verify-report.json : compteur `checked`.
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
    "audio": ("audio/verify-report.json", "checks"),
    "enemies": ("enemies/verify-report.json", "checks"),
    "generators": ("generators/verify-report.json", "checked"),
}

DOCUMENTS = (
    "docs/TECHNICAL.md",
    "docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md",
)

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
    return int(failures)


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
        check_case_results(suite, report, problems)
        if report.get("ok") is not True:
            problems.append(f"{suite}: le rapport n'est pas ok")
        if failure_count(report) != 0:
            problems.append(f"{suite}: {failure_count(report)} échec(s) dans le rapport")
        if mode == "cases":
            cases = report.get("cases", {})
            if not isinstance(cases, dict) or not cases:
                problems.append(f"{suite}: champ `cases` absent ou vide")
                continue
            total = 0
            for name, case in cases.items():
                if not isinstance(case, dict) or "checks" not in case:
                    problems.append(f"{suite}: cas `{name}` sans compteur")
                    continue
                total += int(case["checks"])
                if int(case.get("failures", 0)) != 0:
                    problems.append(f"{suite}: cas `{name}` en échec")
            counts[suite] = total
        else:
            value = report.get(mode)
            if value is None:
                problems.append(f"{suite}: champ `{mode}` absent")
                continue
            counts[suite] = int(value)
    return counts, problems, raw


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
    counts, problems, _raw = read_reports(args.report_dir)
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
              f"{failure_count(_raw[suite]):>2}  {state}")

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
    if problems:
        for problem in problems:
            fail(problem)
        return 1
    print("OK: les deux tableaux et leurs totaux suivent les rapports.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
