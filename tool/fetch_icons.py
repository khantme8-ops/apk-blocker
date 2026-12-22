#!/usr/bin/env python3
"""Download the real brand SVG icons (Simple Icons) used by the app into
assets/icons/, each filled with the brand's official colour.

Source: the simple-icons npm package mirrored on jsDelivr
  - icons:  https://cdn.jsdelivr.net/npm/simple-icons@13/icons/<slug>.svg
  - colours: https://cdn.jsdelivr.net/npm/simple-icons@13/_data/simple-icons.json

    python3 tool/fetch_icons.py
"""
import json
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICON_DIR = os.path.join(ROOT, "assets", "icons")
MAP_FILE = os.path.join(ROOT, "lib", "icon_map.dart")

ICON_URL = "https://cdn.jsdelivr.net/npm/simple-icons@13/icons/%s.svg"
DATA_URL = "https://cdn.jsdelivr.net/npm/simple-icons@13/_data/simple-icons.json"


def slugs():
    text = open(MAP_FILE, encoding="utf-8").read()
    return sorted(set(re.findall(r":\s*'([a-z0-9]+)'", text)))


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()


def colour_map():
    """slug -> hex from the simple-icons data file."""
    data = json.loads(fetch(DATA_URL).decode("utf-8"))
    icons = data["icons"] if isinstance(data, dict) else data
    out = {}
    for item in icons:
        hexv = item.get("hex", "000000")
        title = item.get("title", "")
        out[re.sub(r"[^a-z0-9]+", "", title.lower())] = hexv
        src = item.get("source", "") or ""
        base = src.rsplit("/", 1)[-1]
        if base.endswith(".svg"):
            out[base[:-4].lower()] = hexv
    return out


def main():
    os.makedirs(ICON_DIR, exist_ok=True)
    wanted = slugs()
    try:
        colours = colour_map()
    except Exception as e:  # noqa: BLE001
        print("colour map failed:", e, file=sys.stderr)
        colours = {}

    ok = 0
    failed = []
    for slug in wanted:
        dest = os.path.join(ICON_DIR, slug + ".svg")
        if os.path.exists(dest) and os.path.getsize(dest) > 100:
            ok += 1
            continue
        try:
            svg = fetch(ICON_URL % slug).decode("utf-8")
            if not svg.startswith("<svg"):
                failed.append(slug)
                continue
            hexv = colours.get(slug, "000000")
            svg = svg.replace("<svg ", '<svg fill="#%s" ' % hexv, 1)
            with open(dest, "w", encoding="utf-8") as f:
                f.write(svg)
            ok += 1
        except Exception as e:  # noqa: BLE001
            failed.append(slug)
            print("failed:", slug, e, file=sys.stderr)
    print("icons ready: %d / %d" % (ok, len(wanted)))
    if failed:
        print("missing:", ", ".join(failed))
    return 0


if __name__ == "__main__":
    sys.exit(main())
