#!/usr/bin/env python3
"""Download the real brand SVG icons (Simple Icons, official brand colours)
used by the app into assets/icons/.

Run this once before `flutter pub get` / `flutter build apk`:

    python3 tool/fetch_icons.py
"""
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICON_DIR = os.path.join(ROOT, "assets", "icons")
MAP_FILE = os.path.join(ROOT, "lib", "icon_map.dart")


def slugs():
    text = open(MAP_FILE, encoding="utf-8").read()
    return sorted(set(re.findall(r":\s*'([a-z0-9]+)'", text)))


def main():
    os.makedirs(ICON_DIR, exist_ok=True)
    wanted = slugs()
    ok = 0
    failed = []
    for slug in wanted:
        dest = os.path.join(ICON_DIR, slug + ".svg")
        if os.path.exists(dest) and os.path.getsize(dest) > 100:
            ok += 1
            continue
        url = "https://cdn.simpleicons.org/" + slug
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=20) as r:
                data = r.read()
            if data.startswith(b"<svg"):
                with open(dest, "wb") as f:
                    f.write(data)
                ok += 1
            else:
                failed.append(slug)
        except Exception as e:  # noqa: BLE001
            failed.append(slug)
            print("failed:", slug, e, file=sys.stderr)
    print("icons ready: %d / %d" % (ok, len(wanted)))
    if failed:
        print("missing:", ", ".join(failed))
    return 0


if __name__ == "__main__":
    sys.exit(main())
