#!/usr/bin/env bash
# Controle visuel complet sans Godot installe : reconstruit l'executable de
# test depuis un export puis compare les 12 ecrans aux golden images.
#
#   bash tools/visual_check.sh [chemin/vers/export.exe]
#
# Par defaut l'export attendu est GalaxySiege3.exe a la racine du depot.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXE="${1:-GalaxySiege3.exe}"

node "$ROOT/tools/pck/build_runner.mjs" --exe "$EXE" --out "$ROOT/build/gs3-run.exe"
echo
echo "=== Comparaison aux golden images ==="
"$ROOT/build/gs3-run.exe" -- --render-screens="$ROOT/build/renders" --verify-screens-compare