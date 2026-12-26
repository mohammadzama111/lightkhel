#!/usr/bin/env bash
# Build the LightKhel Android APK (armv7 + arm64 in one file).
# Needs KS_PATH, KS_ALIAS, KS_PASS in env for signing. The committed
# export_presets.cfg keeps those fields blank so no password lands in git.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${KS_PATH:?set KS_PATH to the keystore}"
: "${KS_ALIAS:?set KS_ALIAS to the key alias}"
: "${KS_PASS:?set KS_PASS to the keystore password}"
G="${GODOT:-godot}"
python3 - "$KS_PATH" "$KS_ALIAS" "$KS_PASS" <<'PY'
import sys, re
ks, alias, pw = sys.argv[1:4]
p = 'export_presets.cfg'
s = open(p).read()
s = re.sub(r'keystore/release="[^"]*"', f'keystore/release="{ks}"', s)
s = re.sub(r'keystore/release_user="[^"]*"', f'keystore/release_user="{alias}"', s)
s = re.sub(r'keystore/release_password="[^"]*"', f'keystore/release_password="{pw}"', s)
open(p, 'w').write(s)
PY
mkdir -p build/android
"$G" --headless --path . --import 2>&1 | tail -2
"$G" --headless --path . --export-release "Android Universal" build/android/lightkhel-universal.apk 2>&1 | tail -3
ls -l build/android/
