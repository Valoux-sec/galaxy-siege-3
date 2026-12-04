#!/usr/bin/env bash
# Lance toutes les suites --verify-* l'une après l'autre, s'arrête à la
# première en échec et affiche un récapitulatif.
#
#   tools/verify_all.sh
#   GODOT=/chemin/vers/godot tools/verify_all.sh
#
# Chaque suite tourne dans son propre processus (`godot --headless ... --`
# `--verify-x`) parce qu'elle termine elle-même le moteur : c'est pour cette
# raison qu'un simple flag `--verify-all` ne peut pas les enchaîner.
# Prérequis : bash (Git Bash sous Windows) et la commande `timeout`.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

## Ordre volontaire : suites rapides d'abord, pour échouer tôt et éviter de
## payer les suites longues (game, enemies) quand une régression est évidente.
SUITES="data generators ship hangar-ui screens modules audio map-nav progress crystal-return reward-recovery game enemies"
TIMEOUT_SECONDS="${VERIFY_TIMEOUT:-300}"

find_godot() {
	if [ -n "${GODOT:-}" ]; then
		printf '%s' "$GODOT"
		return
	fi
	if command -v godot >/dev/null 2>&1; then
		command -v godot
		return
	fi
	local candidate
	for candidate in \
		"/c/Users/"*/Downloads/Godot_v*-stable_win64.exe/Godot_v*-stable_win64_console.exe \
		"/c/Users/"*/Downloads/Godot_v*-stable_win64.exe/Godot_v*-stable_win64.exe \
		"/Users/"*/Downloads/Godot.app/Contents/MacOS/Godot; do
		if [ -x "$candidate" ]; then
			printf '%s' "$candidate"
			return
		fi
	done
}

GODOT_BIN="$(find_godot)"
if [ -z "$GODOT_BIN" ]; then
	echo "Godot introuvable : exporte GODOT=/chemin/vers/godot" >&2
	exit 2
fi

LOGDIR="$(mktemp -d "${TMPDIR:-/tmp}/gs3-verify-XXXXXX")" || exit 2
CLEANUP_LOGS=1
SUMMARY="$LOGDIR/summary.tsv"
: > "$SUMMARY"

cleanup() {
	if [ "$CLEANUP_LOGS" -eq 1 ]; then
		rm -rf "$LOGDIR"
	fi
}
trap cleanup EXIT

## Ligne de synthèse d'un journal : la ligne « XXX_REPORT {...} » de la suite,
## sinon sa dernière occurrence de "ok": true/false. Tronquée pour rester lisible.
summary_of() {
	local log="$1" line
	line="$(tr -d '\r' < "$log" | grep -aE '^[A-Z][A-Z_]*REPORT ' | head -1)"
	if [ -z "$line" ]; then
		line="$(tr -d '\r' < "$log" | grep -aE '"ok":(true|false)' | tail -1)"
	fi
	printf '%s' "$line" | cut -c1-100
}

total_suites=$(printf '%s\n' $SUITES | wc -l | tr -d ' ')
echo "Suites --verify-* : $total_suites (godot : $GODOT_BIN)"
echo

index=0
failed=""
for suite in $SUITES; do
	index=$((index + 1))
	flag="--verify-$suite"
	log="$LOGDIR/$suite.log"
	start=$SECONDS
	timeout "$TIMEOUT_SECONDS" "$GODOT_BIN" --headless --path "$ROOT" -- "$flag" > "$log" 2>&1
	code=$?
	duration=$((SECONDS - start))
	detail="$(summary_of "$log")"

	if [ "$code" -eq 0 ]; then
		printf '[%2d/%2d] OK    %-22s %3ss  %s\n' "$index" "$total_suites" "$flag" "$duration" "$detail"
		printf '%s\tOK\t%ss\t%s\n' "$flag" "$duration" "$detail" >> "$SUMMARY"
	else
		if [ "$code" -eq 124 ]; then
			reason="délai de ${TIMEOUT_SECONDS}s dépassé"
		else
			reason="code $code"
		fi
		printf '[%2d/%2d] ÉCHEC %-22s %3ss  %s\n' "$index" "$total_suites" "$flag" "$duration" "$reason"
		printf '%s\tÉCHEC\t%ss\t%s\n' "$flag" "$duration" "$reason" >> "$SUMMARY"
		failed="$flag"
		# On garde le journal en échec pour le diagnostic.
		CLEANUP_LOGS=0
		echo
		echo "--- journal complet : $log ---"
		tr -d '\r' < "$log" | tail -30
		break
	fi
done

echo
echo "===== Récapitulatif ====="
awk -F'\t' '{ printf "  %-24s %-6s %-6s %s\n", $1, $2, $3, $4 }' "$SUMMARY"
echo
if [ -n "$failed" ]; then
	echo "Arrêt sur $failed (les suivantes n'ont pas tourné)."
	echo "Journaux conservés dans : $LOGDIR"
	exit 1
fi
echo "Toutes les suites passent ($total_suites/$total_suites)."
exit 0
