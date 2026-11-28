#!/usr/bin/env bash
# Unpack Godot's Android Gradle build template into res://android (what the editor's
# "Install Android Build Template" does; Godot 4.7 has no command-line flag for it).
set -euo pipefail
VERSION="${GODOT_VERSION:-4.7.2}"
TEMPLATES_DIR="$HOME/.local/share/godot/export_templates/${VERSION}.stable"
SRC="$TEMPLATES_DIR/android_source.zip"
[[ -f "$SRC" ]] || { echo "missing $SRC" >&2; exit 1; }
rm -rf android
mkdir -p android/build
unzip -q "$SRC" -d android/build
printf '%s' "${VERSION}.stable" > android/.build_version
touch android/build/.gdignore
echo "android build template $(cat android/.build_version) installed"
