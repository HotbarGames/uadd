#!/usr/bin/env python3
"""Which translated addons are newer in the game than our translation (lesson 117).

  python3 tools/updated_addons.py            one line per addon: folder, our version, the game's version
  python3 tools/updated_addons.py --brief    one line for a hook; nothing when all are as translated

An addon updates in the game by itself, and its new texts stay English until an update run. Without this line the
owner was the one who found out. It reads only the TOC versions (about a second); drift.py says what changed.
Exit 1 when an addon is newer, 2 when no game folder is there, else 0.
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
from drift_sources import VERSION_FROM, toc  # noqa: E402

VERSIONS = HERE / "addon_versions.json"


def updated(addons, modules):
    """[(addon folder, recorded version, version in the game)] where the two differ; an addon not there is skipped."""
    out = []
    for mod, rec in sorted(modules.items()):
        folder = Path(addons) / VERSION_FROM.get(mod, rec["addon"])
        now = toc(folder)[0] if folder.is_dir() else None
        if now is not None and now != rec.get("version"):
            out.append((rec["addon"], rec.get("version"), now))
    return out


def main(args):
    if [x for x in args if x != "--brief"]:
        print("refused: only --brief")
        return 2
    live = AP.live_dir()
    if not live or not Path(live).is_dir():
        if not args:
            print("no game folder here")
        return 2
    rows = updated(live, json.loads(VERSIONS.read_text(encoding="utf-8"))["modules"])
    if not rows:
        if not args:
            print("every translated addon has the version we translated")
        return 0
    if args:
        names = ", ".join("%s %s -> %s" % r for r in rows[:8]) + (", ..." if len(rows) > 8 else "")
        print("%d addon(s) updated in the game since our translation, their new texts are English: %s. "
              "Run update-translations in this turn." % (len(rows), names))
    else:
        for r in rows:
            print("%s: %s -> %s" % r)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
