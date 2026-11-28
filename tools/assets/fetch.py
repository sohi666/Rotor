#!/usr/bin/env python3
"""
CC0 art from Poly Haven (https://polyhaven.com, all assets CC0), fetched on GitHub's runners
because the dev sandbox can't reach the site. Driven by tools/assets/request.json:
  {"catalog": ["textures:metal", "hdris:indoor"]}   -> writes tools/assets/catalog/*.json (slugs + tags)
  {"textures": ["slug", ...], "hdris": ["slug", ...], "res": "1k"}
     -> assets/textures/<slug>/{diff,nor_gl,rough,metal,ao}.jpg  and  assets/hdri/<slug>.hdr
"""
import json, os, sys, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
API = "https://api.polyhaven.com"
UA = {"User-Agent": "rotor-build/1.0 (github actions)"}


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return r.read()


def catalog(spec):
    kind, cat = spec.split(":")
    data = json.loads(get(f"{API}/assets?t={kind}&c={cat}"))
    out = ROOT / "tools/assets/catalog"
    out.mkdir(parents=True, exist_ok=True)
    rows = {k: {"name": v.get("name"), "tags": v.get("tags", []), "categories": v.get("categories", []),
                "downloads": v.get("download_count", 0)} for k, v in data.items()}
    rows = dict(sorted(rows.items(), key=lambda kv: -kv[1]["downloads"]))
    (out / f"{kind}-{cat}.json").write_text(json.dumps(rows, indent=1))
    print(f"catalog {spec}: {len(rows)} assets")


MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "Rough": "rough", "Metal": "metal", "AO": "ao", "Displacement": "disp"}


def texture(slug, res):
    files = json.loads(get(f"{API}/files/{slug}"))
    dest = ROOT / "assets/textures" / slug
    dest.mkdir(parents=True, exist_ok=True)
    got = []
    for key, short in MAPS.items():
        if key not in files or short == "disp":
            continue
        entry = files[key].get(res) or files[key].get("1k")
        fmt = entry.get("jpg") or entry.get("png")
        url = fmt["url"]
        ext = ".jpg" if "jpg" in entry else ".png"
        (dest / f"{short}{ext}").write_bytes(get(url))
        got.append(short)
    print(f"texture {slug}: {', '.join(got)}")


def hdri(slug, res):
    files = json.loads(get(f"{API}/files/{slug}"))
    url = files["hdri"][res]["hdr"]["url"]
    dest = ROOT / "assets/hdri"
    dest.mkdir(parents=True, exist_ok=True)
    (dest / f"{slug}.hdr").write_bytes(get(url))
    print(f"hdri {slug}")


def main():
    req = json.loads((ROOT / "tools/assets/request.json").read_text())
    for spec in req.get("catalog", []):
        catalog(spec)
    res = req.get("res", "1k")
    for slug in req.get("textures", []):
        texture(slug, res)
    for slug in req.get("hdris", []):
        hdri(slug, req.get("hdri_res", "1k"))
    lic = ROOT / "assets/licenses/polyhaven.txt"
    lic.parent.mkdir(parents=True, exist_ok=True)
    lic.write_text("Textures and HDRIs from Poly Haven (https://polyhaven.com), CC0 1.0 Universal.\n")


if __name__ == "__main__":
    sys.exit(main())
