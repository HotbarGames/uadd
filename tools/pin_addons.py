"""Pin the other addons the checks read: copy them from the game into local/addons-pinned/ (docs/LESSONS7.md 58).

python3 tools/pin_addons.py                 pin every addon the tools read (each replaces its old pin)
python3 tools/pin_addons.py --only Questie  pin one (more than once for more)
python3 tools/pin_addons.py --status        what changed in the game since the pin (information only, exit 0)

The checks and tools read the pin (tools/addons_path.py), so an addon the owner updates in the game never fails a
push: drift.py shows it as a note. Pin when you start an update (the update-translations skill, step 1), then
translate what drift.py shows. The pin is git-ignored (it holds the addons' English) and lives in the main
checkout, so a worktree and the pre-push hook's temp copy find it too.
Copied: the text files the tools read (KEEP: .lua .xml .toc .txt .md .json), fonts (the box and width checks
measure them) and licence files; never sounds or pictures. manifest.json: per folder its TOC version, the date
pinned, files, bytes and a stamp (sha1 of each copied file's path, size and mtime) to compare with the game.
Standard library only.
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402

KEEP = (".lua", ".xml", ".toc", ".txt", ".md", ".json", ".ttf", ".otf")
LICENCE = re.compile(r"^(licen[cs]e|copying)", re.I)
# Folders the tools read besides the modules' addons and copy_scan's licence lists.
EXTRA = {
    "UALLF": "game names: game_names_src.py, the DJ prose, the harness",
    "ClassicUA": "game names: test_ofa_text.py, the harness",
    "QuestieDB": "the harness runs Questie on it",
    "Bagnon_Config": "flow_bagnon.py loads it after login",
    "Scrap_Config": "flow_scrap.py loads it after login",
    "Scrap_Merchant": "flow_scrap.py loads it after login",
    "Mastercraft_Inbox": "copy_scan.py (all rights reserved)",
}
# Suites a tool reads by a folder pattern (lesson 81): every game folder that matches is pinned too. A tool that
# globs addon folders by a name pattern has its pattern here (tools/test_addons_path.py SuitesPinned).
SUITES = {
    "EllesmereUI*": "eui_reach.py and eui_source.py read every EllesmereUI* folder (its sub-addons, EllesmereUILocales)",
}
MANIFEST = "manifest.json"


def folders(live=None):
    """Every addon folder the tools read, sorted: the modules' addons, copy_scan's lists, EXTRA, and each folder of
    the game (live) that matches a SUITES pattern."""
    import copy_scan
    from drift_sources import MODULES
    names = {m[0] for m in MODULES.values()} | set(copy_scan.RESTRICTED) | set(copy_scan.ALLOWED) | set(EXTRA)
    if live and os.path.isdir(live):
        names |= {p.name for pat in SUITES for p in Path(live).glob(pat) if p.is_dir()}
    return sorted(names)


def kept(folder):
    """[(relative path, Path)] of the files to copy, sorted."""
    out = []
    for dirpath, dirnames, files in os.walk(folder):
        dirnames.sort()
        for f in files:
            if f.lower().endswith(KEEP) or LICENCE.match(f):
                p = Path(dirpath) / f
                out.append((p.relative_to(folder).as_posix(), p))
    return sorted(out)


def version(folder):
    """The TOC Version: from the TOC named as the folder, else the first TOC with one; None when none."""
    tocs = sorted(Path(folder).glob("*.toc"))
    for t in [t for t in tocs if t.stem.lower() == Path(folder).name.lower()] + tocs:
        m = re.search(r"^## Version:\s*(.*?)\s*$", t.read_text(encoding="utf-8-sig", errors="replace"), re.M)
        if m:
            return m.group(1)
    return None


def stamp(folder):
    """(files, bytes, sha1 of path, size and mtime of each kept file)."""
    h, n, size = hashlib.sha1(), 0, 0
    for rel, p in kept(folder):
        st = p.stat()
        h.update(f"{rel}\0{st.st_size}\0{int(st.st_mtime)}\n".encode())
        n, size = n + 1, size + st.st_size
    return n, size, h.hexdigest()


def load(pin):
    try:
        return json.loads((pin / MANIFEST).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"addons": {}}


def pin_one(name, live, pin):
    """Copy one folder into the pin; its manifest row, or None when the game does not have it."""
    src = Path(live) / name
    if not src.is_dir():
        return None
    tmp, dst = pin / (".new-" + name), pin / name
    shutil.rmtree(tmp, ignore_errors=True)
    for rel, p in kept(src):
        out = tmp / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, out)
    tmp.mkdir(parents=True, exist_ok=True)
    shutil.rmtree(dst, ignore_errors=True)
    tmp.rename(dst)
    n, size, sha = stamp(dst)
    return {"version": version(dst), "pinned": datetime.date.today().isoformat(), "files": n, "bytes": size,
            "stamp": sha}


def status(pin=None, live=None, names=None, deep=True):
    """Lines: each addon whose game copy differs from its pin (version, or with deep its files when the version
    is the same; deep stats every file in the game, about 10 s)."""
    pin = Path(pin) if pin else AP.pin_dir()
    if pin is None:
        return []
    live = Path(live or AP.live_dir())
    if not live.is_dir():
        return []
    rows = load(pin)["addons"]
    out = []
    for name in sorted(names or rows):
        row, src = rows.get(name), live / name
        if not row:
            if src.is_dir():
                out.append(f"{name}: in the game, not pinned")
            continue
        if not src.is_dir():
            continue                      # removed from the game: the pin keeps it
        v = version(src)
        if v != row["version"]:
            out.append(f"{name}: {row['version']} -> {v}")
        elif deep and stamp(src)[2] != row["stamp"]:
            out.append(f"{name}: {v}, files changed")
    return out


def note():
    """For check_repo.py: [] or one line, never a problem. Versions only (fast)."""
    if os.environ.get("UADD_ADDONS_DIR"):
        return []
    if AP.pin_dir() is None:
        return ["addons: no pin (local/addons-pinned/), the checks read the live game: python3 tools/pin_addons.py"]
    lines = status(deep=False)
    return [f"addons: {len(lines)} changed in the game since the pin ({'; '.join(lines)}); "
            "pin them when you start an update: python3 tools/pin_addons.py"] if lines else []


def game_lines(addons_arg=None):
    """For drift.py --json: the addons the game has newer than the pin ([] with --addons or $UADD_ADDONS_DIR)."""
    if addons_arg or os.environ.get("UADD_ADDONS_DIR"):
        return []
    return status()


def game_note(addons_arg=None):
    """For drift.py: its part "game vs pin", information only (never changes its exit code)."""
    if addons_arg or os.environ.get("UADD_ADDONS_DIR"):
        return []
    if AP.pin_dir() is None:
        return ["", "game vs pin: no pin, so the live game was read. Make one: python3 tools/pin_addons.py"]
    lines = game_lines()
    if not lines:
        return ["", "game vs pin: the same"]
    return ["", f"game vs pin: {len(lines)} addon(s) updated in the game since the pin (information only). Pin "
                "them when you start an update: python3 tools/pin_addons.py, then run drift again."] + \
        ["  " + ln for ln in lines]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--only", action="append", help="pin only this folder (more than once for more)")
    ap.add_argument("--status", action="store_true", help="what changed in the game since the pin")
    a = ap.parse_args(argv)
    if a.status:
        lines = status()
        print("\n".join(lines) if lines else ("no addon pin" if AP.pin_dir() is None else "the pin matches the game"))
        return 0
    live, pin = AP.live_dir(), AP.own_pin_dir()
    if not os.path.isdir(live):
        print(f"the game's AddOns folder is not here ({live}): nothing pinned")
        return 1
    pin.mkdir(parents=True, exist_ok=True)
    man = load(pin)
    # A folder pinned by hand once (--only) is taken again too, or its copy stays old (AtlasLoot's parts, 2026-12-23).
    names = a.only or sorted(set(folders(live)) | set(man["addons"]))
    done, missing, total = [], [], 0
    for name in names:
        row = pin_one(name, live, pin)
        if row is None:
            missing.append(name)
            continue
        man["addons"][name] = row
        done.append(f"{name} {row['version']}")
        total += row["bytes"]
    man["note"] = "Made by tools/pin_addons.py: the addon copies the checks read (tools/addons_path.py)."
    man["addons"] = dict(sorted(man["addons"].items()))
    (pin / MANIFEST).write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    print(f"pinned {len(done)} addon(s), {total / 1048576:.1f} MB, into {pin}: " + ", ".join(done))
    if missing:
        print("not in the game, not pinned: " + ", ".join(missing))
    return 0


if __name__ == "__main__":
    sys.exit(main())
