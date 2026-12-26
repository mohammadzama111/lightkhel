#!/usr/bin/env bash
# Build the LightKhel Android APK (armv7 + arm64 in one file).
#
# Signing details never touch the repo. This script copies the project into a
# throwaway directory, fills the keystore fields in THAT copy only, exports, and
# copies the APK back out. `export_presets.cfg` in the repo keeps blank fields,
# so a stray `git add -A` can never publish the password.
#
# Needs: LIGHTKHEL_KEYSTORE, LIGHTKHEL_KEY_ALIAS, LIGHTKHEL_KEY_PASS (env), and
# GODOT pointing at a Godot 4.7 binary.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LIGHTKHEL_KEYSTORE:?set LIGHTKHEL_KEYSTORE to the keystore path}"
: "${LIGHTKHEL_KEY_ALIAS:?set LIGHTKHEL_KEY_ALIAS to the key alias}"
: "${LIGHTKHEL_KEY_PASS:?set LIGHTKHEL_KEY_PASS to the keystore password}"
G="${GODOT:-godot}"

SRC="$(pwd)"
TMP="$(mktemp -d /tmp/lightkhel-build.XXXXXX)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT INT TERM

# project into the throwaway dir, minus anything generated
rsync -a --exclude '.godot/' --exclude 'build/' --exclude '*.apk' --exclude '*.idsig' "$SRC/" "$TMP/project/"

python3 - "$TMP/project/export_presets.cfg" "$LIGHTKHEL_KEYSTORE" "$LIGHTKHEL_KEY_ALIAS" "$LIGHTKHEL_KEY_PASS" <<'PY'
import sys, re
path, ks, alias, pw = sys.argv[1:5]
s = open(path).read()
s = re.sub(r'keystore/release="[^"]*"', f'keystore/release="{ks}"', s)
s = re.sub(r'keystore/release_user="[^"]*"', f'keystore/release_user="{alias}"', s)
s = re.sub(r'keystore/release_password="[^"]*"', f'keystore/release_password="{pw}"', s)
open(path, 'w').write(s)
PY

mkdir -p "$SRC/build/android"
"$G" --headless --path "$TMP/project" --import 2>&1 | tail -2
"$G" --headless --path "$TMP/project" --export-release "Android Universal" "$TMP/lightkhel-universal.apk" 2>&1 | tail -3
cp "$TMP/lightkhel-universal.apk" "$SRC/build/android/lightkhel-universal.apk"
ls -l "$SRC/build/android/"
