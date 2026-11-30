#!/usr/bin/env bash
# Fetch the GameAnalytics Godot plugin (prebuilt for iOS, Android arm64, Linux and macOS) into
# addons/GameAnalytics. It is not committed: its iOS libraries alone are ~100 MB.
#   scripts/ci/install_gameanalytics.sh
# Pinned to a reviewed commit of github.com/GameAnalytics/GA-SDK-GODOT (plugin 3.2.0).
set -euo pipefail

REPO="https://github.com/GameAnalytics/GA-SDK-GODOT.git"
COMMIT="${GA_SDK_COMMIT:-7c305aec5fa6505e0a387495c96d6c0aec77b12d}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$ROOT/addons/GameAnalytics"

if [[ -f "$DEST/plugin.cfg" && "$(cat "$DEST/.commit" 2>/dev/null)" == "$COMMIT" ]]; then
  echo "GameAnalytics plugin already installed ($COMMIT)"
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git -C "$TMP" init -q
git -C "$TMP" remote add origin "$REPO"
git -C "$TMP" fetch -q --depth 1 origin "$COMMIT"
git -C "$TMP" checkout -q FETCH_HEAD

mkdir -p "$ROOT/addons"
rm -rf "$DEST"
cp -R "$TMP/example/addons/GameAnalytics" "$DEST"
# Windows and web builds are not shipped.
rm -rf "$DEST/bin/windows" "$DEST/bin/web" "$DEST/web"
echo "$COMMIT" >"$DEST/.commit"
echo "GameAnalytics plugin installed: $(sed -n 's/^version="\(.*\)"/\1/p' "$DEST/plugin.cfg")"
