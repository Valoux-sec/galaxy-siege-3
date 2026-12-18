#!/usr/bin/env bash
# Génère les captures responsive du jeu : mobile, tablette et bureau.
#
#   bash tools/capture_responsive.sh
#
# Le binaire Godot doit être présent dans tools/godot/. Une session Windows
# avec rendu OpenGL est nécessaire : --headless ne produit pas d'image.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-$ROOT/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
OUT="$ROOT/docs/renders/responsive"

if [ ! -f "$GODOT" ]; then
	echo "Godot introuvable : $GODOT" >&2
	exit 1
fi

run_capture() {
	local view="$1"
	local resolution="$2"
	local name="$3"
	local flag="$4"
	local delay="$5"
	mkdir -p "$OUT/$view"
	echo "== $view/$name ($resolution)"
	if [ "$view" = "mobile" ]; then
		# Simule le cadrage mobile (étirement plein largeur) sur Windows.
		"$GODOT" --path "$ROOT" --resolution "$resolution" -- \
			--fill-width "$flag" --capture-delay="$delay" --capture-ui="$OUT/$view/$name.png"
	else
		"$GODOT" --path "$ROOT" --resolution "$resolution" -- \
			"$flag" --capture-delay="$delay" --capture-ui="$OUT/$view/$name.png"
	fi
}

for spec in "mobile 1600x720" "tablet 1180x820" "desktop 1600x900"; do
	read -r view resolution <<< "$spec"
	run_capture "$view" "$resolution" main-menu --main-menu 1.0
	run_capture "$view" "$resolution" hangar --hangar 1.0
	run_capture "$view" "$resolution" map --map 1.0
	run_capture "$view" "$resolution" shop --shop 1.0
done

echo "== captures de jeu, caméra centrée"
"$GODOT" --path "$ROOT" --script res://tools/capture_game_centered.gd

echo "== boutique mobile avec 35 modules (dernière page, flèches et aide)"
"$GODOT" --path "$ROOT" res://tools/capture_shop_inventory.tscn

echo "Captures écrites dans $OUT"
