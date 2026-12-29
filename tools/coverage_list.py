#!/usr/bin/env python3
"""Coverage list per UADD module: every text its addon can show (tools/coverage_src.py: locale, global,
itemclass, code) and what we do with each:

  OURS  our data has it (a hash of the English, the English, the key, or the global's name)
  STAY  a STAY list in the module's tools rules keeps it English on purpose
  NEWS  a What's New / news text (lesson 43)
  NAME  a game name UALL Forever's name tables or ClassicUA's entries have (lesson 9), or an item class
        our module asks of a source and the source has
  UNREAD  no file the Forever edition loads reads the key (coverage_src.EDITIONS); ours or STAY goes first
  GAP  none of these: a text the addon can show in English. tools/coverage_allow.py gates them.

A key in our data whose Ukrainian is "" does not count as ours (GAP, how "empty uk").
Not done yet: retail-only globals stay in the list (no client dump of Forever's globals: lesson 74's probe saves
none). A game global our code names counts as ours when our code gives it a Ukrainian of its own, else only when a
source has it (coverage_src.global_has: ClassicUA's global_strings, or UALL Forever's UI strings by its English).

  python3 tools/coverage_list.py [--list] [--json] [--rev REV] [UADD_X ...]
--list prints each GAP with its English (stdout only, never a file). --rev reads our module and rules from git.
Cached in tools/.cache/coverage.json per module by content (tools/coverage_cache.py): a land export hits it (WARM);
$UADD_COVERAGE_CACHE: another path, "" = no cache. Test: python3 -m unittest tools.test_coverage_list
"""
import argparse
import concurrent.futures as CF
import json
import multiprocessing
import os
import re
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE))
import coverage_cache as CC  # noqa: E402
import coverage_src as SRC  # noqa: E402
from coverage_ours import Ours, stay_keys  # noqa: E402,F401
import news_texts  # noqa: E402
import slots  # noqa: E402

CACHE = os.environ.get("UADD_COVERAGE_CACHE", str(HERE / ".cache" / "coverage.json"))
DRIFT_CACHE = HERE / ".cache" / "drift.json"   # read only: drift.py's extractor rows, when their stamp holds
POPUP_WORDS = {"OKAY", "CANCEL", "ACCEPT", "YES", "NO", "CLOSE", "DECLINE", "DELETE", "OK"}


def git(*a):
    return subprocess.run(["git", "-C", str(REPO), *a], capture_output=True, text=True, encoding="utf-8",
                          errors="replace").stdout


def our_files(mod, rev=None):
    if rev is None:
        return {p.relative_to(REPO).as_posix(): p.read_text(encoding="utf-8", errors="replace")
                for p in sorted((REPO / mod).rglob("*")) if p.suffix in (".lua", ".xml")}
    names = [x for x in git("ls-tree", "-r", "--name-only", rev, "--", mod + "/").splitlines()
             if x.endswith((".lua", ".xml"))]
    return {n: git("show", "%s:%s" % (rev, n)) for n in names}


def rules_files(mod):
    """tools files that hold STAY lists for this module (by generator token: make_<tok>_*.py, <tok>_rules*.py)."""
    import modules as M
    folders = sorted(p.name for p in REPO.glob("UADD_*") if p.is_dir())
    toks = {p.name.split("_")[1] for p in HERE.glob("make_*_*.py") if M.owner(p.name.split("_")[1], folders, True) == mod}
    return sorted({p for t in toks for p in list(HERE.glob("%s_rules*.py" % t)) + list(HERE.glob("make_%s_*.py" % t))})


def rules_text(mod, rev=None):
    out = ""
    for p in rules_files(mod):
        out += p.read_text(encoding="utf-8", errors="replace") if rev is None else git("show", "%s:%s" % (
            rev, p.relative_to(REPO).as_posix()))
    return out


def judge(mod, ours, kind, key, en, where):
    if "NEWSFILE" in where or (kind == "locale" and news_texts.news_row(mod, ("L", key, en, ""))):
        return "NEWS", "lesson 43"
    if kind == "global":   # named in our code: our own word for it, else it is routed and a source must have it
        if key in ours.stay:
            return "STAY", ""
        if ours.popups and key in POPUP_WORDS:
            return "OURS", "core popups"
        if key in ours.words or key in ours.lits:
            if key in ours.own:
                return "OURS", "own word"
            return ("OURS", "source has it") if SRC.global_has(key) else ("GAP", "route, no source")
        return ("OURS", "by its English") if en and ours.judge_text(en)[0] == "OURS" else ("GAP", "")
    st, how = ours.judge_text(en, key) if en else (("OURS", "key") if key in ours.data or key in ours.suffix
                                                  else ("GAP", ""))
    if st == "GAP" and kind == "itemclass" and ours.classinfo and how != "empty uk":
        return ("NAME", "source") if SRC.source_has(en) else ("GAP", "route, no source")
    if st == "GAP" and en and how != "empty uk" and SRC.is_game_name(en):
        return "NAME", "game name (lesson 9: a source's word at run time, never ours)"
    return ("UNREAD", "no file of its Forever TOC reads it") if st == "GAP" and where.endswith(" UNREAD") else (st, how)


def items(mod, addons, drift_cache):
    """(code rows of (kind, key, en, where), None) or (None, why) when the addon is not there (lesson 63)."""
    base = SRC.addons_root()
    if not (base / addons[0]).is_dir():
        return None, "addon %s not in %s" % (addons[0], base)
    return SRC.code_items(mod, drift_cache)[0], None


def addon_texts(folder, old, new):
    """coverage_src.addon_items of a folder there, from old ({folder: {"stamp", "items"}}) when its key holds."""
    key, hit = CC.texts_stamp(folder), old.get(folder)
    new[folder] = hit if hit and hit.get("stamp") == key else {
        "stamp": key, "items": [list(r) for r in SRC.addon_items(SRC.addons_root() / folder)]}
    return new[folder]["items"]


def judge_all(mod, addons, code, rev=None, counts=None, old=None, new=None):
    """Rows of a module. counts (a dict) gets {folder: texts read, None when not there; "code": extractor rows}.
    old, new: the addon folders' texts of the run before and of this one (addon_texts)."""
    ours = Ours(our_files(mod, rev), rules_text(mod, rev))
    rows, seen, counts = [], set(), {} if counts is None else counts
    for kind, key, en, where in code:
        rows.append([kind, key, en, where, *judge(mod, ours, kind, key, en, where)])
    counts["code"] = len(code)
    for a in addons:
        root = SRC.addons_root() / a
        got = addon_texts(a, old or {}, {} if new is None else new) if root.is_dir() else None
        counts[a] = None if got is None else len(got)
        for kind, key, en, where in got or []:
            if (kind, key, en) not in seen:
                seen.add((kind, key, en))
                rows.append([kind, key, en, a + "/" + where, *judge(mod, ours, kind, key, en, where)])
    return rows


SOURCES = ("UALLF", "ClassicUA")   # without either, every NAME row would read as a GAP (lesson 63: a named skip)


def _one_held(job):
    """_one in a process of its own, made once there is a slot and gone after: a worker that waits holds nothing of
    the modules before (8 of them held 1.5 GB)."""
    with slots.held():
        fork = multiprocessing.get_context("fork")
        got, give = fork.Pipe(duplex=False)
        child = fork.Process(target=_send, args=(give, job))
        child.start()
        give.close()
        try:
            return got.recv()
        except EOFError:
            child.join()
            raise RuntimeError("coverage of %s: its process died (exit %s)" % (job[0], child.exitcode)) from None
        finally:
            got.close()
            child.join()


def _send(give, job):
    give.send(_one(job))


def _one(job):
    mod, addons, drift_hit, hit, digest = job
    base = SRC.addons_root()
    for need in (addons[0],) + SOURCES:
        if not (base / need).is_dir():
            return mod, None, "%s %s not in %s" % ("addon" if need == addons[0] else "name source", need, base)
    key = CC.stamp(mod, addons, digest)
    if hit and hit.get("stamp") == key and "folders" in hit:
        return mod, hit, None
    code, why = items(mod, addons, {mod: drift_hit} if drift_hit else {})
    counts, new = {}, {}
    rows = judge_all(mod, addons, code, counts=counts, old=(hit or {}).get("texts"), new=new)
    return mod, {"stamp": key, "rows": rows, "folders": counts, "texts": new}, None


def load(path):
    try:
        return json.loads(Path(path).read_text(encoding="utf-8")) if path else {}
    except (OSError, ValueError):
        return {}


def collect(mods=None, workers=None, folders=None):
    """({module: rows}, {module: why not checked}). Cached; uncached modules run side by side (one process each).
    folders (a dict) gets {module: {folder: texts read or None, "code": extractor rows}} (coverage_allow.judge)."""
    mm = SRC.module_addons()
    mods = [m for m in (mods or sorted(mm)) if m in mm]
    cache, drift = load(CACHE), load(DRIFT_CACHE)
    digest = CC.inputs_digest()
    jobs = [(m, mm[m], drift.get(m), cache.get(m), digest) for m in mods]
    got, skipped = {}, {}
    if any(CC.stamp(m, mm[m], digest) != (cache.get(m) or {}).get("stamp") for m in mods):
        for names in (SRC.game_names, SRC.ui_words, SRC.cua_globals):
            names()              # read once here: the processes below share them
    with CF.ProcessPoolExecutor(max_workers=workers or min(8, os.cpu_count() or 1)) as pool:
        for mod, res, why in pool.map(_one_held, jobs):
            if why:
                skipped[mod] = why
            else:
                got[mod] = res["rows"]
                cache[mod] = res
                if folders is not None:
                    folders[mod] = res["folders"]
    if CACHE:
        Path(CACHE).parent.mkdir(parents=True, exist_ok=True)
        Path(CACHE).write_text(json.dumps(cache, ensure_ascii=False), encoding="utf-8")
    return got, skipped


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("mods", nargs="*")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--rev")
    a = ap.parse_args(argv)
    bad = [m for m in a.mods if m not in SRC.module_addons()]
    if bad:
        print("not a module coverage knows: %s (tools/drift_sources.MODULES or coverage_src.ALSO)" % bad)
        return 2
    t0 = time.time()
    if a.rev:
        mm = SRC.module_addons()
        got, skipped = {}, {}
        for m in a.mods or sorted(mm):
            code, why = items(m, mm[m], {})
            if why:
                skipped[m] = why
            else:
                got[m] = judge_all(m, mm[m], code, a.rev)
    else:
        got, skipped = collect(a.mods)
    for mod, rows in sorted(got.items()):
        c = {}
        for r in rows:
            c[(r[0], r[4])] = c.get((r[0], r[4]), 0) + 1
        print("%s items=%d GAP=%d  %s" % (mod, len(rows), sum(r[4] == "GAP" for r in rows),
                                          " ".join("%s/%s=%d" % (k, s, v) for (k, s), v in sorted(c.items()))))
        for r in rows if a.list else []:
            if r[4] == "GAP":
                print("   GAP %-9s %-40s %-50r %s %s" % (r[0], str(r[1])[:40], (r[2] or "")[:50], r[3], r[5]))
    for mod, why in sorted(skipped.items()):
        print("%s NOT CHECKED: %s" % (mod, why))
    print("total %.1fs" % (time.time() - t0))
    if a.json:
        print(json.dumps(got, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
