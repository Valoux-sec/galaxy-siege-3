#!/usr/bin/env bash
# Exporte un AAB Android signé avec le keystore de test local.
# Le mot de passe est lu hors du dépôt ; aucun secret n'est écrit ici.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [ -z "${LOCALAPPDATA:-}" ]; then
  echo "LOCALAPPDATA est vide ; lancer ce script depuis Git Bash sous Windows." >&2
  exit 1
fi

if command -v cygpath >/dev/null 2>&1; then
  LOCALAPPDATA_WIN="$(cygpath -m "$LOCALAPPDATA")"
else
  LOCALAPPDATA_WIN="$LOCALAPPDATA"
fi

if [ -z "${JAVA_HOME:-}" ]; then
  JAVA_HOME="$LOCALAPPDATA_WIN/Android/jdk-21"
  if [ ! -d "$JAVA_HOME" ] && [ -d "C:/Program Files/Java/jdk-21" ]; then
    JAVA_HOME="C:/Program Files/Java/jdk-21"
  fi
fi
ANDROID_HOME="${ANDROID_HOME:-$LOCALAPPDATA_WIN/Android/Sdk}"
KEYSTORE="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$LOCALAPPDATA_WIN/Android/keystores/galaxy-siege-release.keystore}"
KEY_ALIAS="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-galaxysiege}"
PASSWORD_FILE="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD_FILE:-$LOCALAPPDATA_WIN/Android/keystores/galaxy-siege-release-password.txt}"
GODOT="${GODOT:-godot}"
EXPECTED_PACKAGE="galaxysiegereborn.apk"
EXPECTED_LABEL="Galaxy Siege: Reborn"
BUNDLETOOL_JAR="${BUNDLETOOL_JAR:-$LOCALAPPDATA_WIN/Temp/godot_export_setup/bundletool.jar}"
# Ne pas écraser les artefacts historiques de build/android/.
OUT="${1:-build/android/GalaxySiegeReborn-0.10.0-release.aab}"

for path in "$JAVA_HOME" "$ANDROID_HOME" "$KEYSTORE" "$PASSWORD_FILE" "$BUNDLETOOL_JAR" "android/build"; do
  if [ ! -e "$path" ]; then
    echo "Chemin manquant : $path" >&2
    exit 1
  fi
done

if ! command -v "$GODOT" >/dev/null 2>&1 && [ ! -x "$GODOT" ]; then
  echo "Godot introuvable. Définir GODOT=/chemin/vers/godot." >&2
  exit 1
fi

# Godot ne doit pas importer le template Android (sinon Gradle voit des
# res/*.webp.import et échoue). Ces fichiers sont générés et ignorés par Git.
touch android/build/.gdignore
find android/build -type f -name '*.import' -delete

export JAVA_HOME ANDROID_HOME
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="${GRADLE_OPTS:--Dorg.gradle.daemon=false}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$KEY_ALIAS"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(tr -d '\r\n' < "$PASSWORD_FILE")"

mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --verbose --path "$ROOT" \
  --export-release "Android AAB Release" "$OUT"

if [ ! -f "$OUT" ]; then
  echo "L'AAB n'a pas été produit : $OUT" >&2
  exit 1
fi

JARSIGNER="$JAVA_HOME/bin/jarsigner"
if [ ! -x "$JARSIGNER" ]; then
  JARSIGNER="$JAVA_HOME/bin/jarsigner.exe"
fi
if [ ! -x "$JARSIGNER" ]; then
  echo "jarsigner introuvable dans $JAVA_HOME/bin." >&2
  exit 1
fi
if ! "$JARSIGNER" -verify "$OUT" >/dev/null 2>&1; then
  echo "AAB produit mais signature JAR invalide : $OUT" >&2
  exit 1
fi

JAVA="$JAVA_HOME/bin/java"
[ -x "$JAVA" ] || JAVA="$JAVA_HOME/bin/java.exe"
if [ ! -x "$JAVA" ]; then
  echo "java introuvable dans $JAVA_HOME/bin." >&2
  exit 1
fi
if command -v cygpath >/dev/null 2>&1; then
  BUNDLETOOL_JAR_WIN="$(cygpath -m "$BUNDLETOOL_JAR")"
  OUT_WIN="$(cygpath -m "$OUT")"
else
  BUNDLETOOL_JAR_WIN="$BUNDLETOOL_JAR"
  OUT_WIN="$OUT"
fi
MANIFEST_PACKAGE="$("$JAVA" -jar "$BUNDLETOOL_JAR_WIN" dump manifest --bundle="$OUT_WIN" 2>/dev/null | tr -d '\r' | grep -o 'package="[^"]*"' | head -n 1 | cut -d'"' -f2 || true)"
if [ "$MANIFEST_PACKAGE" != "$EXPECTED_PACKAGE" ]; then
  echo "AAB produit avec un mauvais package : ${MANIFEST_PACKAGE:-inconnu} (attendu $EXPECTED_PACKAGE)" >&2
  exit 1
fi
MANIFEST_LABEL="$("$JAVA" -jar "$BUNDLETOOL_JAR_WIN" dump resources --bundle="$OUT_WIN" --resource=string/godot_project_name_string --values 2>/dev/null | tr -d '\r' | sed -n 's/.*\[STR\] "\(.*\)"/\1/p' | head -n 1 || true)"
if [ "$MANIFEST_LABEL" != "$EXPECTED_LABEL" ]; then
  echo "AAB produit avec un mauvais nom affiché : ${MANIFEST_LABEL:-inconnu} (attendu $EXPECTED_LABEL)" >&2
  exit 1
fi
if ! "$JAVA" -jar "$BUNDLETOOL_JAR_WIN" validate --bundle="$OUT_WIN" >/dev/null 2>&1; then
  echo "AAB produit mais invalide pour bundletool : $OUT" >&2
  exit 1
fi

echo "AAB signé (jarsigner et bundletool OK, package $EXPECTED_PACKAGE, nom $EXPECTED_LABEL) : $OUT"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$OUT"
fi
