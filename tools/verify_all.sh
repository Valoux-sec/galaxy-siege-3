#!/usr/bin/env bash
# Lance toutes les suites --verify-* l'une après l'autre et s'arrête à la
# première en échec, puis vérifie les compteurs, la documentation et le
# garde-fou visuel.
# Usage : tools/verify_all.sh
#   GODOT=/chemin/vers/godot        impose le binaire Godot
#   VERIFY_TIMEOUT=1200             délai par suite (1200 s par défaut)
# Prérequis : bash (Git Bash sous Windows), python et la commande `timeout`.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 2
# Les textures HD composées à 8× rendent les suites les plus lourdes
# (`--verify-enemies`, `--verify-game`) longues ; le délai par défaut reste
# 1200 s pour ne pas couper un calcul sain.
TIMEOUT="${VERIFY_TIMEOUT:-1200}"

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

if [ -z "${GODOT:-}" ]; then
	if command -v godot >/dev/null 2>&1; then
		GODOT="$(command -v godot)"
	else
		GODOT="$(ls "$ROOT"/tools/godot/Godot_v*-stable_win64_console.exe 2>/dev/null | head -1)"
		if [ -z "$GODOT" ]; then
			GODOT="$(ls /c/Users/*/Downloads/Godot_v*-stable_win64.exe/Godot_v*-stable_win64_console.exe 2>/dev/null | head -1)"
		fi
	fi
fi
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

# Ordre alphabétique : stable et sans entretien. Les durées vont de quelques
# secondes à dix minutes, donc un tri « rapides d'abord » n'apporterait rien.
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
	echo "Arrêt sur $failed : ${#statuses[@]}/${#suites[@]} suites exécutées, journal dans $DIR"
	exit 1
fi
echo "Toutes les suites passent (${#suites[@]}/${#suites[@]})."

echo
echo "===== Comparaison visuelle ====="
# Les suites d'écrans réécrivent les rendus cités par le garde-fou visuel :
# régénérer le rapport de comparaison ici pour qu'il reste plus récent qu'eux.
if ! python "$ROOT/tools/compare_renders.py"; then
	echo "ÉCHEC : la comparaison visuelle ne passe pas." >&2
	exit 1
fi

echo
echo "===== Compteurs documentés ====="
if ! python "$ROOT/tools/check_counters.py"; then
	echo "ÉCHEC : les compteurs documentés ne suivent pas les rapports." >&2
	exit 1
fi

echo
echo "===== Cohérence documentaire ====="
if ! python "$ROOT/tools/check_docs.py"; then
	echo "ÉCHEC : la documentation ou le build ne sont pas cohérents." >&2
	exit 1
fi

echo
echo "===== Hygiène des exports ====="
if ! python "$ROOT/tools/check_export_hygiene.py"; then
	echo "ÉCHEC : hygiène des exports ou licences." >&2
	exit 1
fi

echo
echo "===== Garde-fou visuel ====="
if ! python "$ROOT/tools/check_visual_guard.py" --self-test; then
	echo "ÉCHEC : auto-test du garde-fou visuel." >&2
	exit 1
fi
if ! python "$ROOT/tools/check_visual_guard.py"; then
	echo "ÉCHEC : le rapport visuel manque, vieillit ou sort des seuils." >&2
	exit 1
fi
