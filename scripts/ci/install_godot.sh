#!/usr/bin/env bash
# Install the pinned Godot editor (and optionally export templates) on a CI runner.
#   scripts/ci/install_godot.sh [--templates]
# Prints nothing secret. Writes GODOT_BIN to $GITHUB_ENV when available.
set -euo pipefail

VERSION="${GODOT_VERSION:-4.7.2}"
TAG="${VERSION}-stable"
BASE="https://github.com/godotengine/godot-builds/releases/download/${TAG}"
DEST="${GODOT_HOME:-$HOME/godot}"
mkdir -p "$DEST"

case "$(uname -s)" in
  Linux)
    ZIP="Godot_v${TAG}_linux.x86_64.zip"
    BIN="$DEST/Godot_v${TAG}_linux.x86_64"
    TEMPLATES_DIR="$HOME/.local/share/godot/export_templates/${VERSION}.stable"
    ;;
  Darwin)
    ZIP="Godot_v${TAG}_macos.universal.zip"
    BIN="$DEST/Godot.app/Contents/MacOS/Godot"
    TEMPLATES_DIR="$HOME/Library/Application Support/Godot/export_templates/${VERSION}.stable"
    ;;
  *) echo "unsupported OS" >&2; exit 1 ;;
esac

if [[ ! -x "$BIN" ]]; then
  curl -fsSL --retry 3 -o "$DEST/godot.zip" "$BASE/$ZIP"
  unzip -q -o "$DEST/godot.zip" -d "$DEST"
  rm -f "$DEST/godot.zip"
  chmod +x "$BIN"
fi
"$BIN" --headless --version

if [[ "${1:-}" == "--templates" && ! -f "$TEMPLATES_DIR/version.txt" ]]; then
  mkdir -p "$TEMPLATES_DIR"
  curl -fsSL --retry 3 -o "$DEST/templates.tpz" "$BASE/Godot_v${TAG}_export_templates.tpz"
  unzip -q -o "$DEST/templates.tpz" -d "$DEST/tpz"
  cp -R "$DEST/tpz/templates/." "$TEMPLATES_DIR/"
  rm -rf "$DEST/tpz" "$DEST/templates.tpz"
  echo "templates: $(cat "$TEMPLATES_DIR/version.txt")"
fi

if [[ -n "${GITHUB_ENV:-}" ]]; then
  echo "GODOT_BIN=$BIN" >>"$GITHUB_ENV"
fi
