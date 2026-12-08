#!/usr/bin/env bash
# Raw store captures from the game itself (headless Godot under xvfb), at each store's screen
# shape, in English and French: store-screenshots/raw/<device>/<locale>/<NN-name>.png.
# Then scripts/store/compose.py adds the captions and frames.
#   scripts/store/shots.sh [device ...]     (default: iphone69 ipad13 android)
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=store-screenshots/raw
declare -A RES=([iphone69]=1080x2340 [ipad13]=1560x2080 [android]=1080x1920)
# name | game arguments | seconds before the capture
SHOTS=(
  "01-vault|--wing=montreal --scene=play --level=40 --unlock=41|3"
  "02-story|--wing=montreal --scene=chapter --part=open|7"
  "03-wings|--open-all --wing=kyoto --unlock=31|3"
  "04-twists|--open-all --wing=cusco --scene=play --level=25 --unlock=26|3"
  "05-safe|--open-all --wing=venice --scene=safe|3"
  "06-hall|--treasures=all --scene=hall --hall-focus=1|3.5"
  "07-notebook|--wing=montreal --scene=notebook --unlock=41|3"
  "08-daily|--open-all --wing=cairo --scene=daily|3"
)
for dev in "${@:-iphone69 ipad13 android}"; do
  for dev1 in $dev; do
    for loc in en-US fr-CA; do
      lang=${loc%%-*}
      mkdir -p "$OUT/$dev1/$loc"
      for s in "${SHOTS[@]}"; do
        IFS='|' read -r name args at <<<"$s"
        png="$OUT/$dev1/$loc/$name.png"
        timeout 300 xvfb-run -a godot --path . --resolution "${RES[$dev1]}" -- --fresh $args --lang=$lang --shot="$PWD/$png" --shot-at="$at" >/dev/null 2>&1 || true
        [[ -s "$png" ]] && echo "$png" || echo "MISSING $png"
      done
    done
  done
done
