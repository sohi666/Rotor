#!/usr/bin/env bash
# Gameplay clips for the ad reel, rendered by the game itself at native 1080x1920 (no stretching).
# Movie Maker records at the project's viewport size (720x1560, a phone), so a temporary
# override.cfg sets a 9:16 viewport and a 1080x1920 window for the render, then is removed.
#   scripts/store/reel_shots.sh OUT_DIR [name ...]
set -uo pipefail
cd "$(dirname "$0")/../.."
OUT=$1; shift
mkdir -p "$OUT"
declare -A SHOT=(
  [hook]="--wing=montreal --scene=play --level=14 --unlock=15 --autoplay=1.0 --quit-at=6.5"
  [hint]="--wing=montreal --scene=play --level=12 --unlock=13 --hint-at=0.8 --quit-at=5"
  [finale]="--wing=montreal --scene=finale --finale-k=2 --autoplay=0.8 --quit-at=13"
  [cairo]="--wing=cairo --scene=play --level=14 --unlock=15 --autoplay=1.0 --quit-at=6"
  [kyoto]="--wing=kyoto --scene=play --level=14 --unlock=15 --autoplay=1.0 --quit-at=6"
  [prague]="--wing=prague --scene=play --level=14 --unlock=15 --autoplay=1.0 --quit-at=6"
  [venice]="--wing=venice --scene=play --level=12 --unlock=13 --autoplay=1.0 --quit-at=8.5"
  [cusco]="--wing=cusco --scene=play --level=12 --unlock=13 --autoplay=1.0 --quit-at=6"
  [safe]="--wing=montreal --scene=safe --autoplay=0.6 --quit-at=9"
  [orrery]="--wing=prague --scene=orrery --autoplay=0.8 --quit-at=8"
  [hall]="--treasures=all --scene=hall --hall-tour=3.4 --quit-at=4.6"
)
cat > override.cfg <<'CFG'
[display]
window/size/viewport_width=720
window/size/viewport_height=1280
window/size/window_width_override=1080
window/size/window_height_override=1920
CFG
trap 'rm -f override.cfg' EXIT
for name in "${@:-hook finale cairo kyoto prague venice cusco safe orrery hall}"; do
  for n in $name; do
    t0=$(date +%s)
    timeout 3000 xvfb-run -a -s "-screen 0 1200x2000x24" godot --path . --rendering-driver opengl3 \
      --write-movie "$OUT/$n.avi" --fixed-fps 30 -- --fresh --open-all --no-music ${SHOT[$n]} >"$OUT/$n.log" 2>&1
    echo "$n $(ffprobe -v error -show_entries stream=width,height:format=duration -of csv=p=0 "$OUT/$n.avi" 2>/dev/null | tr '\n' ' ') $(( $(date +%s) - t0 ))s"
  done
done
