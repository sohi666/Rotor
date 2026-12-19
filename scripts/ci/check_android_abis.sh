#!/usr/bin/env bash
# Every Android architecture an export preset builds must be covered by each native plugin's Android library.
# Dec 19, 2026: Cargo Swing 1.9.3 built armeabi-v7a while the GameAnalytics plugin ships arm64 only, so every 32-bit
# phone crashed at launch (UnsatisfiedLinkError: libGodotGameAnalytics.so not found; Play Console vitals). Since then
# the Godot games build arm64 only (Sohrab: "Apply the same fix to all"). Godot's names: armeabi-v7a = arm32, arm64-v8a = arm64.
# Run after the plugins are installed (the release workflow's Android job does, just before the export).
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 - <<'ABI'
import glob, re, sys
cfg = open("export_presets.cfg", encoding="utf-8").read()
names = {"armeabi-v7a": "arm32", "arm64-v8a": "arm64"}
presets = re.split(r"^\[preset\.\d+\]$", cfg, flags=re.M)[1:]
plugins = {g: set(re.findall(r"^android\.release\.(\w+)\s*=", open(g, encoding="utf-8").read(), re.M)) for g in glob.glob("addons/*/*.gdextension")}
bad = []
for p in presets:
    if 'platform="Android"' not in p:
        continue
    name = (re.search(r'^name="([^"]*)"', p, re.M) or [None, "?"])[1]
    want = {names.get(a, a) for a in re.findall(r"^architectures/([\w-]+)=true", p, re.M)}
    if "arm32" in want:
        bad.append(f'preset "{name}": builds armeabi-v7a; the Godot games build arm64 only (Dec 19, 2026)')
    for g, have in plugins.items():
        if have and want - have:
            bad.append(f'preset "{name}": {g} has an Android library for {sorted(have)} only, the preset builds {sorted(want)}')
    print(f'preset "{name}": android architectures {sorted(want)}')
print(f"native plugins checked: {len([h for h in plugins.values() if h])}")
for b in bad:
    print(b)
sys.exit(1 if bad else 0)
ABI
