#!/usr/bin/env bash
# Lance toutes les suites --verify-* puis l'audit des niveaux, sans s'arrêter
# à la première erreur (tous les journaux d'échec sont conservés).
# Usage : tools/verify_all.sh
#   GODOT=/chemin/vers/godot        impose le binaire Godot
#   VERIFY_TIMEOUT=600              délai par suite (300 s par défaut)
# Prérequis : bash (Git Bash sous Windows) et la commande `timeout`.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 2
TIMEOUT="${VERIFY_TIMEOUT:-300}"

# Les suites viennent des littéraux `"--verify-…"` de App._parse_args
# (commentaires exclus). Couvre `arg == "--verify-x"`, `begins_with("--verify-x=")`
# et une future table `match` ; un flag construit dynamiquement n'en sort aucun
# et le script s'arrête au lieu de tourner à vide.
APP="$ROOT/scripts/autoload/app.gd"
SUITES="$(grep -vE '^[[:space:]]*#' "$APP" \
	| grep -oE '"--verify-[A-Za-z0-9._-]+' \
	| sed 's/^"--verify-//' \
	| sort -u)"
if [ -z "$SUITES" ]; then
	echo "Aucun flag --verify-* trouvé dans $APP" >&2
	exit 2
fi

GODOT="${GODOT:-$(command -v godot || ls /c/Users/*/Downloads/Godot_v*-stable_win64.exe/Godot_v*-stable_win64_console.exe 2>/dev/null | head -1)}"
if [ ! -x "$GODOT" ]; then
	echo "Godot introuvable : exporte GODOT=/chemin/vers/godot" >&2
	exit 2
fi

DIR="$(mktemp -d "${TMPDIR:-/tmp}/gs3-verify-XXXXXX")" || exit 2
failed=""
# Le journal de la suite en échec est conservé pour le diagnostic.
cleanup() { [ -n "$failed" ] || rm -rf "$DIR"; }
trap cleanup EXIT

# Un checkout neuf n'a pas encore les `.import` des PNG HD. Godot doit les
# générer avant que les suites ne testent les textures, sinon le test HD
# échoue et le jeu retombe silencieusement sur les anciens boutons.
echo "Import des ressources Godot…"
import_log="$DIR/import.log"
timeout 180 "$GODOT" --headless --path "$ROOT" --import >"$import_log" 2>&1
import_code=$?
if [ "$import_code" -ne 0 ]; then
	echo "ÉCHEC de l'import Godot (code $import_code) :" >&2
	tr -d '\r' <"$import_log" | tail -20 >&2
	exit 2
fi

# Ordre alphabétique : stable et sans entretien, chaque suite restant sous la
# minute le tri « rapides d'abord » n'apportait rien.
suites=($SUITES)
statuses=()
echo "${#suites[@]} suites · godot : $GODOT"

for suite in "${suites[@]}"; do
	log="$DIR/$suite.log"
	start=$SECONDS
	timeout "$TIMEOUT" "$GODOT" --headless --path "$ROOT" -- "--verify-$suite" >"$log" 2>&1
	code=$?
	elapsed=$((SECONDS - start))
	# Ligne de synthèse de la suite (« X_REPORT {...} »), tronquée.
	info="$(grep -aoE '[A-Z_]*(REPORT|VERIFY) \{.*' -m1 "$log" | cut -c1-100 | tr -d '\r')"

	if [ "$code" -eq 0 ]; then
		printf '  OK    %-26s %3ss  %s\n' "--verify-$suite" "$elapsed" "$info"
		statuses+=("$suite:OK")
	else
		printf '  ÉCHEC %-26s %3ss  code %s\n' "--verify-$suite" "$elapsed" "$code"
		statuses+=("$suite:ÉCHEC")
		echo
		echo "--- journal de $log ---"
		tr -d '\r' <"$log" | tail -25
		failed="yes"
	fi
done

# L'audit des 128 niveaux ne publie pas de compteur `checks` : il est lancé
# explicitement après les suites et son code de sortie compte dans le bilan.
echo
echo "===== Audit des niveaux ====="
audit_log="$DIR/audit-levels.log"
start=$SECONDS
timeout "$TIMEOUT" "$GODOT" --headless --path "$ROOT" -- --audit-levels >"$audit_log" 2>&1
code=$?
elapsed=$((SECONDS - start))
info="$(grep -aoE 'LEVEL_AUDIT_REPORT \{.*' -m1 "$audit_log" | cut -c1-100 | tr -d '\r')"
if [ "$code" -eq 0 ]; then
	printf '  OK    %-26s %3ss  %s\n' "--audit-levels" "$elapsed" "$info"
	statuses+=("audit-levels:OK")
else
	printf '  ÉCHEC %-26s %3ss  code %s\n' "--audit-levels" "$elapsed" "$code"
	statuses+=("audit-levels:ÉCHEC")
	echo
	echo "--- journal de $audit_log ---"
	tr -d '\r' <"$audit_log" | tail -25
	failed="yes"
fi

echo
echo "===== Récapitulatif ====="
for status in "${statuses[@]}"; do
	label="${status%%:*}"
	if [ "$label" = "audit-levels" ]; then
		printf '  %-26s %s\n' "--audit-levels" "${status#*:}"
	else
		printf '  %-26s %s\n' "--verify-$label" "${status#*:}"
	fi
done
echo
if [ -n "$failed" ]; then
	echo "Échec : ${#statuses[@]}/$(( ${#suites[@]} + 1 )) contrôles exécutés, journaux dans $DIR"
	exit 1
fi
echo "Toutes les suites et l'audit passent ($(( ${#suites[@]} + 1 ))/$(( ${#suites[@]} + 1 )))."
