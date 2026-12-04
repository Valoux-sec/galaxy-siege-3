#!/usr/bin/env bash
# Lance toutes les suites --verify-* l'une après l'autre et s'arrête à la
# première en échec. Usage : tools/verify_all.sh
#   GODOT=/chemin/vers/godot        impose le binaire Godot
#   VERIFY_TIMEOUT=600              délai par suite (300 s par défaut)
# Prérequis : bash (Git Bash sous Windows) et la commande `timeout`.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 2
TIMEOUT="${VERIFY_TIMEOUT:-300}"

# La liste vient des flags `--verify-*` réellement déclarés par App.parse_args :
# un nouveau flag est pris en compte sans toucher à ce script.
APP="$ROOT/scripts/autoload/app.gd"
SUITES="$(grep -oE '"--verify-[a-z0-9-]+"' "$APP" | tr -d '"' | sed 's/\-\-verify-//' | sort -u)"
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

set -- $SUITES
total=$#
statuses=()
echo "$total suites · godot : $GODOT"

for suite in $SUITES; do
	log="$DIR/$suite.log"
	start=$SECONDS
	timeout "$TIMEOUT" "$GODOT" --headless --path "$ROOT" -- "--verify-$suite" >"$log" 2>&1
	code=$?
	elapsed=$((SECONDS - start))
	# Ligne de synthèse de la suite (« X_REPORT {...} »), tronquée.
	info="$(tr -d '\r' <"$log" | grep -aoE '[A-Z_]*(REPORT|VERIFY) \{.*' | head -1 | cut -c1-100)"

	if [ "$code" -eq 0 ]; then
		printf '  OK    %-26s %3ss  %s\n' "--verify-$suite" "$elapsed" "$info"
		statuses+=("$suite:OK")
	else
		printf '  ÉCHEC %-26s %3ss  code %s\n' "--verify-$suite" "$elapsed" "$code"
		statuses+=("$suite:ÉCHEC")
		echo
		echo "--- journal de $log ---"
		tr -d '\r' <"$log" | tail -25
		failed="--verify-$suite"
		break
	fi
done

echo
echo "===== Récapitulatif ====="
for status in "${statuses[@]}"; do
	printf '  %-26s %s\n' "--verify-${status%%:*}" "${status#*:}"
done
echo
if [ -n "$failed" ]; then
	echo "Arrêt sur $failed : ${#statuses[@]}/$total suites exécutées, journal dans $DIR"
	exit 1
fi
echo "Toutes les suites passent ($total/$total)."
