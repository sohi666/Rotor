#!/usr/bin/env bash
# Write the marketing version and build number into export_presets.cfg (working copy).
#   scripts/ci/set_version.sh <version> <build_number>
set -euo pipefail
version="$1" build="$2" f="export_presets.cfg"
sed -i.bak -E \
  -e "s/^version\/code=.*/version\/code=${build}/" \
  -e "s/^version\/name=.*/version\/name=\"${version}\"/" \
  -e "s/^application\/short_version=.*/application\/short_version=\"${version}\"/" \
  -e "s/^application\/version=.*/application\/version=\"${build}\"/" "$f"
rm -f "$f.bak"
grep -E '^(version/(code|name)|application/(short_version|version))=' "$f"
