#!/usr/bin/env bash
# Dérive l'APK universel release (package galaxysiegereborn.apk) depuis l'AAB release
# avec bundletool et le keystore de test local.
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

to_win_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -m "$1"
  else
    printf '%s\n' "$1"
  fi
}

if [ -z "${JAVA_HOME:-}" ]; then
  JAVA_HOME="$LOCALAPPDATA_WIN/Android/jdk-21"
  if [ ! -d "$JAVA_HOME" ] && [ -d "C:/Program Files/Java/jdk-21" ]; then
    JAVA_HOME="C:/Program Files/Java/jdk-21"
  fi
fi
ANDROID_HOME="${ANDROID_HOME:-$LOCALAPPDATA_WIN/Android/Sdk}"
BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-$ANDROID_HOME/build-tools/36.1.0}"
KEYSTORE="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$LOCALAPPDATA_WIN/Android/keystores/galaxy-siege-release.keystore}"
KEY_ALIAS="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-galaxysiege}"
PASSWORD_FILE="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD_FILE:-$LOCALAPPDATA_WIN/Android/keystores/galaxy-siege-release-password.txt}"
BUNDLETOOL_JAR="${BUNDLETOOL_JAR:-$LOCALAPPDATA_WIN/Temp/godot_export_setup/bundletool.jar}"
IN="${AAB:-build/android/GalaxySiegeReborn-0.10.1-release.aab}"
OUT="${1:-build/android/GalaxySiegeReborn-0.10.1-release.apk}"

for path in "$JAVA_HOME" "$ANDROID_HOME" "$BUILD_TOOLS" "$KEYSTORE" "$PASSWORD_FILE" "$BUNDLETOOL_JAR" "$IN"; do
  if [ ! -e "$path" ]; then
    echo "Chemin manquant : $path" >&2
    exit 1
  fi
done

# bundletool et Java attendent des chemins Windows même si l'appelant donne
# des chemins Git Bash (/tmp/...).
BUNDLETOOL_JAR="$(to_win_path "$BUNDLETOOL_JAR")"
KEYSTORE="$(to_win_path "$KEYSTORE")"
PASSWORD_FILE="$(to_win_path "$PASSWORD_FILE")"
IN="$(to_win_path "$IN")"

JAVA="$JAVA_HOME/bin/java"
[ -x "$JAVA" ] || JAVA="$JAVA_HOME/bin/java.exe"
if [ ! -x "$JAVA" ]; then
  echo "java introuvable dans $JAVA_HOME/bin." >&2
  exit 1
fi

AAPT="$BUILD_TOOLS/aapt"
[ -x "$AAPT" ] || AAPT="$BUILD_TOOLS/aapt.exe"
APKSIGNER_JAR="$BUILD_TOOLS/lib/apksigner.jar"
for path in "$AAPT" "$APKSIGNER_JAR"; do
  if [ ! -e "$path" ]; then
    echo "Outil Android manquant : $path" >&2
    exit 1
  fi
done

if ! command -v unzip >/dev/null 2>&1; then
  echo "unzip est introuvable ; il est requis pour extraire universal.apk." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/gs3_android_apk.XXXXXX")"
OUT_TMP=""
cleanup() {
  rm -rf "$TMP_DIR"
  if [ -n "$OUT_TMP" ]; then
    rm -f "$OUT_TMP"
  fi
}
trap cleanup EXIT
APKS="$TMP_DIR/release.apks"

"$JAVA" -jar "$BUNDLETOOL_JAR" build-apks \
  --bundle="$IN" \
  --output="$APKS" \
  --mode=universal \
  --ks="$KEYSTORE" \
  --ks-key-alias="$KEY_ALIAS" \
  --ks-pass="file:$PASSWORD_FILE" \
  --key-pass="file:$PASSWORD_FILE"

if ! unzip -q "$APKS" universal.apk -d "$TMP_DIR"; then
  echo "universal.apk absent de l'archive bundletool : $APKS" >&2
  exit 1
fi
APK_TMP="$TMP_DIR/universal.apk"
if [ ! -f "$APK_TMP" ]; then
  echo "APK universel non produit : $APK_TMP" >&2
  exit 1
fi

PACKAGE="$("$AAPT" dump badging "$APK_TMP" | tr -d '\r' | sed -n "s/^package: name='\([^']*\)'.*/\1/p" | head -n 1 || true)"
if [ "$PACKAGE" != "galaxysiegereborn.apk" ]; then
  echo "APK produit avec un mauvais package : ${PACKAGE:-inconnu} (attendu galaxysiegereborn.apk)" >&2
  exit 1
fi

if ! "$JAVA" -jar "$APKSIGNER_JAR" verify "$APK_TMP" >/dev/null 2>&1; then
  echo "APK produit mais signature invalide : $APK_TMP" >&2
  exit 1
fi

OUT_DIR="$(dirname "$OUT")"
mkdir -p "$OUT_DIR"
OUT_TMP="$(mktemp "$OUT_DIR/.gs3_apk.XXXXXX")"
cp "$APK_TMP" "$OUT_TMP"
mv -f "$OUT_TMP" "$OUT"
OUT_TMP=""

echo "APK universel signé (package galaxysiegereborn.apk, apksigner OK) : $OUT"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$OUT"
fi
