#!/usr/bin/env bash
# Controle visuel complet : compare les ecrans aux golden images avec le
# binaire Godot editeur s'il est present, sinon avec l'executable de test
# reconstruit depuis un export.
#
#   bash tools/visual_check.sh [chemin/vers/export.exe]
#
# Par defaut l'export attendu est GalaxySiege3.exe a la racine du depot.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXE="${1:-GalaxySiege3.exe}"
GODOT="${GODOT:-$ROOT/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"

echo "=== Comparaison aux golden images ==="
if [ -x "$GODOT" ]; then
	"$GODOT" --path "$ROOT" -- --render-screens="$ROOT/build/renders" --verify-screens-compare
else
	node "$ROOT/tools/pck/build_runner.mjs" --exe "$EXE" --out "$ROOT/build/gs3-run.exe"
	echo
	"$ROOT/build/gs3-run.exe" -- --render-screens="$ROOT/build/renders" --verify-screens-compare
fi