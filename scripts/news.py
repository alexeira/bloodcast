#!/usr/bin/env python3
"""Builds assets/news/<version>.json from CHANGELOG.md for the current version.

The changelog section is the one source for the full notes; the five card faces live here beside it.
`--check` verifies that package.blood, src/update.blood and the bundled file agree."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CARDS = {
    "0.7.0-alpha": [
        {"id": "connect", "title": "Let your agent edit",
         "desc": "One command, once. It cannot film your screen."},
        {"id": "ask", "title": "Ask for the video you want",
         "desc": "You see each change as it lands, and can undo it."},
    ],
    "0.6.0-alpha": [
        {"id": "splashes", "title": "Five click splashes",
         "desc": "Ring, ripple, pulse, streaks or splatter. Click the scene, or pick another kind."},
        {"id": "crop", "title": "Crop the picture",
         "desc": "Drag a corner of the red frame. Outside the crop the pointer and splash hide."},
        {"id": "picker", "title": "Pick any colour",
         "desc": "Drag the square and the hue. Grey and black keep the hue you were on."},
        {"id": "backdrops", "title": "Your own backdrops",
         "desc": "Patterns, a plain solid or your own image, with ground and ink colours."},
        {"id": "rail", "title": "One rail for the picture",
         "desc": "Backdrop, Zoom, Pointer, Camera and Text. Pick one; the right panel follows."},
    ],
}
COUNTS = ["", "One thing", "Two things", "Three things", "Four things", "Five things"]


def package_version():
    text = (ROOT / "package.blood").read_text(encoding="utf-8")
    m = re.search(r'^    version: "(.*)"$', text, re.M)
    if not m:
        raise SystemExit("news: package.blood has no version")
    return m.group(1)


def update_version():
    text = (ROOT / "src/update.blood").read_text(encoding="utf-8")
    m = re.search(r'^pub const VERSION: str = "(.*)"$', text, re.M)
    if not m:
        raise SystemExit("news: src/update.blood has no VERSION")
    return m.group(1)


def notes(version):
    # The app shows plain words.
    text = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8").replace("`", "")
    heading = "## " + version
    lines = text.splitlines()
    inside = False
    bullets = []
    current = None
    for line in lines:
        if line.startswith("## "):
            if inside:
                break
            inside = line == heading
            continue
        if not inside:
            continue
        if line.startswith("- "):
            if current is not None:
                bullets.append(current)
            current = line[2:].strip()
        elif current is not None and line.startswith("  ") and line.strip():
            current += " " + line.strip()
        elif not line.strip() and current is not None:
            bullets.append(current)
            current = None
    if current is not None:
        bullets.append(current)
    if not bullets:
        raise SystemExit(f"news: CHANGELOG.md has no notes under {heading}")
    out = []
    for text in bullets:
        m = re.match(r"^\*\*(.+?)\*\*[.:]?\s*(.*)$", text)
        if m:
            out.append({"title": m.group(1), "body": m.group(2)})
            continue
        if ": " in text:
            title, body = text.split(": ", 1)
            if len(title) <= 60:
                out.append({"title": title, "body": body})
                continue
        out.append({"title": "", "body": text})
    return out


def document(version):
    cards = CARDS.get(version, [])
    return {
        "version": version,
        "sub": f"{COUNTS[len(cards)]} to try, right here." if cards else "",
        "cards": cards,
        "changelog": notes(version),
    }


def rendered(version):
    return json.dumps(document(version), ensure_ascii=False, indent=2) + "\n"


def main():
    version = package_version()
    out = ROOT / "assets" / "news" / f"{version}.json"
    if "--check" in sys.argv:
        if update_version() != version:
            raise SystemExit(f"news: VERSION {update_version()} does not match package {version}")
        if not out.exists():
            raise SystemExit(f"news: {out.relative_to(ROOT)} is missing; run scripts/news.py")
        if out.read_text(encoding="utf-8") != rendered(version):
            raise SystemExit(f"news: {out.relative_to(ROOT)} is stale; run scripts/news.py")
        print("news: current")
        return
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(rendered(version), encoding="utf-8")
    print(out.relative_to(ROOT))


if __name__ == "__main__":
    main()
